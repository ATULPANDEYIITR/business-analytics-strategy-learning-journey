'use strict';

/*
 * Porter's Five Forces
 * Event-driven competitive intelligence and industry policy engine.
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 *
 * Capabilities:
 * - Structured industry intelligence
 * - Five-force evaluation
 * - Evidence validation
 * - Asynchronous evidence collection
 * - Strategic scenario simulation
 * - Competitive pressure monitoring
 * - Event-driven assessment updates
 * - JSON reporting
 */

const fs = require('node:fs/promises');
const { EventEmitter } = require('node:events');

const Force = Object.freeze({
    RIVALRY: 'competitive_rivalry',
    ENTRANTS: 'new_entrants',
    SUPPLIERS: 'supplier_power',
    BUYERS: 'buyer_power',
    SUBSTITUTES: 'substitutes'
});

const FORCE_NAMES = Object.freeze({
    [Force.RIVALRY]: 'Competitive Rivalry',
    [Force.ENTRANTS]: 'Threat of New Entrants',
    [Force.SUPPLIERS]: 'Bargaining Power of Suppliers',
    [Force.BUYERS]: 'Bargaining Power of Buyers',
    [Force.SUBSTITUTES]: 'Threat of Substitutes'
});

const REQUIRED_FORCES = Object.values(Force);

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = 'ValidationError';
    }
}

class Evidence {
    constructor({ id, source, description, quality, observedAt }) {
        if (!id || !source || !description) {
            throw new ValidationError(
                'Evidence requires an ID, source and description.'
            );
        }

        if (!['LOW', 'MEDIUM', 'HIGH'].includes(quality)) {
            throw new ValidationError('Invalid evidence quality.');
        }

        const date = new Date(observedAt);

        if (Number.isNaN(date.getTime())) {
            throw new ValidationError('Invalid evidence date.');
        }

        this.id = id;
        this.source = source;
        this.description = description;
        this.quality = quality;
        this.observedAt = date.toISOString();

        Object.freeze(this);
    }
}

class ForceAssessment {
    constructor({
        force,
        score,
        weight,
        indicators,
        evidence = [],
        response
    }) {
        if (!REQUIRED_FORCES.includes(force)) {
            throw new ValidationError(`Unknown force: ${force}`);
        }

        if (!Number.isFinite(score) || score < 0 || score > 10) {
            throw new ValidationError('Score must be between 0 and 10.');
        }

        if (!Number.isFinite(weight) || weight <= 0 || weight > 1) {
            throw new ValidationError('Invalid force weight.');
        }

        if (!Array.isArray(indicators) || indicators.length === 0) {
            throw new ValidationError('At least one indicator is required.');
        }

        this.force = force;
        this.score = score;
        this.weight = weight;
        this.indicators = Object.freeze([...indicators]);
        this.evidence = Object.freeze([...evidence]);
        this.response = response || 'Monitor the competitive environment.';
    }

    get pressureLevel() {
        if (this.score < 2.5) return 'LOW';
        if (this.score < 5) return 'MODERATE';
        if (this.score < 7.5) return 'HIGH';
        return 'VERY_HIGH';
    }

    get contribution() {
        return this.score * this.weight;
    }

    withScore(score) {
        return new ForceAssessment({
            force: this.force,
            score,
            weight: this.weight,
            indicators: this.indicators,
            evidence: this.evidence,
            response: this.response
        });
    }
}

class Industry {
    constructor({
        id,
        name,
        geography,
        period,
        marketSize,
        growthRate,
        assessments
    }) {
        if (!id || !name || !geography || !period) {
            throw new ValidationError('Industry identity is incomplete.');
        }

        if (!Number.isFinite(marketSize) || marketSize < 0) {
            throw new ValidationError('Invalid market size.');
        }

        if (!Number.isFinite(growthRate)) {
            throw new ValidationError('Invalid growth rate.');
        }

        if (!(assessments instanceof Map)) {
            throw new ValidationError('Assessments must be a Map.');
        }

        for (const force of REQUIRED_FORCES) {
            if (!assessments.has(force)) {
                throw new ValidationError(`Missing assessment: ${force}`);
            }
        }

        if (assessments.size !== 5) {
            throw new ValidationError('Exactly five forces are required.');
        }

        const totalWeight = [...assessments.values()]
            .reduce((sum, assessment) => sum + assessment.weight, 0);

        if (Math.abs(totalWeight - 1) > 0.000001) {
            throw new ValidationError('Weights must total 1.');
        }

        this.id = id;
        this.name = name;
        this.geography = geography;
        this.period = period;
        this.marketSize = marketSize;
        this.growthRate = growthRate;
        this.assessments = new Map(assessments);
    }

    get competitivePressure() {
        return [...this.assessments.values()]
            .reduce((total, item) => total + item.contribution, 0);
    }

    get attractiveness() {
        const score = 10 - this.competitivePressure;

        if (score >= 7.5) return 'HIGHLY_ATTRACTIVE';
        if (score >= 5) return 'MODERATELY_ATTRACTIVE';
        if (score >= 2.5) return 'CHALLENGING';

        return 'HIGHLY_CHALLENGING';
    }

    strongestForce() {
        return [...this.assessments.values()]
            .reduce((strongest, current) =>
                current.score > strongest.score ? current : strongest
            );
    }

    weakestForce() {
        return [...this.assessments.values()]
            .reduce((weakest, current) =>
                current.score < weakest.score ? current : weakest
            );
    }

    updateForce(force, score) {
        if (!this.assessments.has(force)) {
            throw new ValidationError(`Unknown force: ${force}`);
        }

        const updated = new Map(this.assessments);
        updated.set(force, updated.get(force).withScore(score));

        return new Industry({
            id: this.id,
            name: this.name,
            geography: this.geography,
            period: this.period,
            marketSize: this.marketSize,
            growthRate: this.growthRate,
            assessments: updated
        });
    }

    report() {
        return {
            id: this.id,
            industry: this.name,
            geography: this.geography,
            period: this.period,
            marketSize: this.marketSize,
            growthRate: this.growthRate,
            competitivePressure: Number(
                this.competitivePressure.toFixed(2)
            ),
            attractivenessScore: Number(
                (10 - this.competitivePressure).toFixed(2)
            ),
            attractiveness: this.attractiveness,
            strongestForce: FORCE_NAMES[this.strongestForce().force],
            weakestForce: FORCE_NAMES[this.weakestForce().force],
            assessments: [...this.assessments.values()].map(item => ({
                force: FORCE_NAMES[item.force],
                score: item.score,
                weight: item.weight,
                contribution: Number(item.contribution.toFixed(2)),
                pressureLevel: item.pressureLevel,
                indicators: item.indicators,
                response: item.response,
                evidenceCount: item.evidence.length
            }))
        };
    }
}

class EvidenceCollector {
    constructor() {
        this.sources = new Map();
    }

    register(name, provider) {
        if (typeof provider !== 'function') {
            throw new ValidationError('Provider must be a function.');
        }

        if (this.sources.has(name)) {
            throw new ValidationError(`Duplicate provider: ${name}`);
        }

        this.sources.set(name, provider);
    }

    async collect({ timeoutMs = 3000 } = {}) {
        const tasks = [...this.sources.entries()].map(
            async ([name, provider]) => {
                try {
                    const result = await Promise.race([
                        Promise.resolve().then(() => provider()),
                        new Promise((_, reject) => {
                            const timer = setTimeout(
                                () => reject(
                                    new Error('Provider timeout')
                                ),
                                timeoutMs
                            );

                            timer.unref?.();
                        })
                    ]);

                    return {
                        source: name,
                        success: true,
                        data: result
                    };
                } catch (error) {
                    return {
                        source: name,
                        success: false,
                        error: error.message
                    };
                }
            }
        );

        return Promise.all(tasks);
    }
}

class CompetitiveScenario {
    static simulate(industry, adjustments) {
        let pressure = 0;
        const details = [];

        for (const [force, assessment] of industry.assessments) {
            const change = adjustments[force] ?? 0;

            if (!Number.isFinite(change) || change < -10 || change > 10) {
                throw new ValidationError(
                    `Invalid adjustment for ${force}.`
                );
            }

            const newScore = Math.max(
                0,
                Math.min(10, assessment.score + change)
            );

            const contribution = newScore * assessment.weight;

            pressure += contribution;

            details.push({
                force: FORCE_NAMES[force],
                previousScore: assessment.score,
                scenarioScore: newScore,
                contribution
            });
        }

        return {
            baselinePressure: industry.competitivePressure,
            scenarioPressure: Number(pressure.toFixed(2)),
            pressureChange: Number(
                (pressure - industry.competitivePressure).toFixed(2)
            ),
            attractiveness: Number((10 - pressure).toFixed(2)),
            details
        };
    }
}

class IndustryMonitor extends EventEmitter {
    constructor(industry) {
        super();
        this.industry = industry;
        this.history = [];
    }

    publishUpdate(force, score, reason) {
        const previous = this.industry;

        this.industry = this.industry.updateForce(force, score);

        const event = Object.freeze({
            force,
            previousScore: previous.assessments.get(force).score,
            newScore: score,
            reason,
            timestamp: new Date().toISOString(),
            pressure: this.industry.competitivePressure
        });

        this.history.push(event);

        this.emit('forceUpdated', event);

        if (Math.abs(event.newScore - event.previousScore) >= 2) {
            this.emit('significantChange', event);
        }

        return event;
    }
}

function createIndustry() {
    const definitions = [
        {
            force: Force.RIVALRY,
            score: 8.5,
            weight: 0.25,
            indicators: [
                'Price competition',
                'Market concentration',
                'Innovation expenditure',
                'Customer acquisition competition'
            ],
            response: 'Differentiate services and improve retention.'
        },
        {
            force: Force.ENTRANTS,
            score: 6,
            weight: 0.15,
            indicators: [
                'Capital requirements',
                'Economies of scale',
                'Technical barriers',
                'Regulatory barriers'
            ],
            response: 'Reinforce scale and specialist capabilities.'
        },
        {
            force: Force.SUPPLIERS,
            score: 7,
            weight: 0.20,
            indicators: [
                'Supplier concentration',
                'Input uniqueness',
                'Switching costs',
                'Availability of alternatives'
            ],
            response: 'Diversify critical suppliers.'
        },
        {
            force: Force.BUYERS,
            score: 6.5,
            weight: 0.20,
            indicators: [
                'Buyer concentration',
                'Purchase volumes',
                'Switching costs',
                'Price sensitivity'
            ],
            response: 'Increase service differentiation and value.'
        },
        {
            force: Force.SUBSTITUTES,
            score: 5,
            weight: 0.20,
            indicators: [
                'Alternative technologies',
                'Relative price performance',
                'Substitute availability',
                'Customer switching incentives'
            ],
            response: 'Support hybrid deployment models.'
        }
    ];

    const assessments = new Map(
        definitions.map(definition => [
            definition.force,
            new ForceAssessment(definition)
        ])
    );

    return new Industry({
        id: 'IND-CLOUD-2026',
        name: 'Cloud Computing Services',
        geography: 'Global',
        period: '2026',
        marketSize: 750000000000,
        growthRate: 15,
        assessments
    });
}

async function main() {
    const industry = createIndustry();

    console.log('\nPORTER FIVE FORCES ANALYSIS');
    console.log('===========================');

    console.log(JSON.stringify(industry.report(), null, 2));

    const monitor = new IndustryMonitor(industry);

    monitor.on('forceUpdated', event => {
        console.log('\nFORCE UPDATE');
        console.log(event);
    });

    monitor.on('significantChange', event => {
        console.warn(
            'SIGNIFICANT COMPETITIVE CHANGE:',
            FORCE_NAMES[event.force]
        );
    });

    monitor.publishUpdate(
        Force.SUPPLIERS,
        8,
        'Critical hardware supply constraints increased.'
    );

    const scenario = CompetitiveScenario.simulate(
        industry,
        {
            [Force.RIVALRY]: -1,
            [Force.SUPPLIERS]: 1,
            [Force.BUYERS]: -0.5
        }
    );

    console.log('\nSCENARIO SIMULATION');
    console.log(JSON.stringify(scenario, null, 2));

    const collector = new EvidenceCollector();

    collector.register('Market Research', async () => ({
        marketGrowth: 15,
        observation: 'Hypothetical market research input.'
    }));

    collector.register('Supplier Intelligence', async () => ({
        concentration: 'High',
        observation: 'Hypothetical supplier intelligence input.'
    }));

    collector.register('Unavailable Source', async () => {
        throw new Error('Source temporarily unavailable.');
    });

    const evidenceResults = await collector.collect({
        timeoutMs: 2000
    });

    console.log('\nEVIDENCE COLLECTION');
    console.log(JSON.stringify(evidenceResults, null, 2));

    await fs.writeFile(
        'porters_five_forces_report.json',
        JSON.stringify({
            analysis: industry.report(),
            scenario,
            evidenceResults,
            eventHistory: monitor.history
        }, null, 2),
        { encoding: 'utf8', flag: 'w' }
    );

    console.log('\nReport saved successfully.');
}

if (require.main === module) {
    main().catch(error => {
        console.error('Execution failed:', error.message);
        process.exitCode = 1;
    });
}

module.exports = {
    Force,
    Evidence,
    ForceAssessment,
    Industry,
    EvidenceCollector,
    CompetitiveScenario,
    IndustryMonitor
};
