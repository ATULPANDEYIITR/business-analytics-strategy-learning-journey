'use strict';

const { EventEmitter } = require('node:events');
const fs = require('node:fs/promises');
const crypto = require('node:crypto');

class DecisionError extends Error {
    constructor(message) {
        super(message);
        this.name = 'DecisionError';
    }
}

const Status = Object.freeze({
    DRAFT: 'DRAFT',
    EVALUATING: 'EVALUATING',
    REVIEW: 'REVIEW',
    APPROVED: 'APPROVED',
    REJECTED: 'REJECTED',
    DEFERRED: 'DEFERRED',
    IMPLEMENTED: 'IMPLEMENTED'
});

const TRANSITIONS = Object.freeze({
    DRAFT: ['EVALUATING', 'REJECTED'],
    EVALUATING: ['REVIEW', 'REJECTED', 'DEFERRED'],
    REVIEW: ['APPROVED', 'REJECTED', 'DEFERRED'],
    APPROVED: ['IMPLEMENTED', 'DEFERRED'],
    REJECTED: ['DRAFT'],
    DEFERRED: ['EVALUATING', 'REVIEW', 'REJECTED'],
    IMPLEMENTED: []
});

class DecisionOption {
    constructor({
        id,
        name,
        cost,
        benefit,
        scores,
        risks = [],
        mandatoryRequirements = {}
    }) {
        this.id = id;
        this.name = name;
        this.cost = cost;
        this.benefit = benefit;
        this.scores = new Map(Object.entries(scores));
        this.risks = risks.map(risk => Object.freeze({ ...risk }));
        this.mandatoryRequirements = new Map(
            Object.entries(mandatoryRequirements)
        );

        this.validate();
    }

    validate() {
        if (!this.id || !this.name?.trim()) {
            throw new DecisionError('Option ID and name are required.');
        }

        for (const value of [this.cost, this.benefit]) {
            if (!Number.isFinite(value) || value < 0) {
                throw new DecisionError(
                    'Cost and benefit must be finite and nonnegative.'
                );
            }
        }

        for (const [criterion, score] of this.scores) {
            if (!criterion || !Number.isFinite(score) ||
                score < 0 || score > 100) {
                throw new DecisionError('Invalid criterion score.');
            }
        }

        for (const risk of this.risks) {
            if (!Number.isFinite(risk.probability) ||
                risk.probability < 0 || risk.probability > 1 ||
                !Number.isFinite(risk.impact) || risk.impact < 0) {
                throw new DecisionError('Invalid risk parameters.');
            }
        }
    }

    get expectedLoss() {
        return this.risks.reduce(
            (total, risk) => total + risk.probability * risk.impact,
            0
        );
    }
}

class DecisionEngine extends EventEmitter {
    #criteria;
    #options;
    #history = [];
    #approvals = new Set();
    #requiredApprovers;
    #status = Status.DRAFT;
    #selected = null;

    constructor({
        title,
        objective,
        budget,
        criteria,
        options,
        requiredApprovers = ['CFO', 'CTO']
    }) {
        super();

        if (!title?.trim() || !objective?.trim()) {
            throw new DecisionError('Title and objective are required.');
        }

        if (!Number.isFinite(budget) || budget < 0) {
            throw new DecisionError('Invalid budget.');
        }

        if (!Array.isArray(criteria) || criteria.length === 0 ||
            !Array.isArray(options) || options.length === 0) {
            throw new DecisionError('Criteria and options are required.');
        }

        this.id = crypto.randomUUID();
        this.title = title;
        this.objective = objective;
        this.budget = budget;

        const criterionNames = criteria.map(c => c.name);
        if (new Set(criterionNames).size !== criterionNames.length) {
            throw new DecisionError('Criterion names must be unique.');
        }

        if (criteria.some(c =>
            !c.name?.trim() || !Number.isFinite(c.weight) || c.weight < 0
        )) {
            throw new DecisionError('Invalid criterion definition.');
        }

        if (criteria.reduce((sum, c) => sum + c.weight, 0) <= 0) {
            throw new DecisionError('Total criterion weight must be positive.');
        }

        this.#criteria = criteria.map(c => Object.freeze({ ...c }));
        this.#options = options.map(option =>
            option instanceof DecisionOption
                ? option
                : new DecisionOption(option)
        );

        const optionNames = this.#options.map(o => o.name);
        if (new Set(optionNames).size !== optionNames.length) {
            throw new DecisionError('Option names must be unique.');
        }

        const optionIds = this.#options.map(o => o.id);
        if (new Set(optionIds).size !== optionIds.length) {
            throw new DecisionError('Option IDs must be unique.');
        }

        for (const option of this.#options) {
            for (const criterion of this.#criteria) {
                if (!option.scores.has(criterion.name)) {
                    throw new DecisionError(
                        `${option.name} lacks ${criterion.name}.`
                    );
                }
            }
        }

        this.#requiredApprovers = new Set(requiredApprovers);
        if (this.#requiredApprovers.size === 0 ||
            [...this.#requiredApprovers].some(role => !role.trim())) {
            throw new DecisionError('Valid approver roles are required.');
        }
    }

    get status() {
        return this.#status;
    }

    get history() {
        return this.#history.map(event => ({ ...event }));
    }

    evaluate() {
        const results = this.#options.map(option => {
            let weightedScore = 0;

            for (const criterion of this.#criteria) {
                const values = this.#options.map(
                    o => o.scores.get(criterion.name)
                );

                const minimum = Math.min(...values);
                const maximum = Math.max(...values);
                const value = option.scores.get(criterion.name);

                let normalized = maximum === minimum
                    ? 100
                    : criterion.maximize !== false
                        ? ((value - minimum) / (maximum - minimum)) * 100
                        : ((maximum - value) / (maximum - minimum)) * 100;

                weightedScore += normalized * criterion.weight;
            }

            const totalWeight = this.#criteria.reduce(
                (sum, c) => sum + c.weight, 0
            );

            const requirementsSatisfied = [
                ...option.mandatoryRequirements.values()
            ].every(Boolean);

            const eligible =
                option.cost <= this.budget &&
                requirementsSatisfied &&
                !option.risks.some(r => r.severity === 'CRITICAL');

            return Object.freeze({
                id: option.id,
                name: option.name,
                weightedScore: Number(
                    (weightedScore / totalWeight).toFixed(2)
                ),
                expectedLoss: Number(option.expectedLoss.toFixed(2)),
                netValue: Number(
                    (option.benefit - option.cost -
                        option.expectedLoss).toFixed(2)
                ),
                eligible
            });
        });

        return results.sort((a, b) =>
            Number(b.eligible) - Number(a.eligible) ||
            b.weightedScore - a.weightedScore ||
            b.netValue - a.netValue
        );
    }

    transition(nextStatus, actor, rationale) {
        if (!TRANSITIONS[this.#status]?.includes(nextStatus)) {
            throw new DecisionError(
                `Transition ${this.#status} -> ${nextStatus} is prohibited.`
            );
        }

        if (!actor?.trim()) {
            throw new DecisionError('Actor is required.');
        }

        if (nextStatus === Status.APPROVED) {
            if (!this.#selected) {
                throw new DecisionError('No option has been selected.');
            }

            const selected = this.evaluate().find(
                item => item.id === this.#selected
            );

            if (!selected?.eligible) {
                throw new DecisionError('Selected option is ineligible.');
            }

            const missing = [...this.#requiredApprovers].filter(
                role => !this.#approvals.has(role)
            );

            if (missing.length > 0) {
                throw new DecisionError(
                    `Missing approvals: ${missing.join(', ')}`
                );
            }
        }

        const event = Object.freeze({
            previous: this.#status,
            current: nextStatus,
            actor,
            rationale: rationale || '',
            timestamp: new Date().toISOString()
        });

        this.#status = nextStatus;
        this.#history.push(event);
        this.emit('statusChanged', event);
    }

    select(optionId, rationale) {
        if (this.#status !== Status.REVIEW) {
            throw new DecisionError('Selection requires REVIEW status.');
        }

        if (!rationale?.trim()) {
            throw new DecisionError('Selection rationale is required.');
        }

        const option = this.evaluate().find(
            item => item.id === optionId && item.eligible
        );

        if (!option) {
            throw new DecisionError('Unknown or ineligible option.');
        }

        this.#selected = optionId;
        this.emit('optionSelected', {
            optionId,
            rationale,
            timestamp: new Date().toISOString()
        });
    }

    approve(role, reviewer, rationale) {
        if (this.#status !== Status.REVIEW) {
            throw new DecisionError('Approvals require REVIEW status.');
        }

        if (!this.#requiredApprovers.has(role)) {
            throw new DecisionError('Reviewer role is not authorized.');
        }

        if (!reviewer?.trim() || !rationale?.trim()) {
            throw new DecisionError('Reviewer and rationale are required.');
        }

        if (this.#approvals.has(role)) {
            throw new DecisionError('Role has already approved this decision.');
        }

        this.#approvals.add(role);

        this.emit('approvalReceived', {
            role,
            reviewer,
            rationale,
            timestamp: new Date().toISOString()
        });
    }

    getEligibility() {
        const ranking = this.evaluate();

        return {
            decisionId: this.id,
            status: this.#status,
            selectedOption: this.#selected,
            ranking,
            approvals: [...this.#approvals],
            requiredApprovals: [...this.#requiredApprovers],
            canApprove: Boolean(
                this.#selected &&
                ranking.some(
                    r => r.id === this.#selected && r.eligible
                ) &&
                [...this.#requiredApprovers].every(
                    role => this.#approvals.has(role)
                )
            )
        };
    }

    async persist(filename) {
        const report = {
            id: this.id,
            title: this.title,
            objective: this.objective,
            status: this.#status,
            selected: this.#selected,
            eligibility: this.getEligibility(),
            history: this.history
        };

        // Exclusive creation avoids accidentally overwriting an existing record.
        const handle = await fs.open(filename, 'wx', 0o600);

        try {
            await handle.writeFile(
                JSON.stringify(report, null, 2),
                'utf8'
            );
        } finally {
            await handle.close();
        }
    }
}

async function main() {
    const engine = new DecisionEngine({
        title: 'Enterprise Digital Transformation',
        objective: 'Choose an investment strategy for enterprise modernization.',
        budget: 600000,

        criteria: [
            { name: 'Strategic Fit', weight: 0.30 },
            { name: 'ROI', weight: 0.25 },
            { name: 'Feasibility', weight: 0.20 },
            { name: 'Resilience', weight: 0.15 },
            { name: 'Compliance', weight: 0.10 }
        ],

        options: [
            {
                id: 'OPT-01',
                name: 'Cloud Transformation',
                cost: 500000,
                benefit: 850000,
                scores: {
                    'Strategic Fit': 95,
                    ROI: 90,
                    Feasibility: 75,
                    Resilience: 85,
                    Compliance: 88
                },
                risks: [
                    {
                        probability: 0.2,
                        impact: 100000,
                        severity: 'HIGH'
                    }
                ],
                mandatoryRequirements: {
                    securityAssessment: true,
                    dataResidency: true
                }
            },
            {
                id: 'OPT-02',
                name: 'Hybrid Transformation',
                cost: 550000,
                benefit: 900000,
                scores: {
                    'Strategic Fit': 90,
                    ROI: 85,
                    Feasibility: 85,
                    Resilience: 95,
                    Compliance: 96
                },
                risks: [
                    {
                        probability: 0.1,
                        impact: 70000,
                        severity: 'MEDIUM'
                    }
                ],
                mandatoryRequirements: {
                    securityAssessment: true,
                    dataResidency: true
                }
            },
            {
                id: 'OPT-03',
                name: 'Legacy Expansion',
                cost: 350000,
                benefit: 500000,
                scores: {
                    'Strategic Fit': 65,
                    ROI: 70,
                    Feasibility: 95,
                    Resilience: 65,
                    Compliance: 80
                },
                risks: [
                    {
                        probability: 0.4,
                        impact: 200000,
                        severity: 'CRITICAL'
                    }
                ],
                mandatoryRequirements: {
                    securityAssessment: true,
                    dataResidency: false
                }
            }
        ],

        requiredApprovers: ['CFO', 'CTO', 'CISO']
    });

    engine.on('statusChanged', event => {
        process.stdout.write(
            `STATUS: ${event.previous} -> ${event.current}\n`
        );
    });

    engine.on('approvalReceived', event => {
        process.stdout.write(`APPROVAL: ${event.role}\n`);
    });

    engine.on('optionSelected', event => {
        process.stdout.write(`SELECTED: ${event.optionId}\n`);
    });

    console.log('\nDECISION RANKING');
    console.table(engine.evaluate());

    engine.transition(
        Status.EVALUATING,
        'Strategy Analyst',
        'Initial scoring completed.'
    );

    engine.transition(
        Status.REVIEW,
        'Strategy Committee',
        'Alternatives submitted for governance review.'
    );

    const winner = engine.evaluate().find(option => option.eligible);

    if (winner) {
        engine.select(
            winner.id,
            'Highest eligible weighted score and positive risk-adjusted value.'
        );

        engine.approve('CFO', 'Finance Director', 'Budget verified.');
        engine.approve('CTO', 'Technology Director', 'Architecture verified.');
        engine.approve('CISO', 'Security Director', 'Security controls verified.');

        engine.transition(
            Status.APPROVED,
            'Executive Committee',
            'All mandatory approvals obtained.'
        );

        console.log('\nFINAL ELIGIBILITY');
        console.log(engine.getEligibility());
    }

    try {
        await engine.persist('strategic_decision.json');
        console.log('\nDecision record persisted securely.');
    } catch (error) {
        if (error.code === 'EEXIST') {
            console.error('Persistence rejected: file already exists.');
        } else {
            console.error('Persistence failed:', error.message);
        }
    }
}

main().catch(error => {
    console.error('Decision processing failed:', error.message);
    process.exitCode = 1;
});
