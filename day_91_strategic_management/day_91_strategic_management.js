"use strict";

/*
 * Strategic Management and Competitive Advantage Engine
 *
 * Event-driven strategic planning model.
 * Implements:
 * - Environmental scanning
 * - SWOT and PESTEL analysis
 * - Porter's Five Forces
 * - VRIO assessment
 * - Competitive positioning
 * - Strategic decision policies
 * - Initiative portfolio management
 * - KPI monitoring
 * - Risk-based strategy adaptation
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 */

const { EventEmitter } = require("node:events");
const { randomUUID } = require("node:crypto");
const assert = require("node:assert/strict");

// ============================================================
// DOMAIN CONSTANTS
// ============================================================

const StrategyType = Object.freeze({
    COST_LEADERSHIP: "COST_LEADERSHIP",
    DIFFERENTIATION: "DIFFERENTIATION",
    FOCUS: "FOCUS",
    HYBRID: "HYBRID"
});

const InitiativeState = Object.freeze({
    PROPOSED: "PROPOSED",
    APPROVED: "APPROVED",
    ACTIVE: "ACTIVE",
    COMPLETED: "COMPLETED",
    SUSPENDED: "SUSPENDED"
});

const RiskCategory = Object.freeze({
    MARKET: "MARKET",
    FINANCIAL: "FINANCIAL",
    OPERATIONAL: "OPERATIONAL",
    TECHNOLOGICAL: "TECHNOLOGICAL",
    REGULATORY: "REGULATORY"
});

// ============================================================
// VALIDATION
// ============================================================

class StrategyError extends Error {
    constructor(message) {
        super(message);
        this.name = "StrategyError";
    }
}

class PolicyViolation extends StrategyError {
    constructor(message) {
        super(message);
        this.name = "PolicyViolation";
    }
}

function requireText(value, field) {
    if (typeof value !== "string" || value.trim().length === 0) {
        throw new TypeError(`${field} must be a non-empty string.`);
    }

    return value.trim();
}

function requireNumber(value, field, min = 0, max = 10) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < min ||
        value > max
    ) {
        throw new RangeError(
            `${field} must be between ${min} and ${max}.`
        );
    }

    return value;
}

// ============================================================
// ORGANIZATION MODEL
// ============================================================

class Organization {
    constructor({ name, industry, vision, mission }) {
        this.id = randomUUID();
        this.name = requireText(name, "Organization name");
        this.industry = requireText(industry, "Industry");
        this.vision = requireText(vision, "Vision");
        this.mission = requireText(mission, "Mission");
        this.objectives = new Map();
    }

    addObjective(id, description, targetDate) {
        requireText(id, "Objective ID");
        requireText(description, "Objective description");

        if (this.objectives.has(id)) {
            throw new StrategyError("Duplicate objective ID.");
        }

        const parsedDate = new Date(targetDate);

        if (Number.isNaN(parsedDate.getTime())) {
            throw new TypeError("Invalid objective target date.");
        }

        this.objectives.set(id, Object.freeze({
            id,
            description,
            targetDate: parsedDate.toISOString()
        }));
    }
}

// ============================================================
// ENVIRONMENTAL INTELLIGENCE
// ============================================================

class EnvironmentalIntelligence extends EventEmitter {
    constructor() {
        super();
        this.factors = new Map();
    }

    register({ id, category, description, impact, probability }) {
        requireText(id, "Factor ID");
        requireText(category, "Category");
        requireText(description, "Description");

        requireNumber(impact, "Impact");
        requireNumber(probability, "Probability");

        if (this.factors.has(id)) {
            throw new StrategyError("Environmental factor already exists.");
        }

        const factor = Object.freeze({
            id,
            category,
            description,
            impact,
            probability,
            exposure: impact * probability / 10
        });

        this.factors.set(id, factor);

        this.emit("environmental-factor-added", factor);

        return factor;
    }

    analyze() {
        const grouped = new Map();

        for (const factor of this.factors.values()) {
            const values = grouped.get(factor.category) || [];

            values.push(factor.exposure);
            grouped.set(factor.category, values);
        }

        return Object.fromEntries(
            [...grouped.entries()].map(([category, values]) => [
                category,
                Number(
                    (values.reduce((a, b) => a + b, 0) /
                    values.length).toFixed(2)
                )
            ])
        );
    }

    getHighExposure(threshold = 6) {
        requireNumber(threshold, "Threshold");

        return [...this.factors.values()]
            .filter(factor => factor.exposure >= threshold)
            .sort((a, b) => b.exposure - a.exposure);
    }
}

// ============================================================
// SWOT ANALYSIS
// ============================================================

class SWOTMatrix {
    constructor() {
        this.entries = new Map();
    }

    add(category, description, importance) {
        const allowed = new Set([
            "STRENGTH",
            "WEAKNESS",
            "OPPORTUNITY",
            "THREAT"
        ]);

        if (!allowed.has(category)) {
            throw new TypeError("Invalid SWOT category.");
        }

        requireText(description, "SWOT description");
        requireNumber(importance, "Importance");

        const id = randomUUID();

        this.entries.set(id, Object.freeze({
            id,
            category,
            description,
            importance
        }));

        return id;
    }

    getMatrix() {
        const result = {
            STRENGTH: [],
            WEAKNESS: [],
            OPPORTUNITY: [],
            THREAT: []
        };

        for (const entry of this.entries.values()) {
            result[entry.category].push(entry);
        }

        return result;
    }

    getStrategicBalance() {
        const matrix = this.getMatrix();

        const sum = items =>
            items.reduce((total, item) => total + item.importance, 0);

        return (
            sum(matrix.STRENGTH)
            - sum(matrix.WEAKNESS)
            + sum(matrix.OPPORTUNITY)
            - sum(matrix.THREAT)
        );
    }
}

// ============================================================
// PORTER'S FIVE FORCES
// ============================================================

class IndustryStructure {
    static FORCES = Object.freeze([
        "COMPETITIVE_RIVALRY",
        "NEW_ENTRANTS",
        "SUBSTITUTES",
        "BUYER_POWER",
        "SUPPLIER_POWER"
    ]);

    constructor() {
        this.forces = new Map();
    }

    assess(force, intensity, explanation) {
        if (!IndustryStructure.FORCES.includes(force)) {
            throw new TypeError("Invalid industry force.");
        }

        requireNumber(intensity, "Force intensity");
        requireText(explanation, "Explanation");

        this.forces.set(force, Object.freeze({
            force,
            intensity,
            explanation
        }));
    }

    evaluate() {
        const missing = IndustryStructure.FORCES.filter(
            force => !this.forces.has(force)
        );

        if (missing.length > 0) {
            throw new PolicyViolation(
                `Incomplete Five Forces assessment: ${missing.join(", ")}`
            );
        }

        const average = [...this.forces.values()]
            .reduce((sum, item) => sum + item.intensity, 0) / 5;

        return Object.freeze({
            competitivePressure: Number(average.toFixed(2)),
            attractiveness: Number((10 - average).toFixed(2)),
            forces: Object.fromEntries(this.forces)
        });
    }
}

// ============================================================
// VRIO RESOURCE EVALUATION
// ============================================================

class ResourcePortfolio {
    constructor() {
        this.resources = new Map();
    }

    add({ name, valuable, rare, inimitable, organized }) {
        requireText(name, "Resource name");

        for (const [key, value] of Object.entries({
            valuable,
            rare,
            inimitable,
            organized
        })) {
            if (typeof value !== "boolean") {
                throw new TypeError(`${key} must be boolean.`);
            }
        }

        const id = randomUUID();

        this.resources.set(id, Object.freeze({
            id,
            name,
            valuable,
            rare,
            inimitable,
            organized
        }));

        return id;
    }

    evaluate(resource) {
        if (!resource.valuable) {
            return "COMPETITIVE_DISADVANTAGE";
        }

        if (!resource.rare) {
            return "COMPETITIVE_PARITY";
        }

        if (!resource.inimitable) {
            return "TEMPORARY_ADVANTAGE";
        }

        if (!resource.organized) {
            return "UNREALIZED_POTENTIAL";
        }

        return "SUSTAINED_ADVANTAGE";
    }

    analyze() {
        return [...this.resources.values()].map(resource => ({
            ...resource,
            implication: this.evaluate(resource)
        }));
    }
}

// ============================================================
// STRATEGIC ALTERNATIVE
// ============================================================

class StrategicOption {
    constructor({
        name,
        type,
        marketFit,
        profitability,
        capabilityFit,
        differentiation,
        risk
    }) {
        this.name = requireText(name, "Strategy name");

        if (!Object.values(StrategyType).includes(type)) {
            throw new TypeError("Invalid competitive strategy.");
        }

        this.type = type;

        this.marketFit = requireNumber(marketFit, "Market fit");
        this.profitability = requireNumber(profitability, "Profitability");
        this.capabilityFit = requireNumber(capabilityFit, "Capability fit");
        this.differentiation = requireNumber(
            differentiation,
            "Differentiation"
        );
        this.risk = requireNumber(risk, "Risk");
    }

    calculateScore(weights) {
        const totalWeight = Object.values(weights)
            .reduce((sum, value) => sum + value, 0);

        if (Math.abs(totalWeight - 1) > 0.000001) {
            throw new PolicyViolation(
                "Strategy evaluation weights must sum to one."
            );
        }

        const benefit =
            this.marketFit * weights.market
            + this.profitability * weights.profitability
            + this.capabilityFit * weights.capability
            + this.differentiation * weights.differentiation;

        return Number((benefit - this.risk * 0.15).toFixed(2));
    }
}

// ============================================================
// DECISION POLICY
// ============================================================

class StrategyPolicy {
    constructor({
        minimumScore = 3,
        maximumRisk = 8,
        minimumCapabilityFit = 4
    } = {}) {
        this.minimumScore = requireNumber(
            minimumScore, "Minimum score", 0, 10
        );

        this.maximumRisk = requireNumber(
            maximumRisk, "Maximum risk", 0, 10
        );

        this.minimumCapabilityFit = requireNumber(
            minimumCapabilityFit, "Minimum capability fit", 0, 10
        );
    }

    isEligible(option, score) {
        return (
            score >= this.minimumScore
            && option.risk <= this.maximumRisk
            && option.capabilityFit >= this.minimumCapabilityFit
        );
    }
}

class StrategyDecisionService {
    constructor(policy) {
        this.policy = policy;

        this.weights = Object.freeze({
            market: 0.25,
            profitability: 0.25,
            capability: 0.20,
            differentiation: 0.30
        });
    }

    rank(options) {
        if (!Array.isArray(options) || options.length === 0) {
            throw new StrategyError("No strategic options available.");
        }

        return options.map(option => {
            const score = option.calculateScore(this.weights);

            return {
                option,
                score,
                eligible: this.policy.isEligible(option, score)
            };
        }).sort((a, b) => b.score - a.score);
    }

    select(options) {
        const ranked = this.rank(options);

        const selected = ranked.find(item => item.eligible);

        if (!selected) {
            throw new PolicyViolation(
                "No strategy satisfies the decision policy."
            );
        }

        return selected;
    }
}

// ============================================================
// STRATEGIC INITIATIVE PORTFOLIO
// ============================================================

class InitiativePortfolio extends EventEmitter {
    constructor(totalBudget) {
        super();

        if (!Number.isFinite(totalBudget) || totalBudget <= 0) {
            throw new RangeError("Portfolio budget must be positive.");
        }

        this.totalBudget = totalBudget;
        this.initiatives = new Map();
        this.reservedBudget = 0;
    }

    add({ name, owner, budget }) {
        requireText(name, "Initiative name");
        requireText(owner, "Owner");

        if (!Number.isFinite(budget) || budget <= 0) {
            throw new RangeError("Initiative budget must be positive.");
        }

        if (this.reservedBudget + budget > this.totalBudget) {
            throw new PolicyViolation(
                "Initiative exceeds available portfolio budget."
            );
        }

        const initiative = {
            id: randomUUID(),
            name,
            owner,
            budget,
            spent: 0,
            state: InitiativeState.PROPOSED
        };

        this.initiatives.set(initiative.id, initiative);
        this.reservedBudget += budget;

        this.emit("initiative-created", Object.freeze({...initiative}));

        return initiative.id;
    }

    transition(id, nextState) {
        const item = this.initiatives.get(id);

        if (!item) {
            throw new StrategyError("Initiative not found.");
        }

        const transitions = {
            PROPOSED: ["APPROVED", "SUSPENDED"],
            APPROVED: ["ACTIVE", "SUSPENDED"],
            ACTIVE: ["COMPLETED", "SUSPENDED"],
            SUSPENDED: ["APPROVED", "ACTIVE"],
            COMPLETED: []
        };

        if (!transitions[item.state].includes(nextState)) {
            throw new PolicyViolation(
                `Invalid initiative transition: ${item.state} -> ${nextState}`
            );
        }

        item.state = nextState;

        this.emit("initiative-state-changed", {
            id,
            state: nextState
        });
    }

    recordExpense(id, amount) {
        const item = this.initiatives.get(id);

        if (!item) {
            throw new StrategyError("Initiative not found.");
        }

        if (item.state !== InitiativeState.ACTIVE) {
            throw new PolicyViolation(
                "Expenses require an active initiative."
            );
        }

        if (!Number.isFinite(amount) || amount <= 0) {
            throw new RangeError("Expense must be positive.");
        }

        if (item.spent + amount > item.budget) {
            throw new PolicyViolation("Initiative budget exceeded.");
        }

        item.spent += amount;

        this.emit("initiative-expense-recorded", {
            id,
            amount,
            remaining: item.budget - item.spent
        });
    }

    snapshot() {
        return [...this.initiatives.values()].map(
            item => Object.freeze({...item})
        );
    }
}

// ============================================================
// KPI MONITORING
// ============================================================

class StrategicPerformanceMonitor extends EventEmitter {
    constructor() {
        super();
        this.metrics = new Map();
    }

    register({ name, target, actual, direction = "HIGHER" }) {
        requireText(name, "KPI name");

        if (
            !Number.isFinite(target) ||
            !Number.isFinite(actual) ||
            target <= 0 ||
            actual < 0
        ) {
            throw new RangeError("Invalid KPI measurements.");
        }

        if (!["HIGHER", "LOWER"].includes(direction)) {
            throw new TypeError("Invalid KPI direction.");
        }

        if (this.metrics.has(name)) {
            throw new StrategyError("KPI already exists.");
        }

        const metric = {
            name,
            target,
            actual,
            direction
        };

        this.metrics.set(name, metric);
        this.evaluate(metric);

        return metric;
    }

    evaluate(metric) {
        const achieved = metric.direction === "HIGHER"
            ? metric.actual >= metric.target
            : metric.actual <= metric.target;

        const result = Object.freeze({
            name: metric.name,
            target: metric.target,
            actual: metric.actual,
            achieved,
            achievementPercent: Number(
                (metric.actual / metric.target * 100).toFixed(2)
            )
        });

        this.emit(
            achieved ? "kpi-target-achieved" : "kpi-underperforming",
            result
        );

        return result;
    }

    report() {
        return [...this.metrics.values()].map(
            metric => this.evaluate(metric)
        );
    }
}

// ============================================================
// STRATEGIC RISK REGISTER
// ============================================================

class RiskRegister {
    constructor() {
        this.risks = new Map();
    }

    add({ name, category, probability, impact, mitigation }) {
        requireText(name, "Risk name");
        requireText(mitigation, "Mitigation");

        if (!Object.values(RiskCategory).includes(category)) {
            throw new TypeError("Invalid risk category.");
        }

        requireNumber(probability, "Probability");
        requireNumber(impact, "Impact");

        const risk = {
            id: randomUUID(),
            name,
            category,
            probability,
            impact,
            mitigation,
            exposure: probability * impact / 10
        };

        this.risks.set(risk.id, risk);

        return Object.freeze({...risk});
    }

    prioritized() {
        return [...this.risks.values()]
            .sort((a, b) => b.exposure - a.exposure);
    }
}

// ============================================================
// APPLICATION ORCHESTRATOR
// ============================================================

class StrategicManagementEngine extends EventEmitter {
    constructor(organization) {
        super();

        this.organization = organization;
        this.environment = new EnvironmentalIntelligence();
        this.swot = new SWOTMatrix();
        this.industry = new IndustryStructure();
        this.resources = new ResourcePortfolio();

        this.decisions = new StrategyDecisionService(
            new StrategyPolicy()
        );

        this.initiatives = new InitiativePortfolio(1000000);
        this.performance = new StrategicPerformanceMonitor();
        this.risks = new RiskRegister();

        this.environment.on("environmental-factor-added", factor => {
            this.emit("market-intelligence-updated", factor);
        });

        this.initiatives.on("initiative-state-changed", event => {
            this.emit("strategy-execution-updated", event);
        });
    }

    createExecutiveReport(selected, ranking) {
        return Object.freeze({
            organization: this.organization.name,
            industry: this.organization.industry,
            selectedStrategy: {
                name: selected.option.name,
                type: selected.option.type,
                score: selected.score
            },
            alternatives: ranking.map(item => ({
                name: item.option.name,
                score: item.score,
                eligible: item.eligible
            })),
            environment: this.environment.analyze(),
            swotBalance: this.swot.getStrategicBalance(),
            industry: this.industry.evaluate(),
            resources: this.resources.analyze(),
            initiatives: this.initiatives.snapshot(),
            kpis: this.performance.report(),
            risks: this.risks.prioritized()
        });
    }
}

// ============================================================
// DEMONSTRATION
// ============================================================

function runDemo() {
    const organization = new Organization({
        name: "Apex Digital Systems",
        industry: "Enterprise Technology",
        vision: "Lead the enterprise digital transformation market.",
        mission: "Provide secure and differentiated technology services."
    });

    organization.addObjective(
        "OBJ-001",
        "Increase enterprise market share.",
        "2027-12-31"
    );

    organization.addObjective(
        "OBJ-002",
        "Improve operating profitability.",
        "2027-12-31"
    );

    const engine = new StrategicManagementEngine(organization);

    engine.on("market-intelligence-updated", event => {
        console.log("Market intelligence recorded:", event.id);
    });

    engine.environment.register({
        id: "ENV-001",
        category: "TECHNOLOGICAL",
        description: "Rapid cloud adoption",
        impact: 9,
        probability: 8
    });

    engine.environment.register({
        id: "ENV-002",
        category: "LEGAL",
        description: "Data protection obligations",
        impact: 8,
        probability: 9
    });

    engine.swot.add(
        "STRENGTH",
        "Proprietary cybersecurity technology",
        9
    );

    engine.swot.add(
        "WEAKNESS",
        "Limited international distribution",
        6
    );

    engine.swot.add(
        "OPPORTUNITY",
        "Growing enterprise cloud demand",
        9
    );

    engine.swot.add(
        "THREAT",
        "Global competitor price pressure",
        8
    );

    const forces = [
        ["COMPETITIVE_RIVALRY", 8],
        ["NEW_ENTRANTS", 5],
        ["SUBSTITUTES", 6],
        ["BUYER_POWER", 7],
        ["SUPPLIER_POWER", 5]
    ];

    for (const [force, intensity] of forces) {
        engine.industry.assess(
            force,
            intensity,
            `Industry assessment: ${force}`
        );
    }

    engine.resources.add({
        name: "Proprietary security platform",
        valuable: true,
        rare: true,
        inimitable: true,
        organized: true
    });

    engine.resources.add({
        name: "Standard office infrastructure",
        valuable: true,
        rare: false,
        inimitable: false,
        organized: true
    });

    const options = [
        new StrategicOption({
            name: "Enterprise Differentiation",
            type: StrategyType.DIFFERENTIATION,
            marketFit: 9,
            profitability: 8,
            capabilityFit: 8,
            differentiation: 9,
            risk: 3
        }),
        new StrategicOption({
            name: "Low-Cost Expansion",
            type: StrategyType.COST_LEADERSHIP,
            marketFit: 7,
            profitability: 9,
            capabilityFit: 7,
            differentiation: 6,
            risk: 5
        }),
        new StrategicOption({
            name: "Cybersecurity Market Focus",
            type: StrategyType.FOCUS,
            marketFit: 9,
            profitability: 8,
            capabilityFit: 9,
            differentiation: 9,
            risk: 2
        })
    ];

    const ranking = engine.decisions.rank(options);
    const selected = engine.decisions.select(options);

    const initiativeId = engine.initiatives.add({
        name: "Cybersecurity Expansion",
        owner: "Strategy Office",
        budget: 300000
    });

    engine.initiatives.transition(
        initiativeId,
        InitiativeState.APPROVED
    );

    engine.initiatives.transition(
        initiativeId,
        InitiativeState.ACTIVE
    );

    engine.initiatives.recordExpense(
        initiativeId,
        75000
    );

    engine.performance.register({
        name: "Market Share Growth",
        target: 15,
        actual: 11,
        direction: "HIGHER"
    });

    engine.performance.register({
        name: "Operating Cost",
        target: 90,
        actual: 95,
        direction: "LOWER"
    });

    engine.risks.add({
        name: "Regulatory non-compliance",
        category: RiskCategory.REGULATORY,
        probability: 8,
        impact: 9,
        mitigation: "Establish compliance monitoring."
    });

    engine.risks.add({
        name: "Competitive price pressure",
        category: RiskCategory.MARKET,
        probability: 7,
        impact: 6,
        mitigation: "Strengthen differentiated services."
    });

    console.log("\nSTRATEGIC MANAGEMENT REPORT\n");

    console.log(JSON.stringify(
        engine.createExecutiveReport(selected, ranking),
        null,
        2
    ));
}

// ============================================================
// AUTOMATED VALIDATION
// ============================================================

function runTests() {
    const policy = new StrategyPolicy();

    const option = new StrategicOption({
        name: "Focused Differentiation",
        type: StrategyType.FOCUS,
        marketFit: 9,
        profitability: 8,
        capabilityFit: 9,
        differentiation: 9,
        risk: 2
    });

    const service = new StrategyDecisionService(policy);

    assert.equal(service.rank([option]).length, 1);
    assert.equal(service.select([option]).option, option);

    assert.throws(
        () => requireNumber(11, "Score"),
        RangeError
    );

    const portfolio = new InitiativePortfolio(1000);

    const id = portfolio.add({
        name: "Expansion",
        owner: "Manager",
        budget: 500
    });

    assert.throws(
        () => portfolio.recordExpense(id, 100),
        PolicyViolation
    );

    portfolio.transition(id, InitiativeState.APPROVED);
    portfolio.transition(id, InitiativeState.ACTIVE);
    portfolio.recordExpense(id, 100);

    assert.equal(portfolio.snapshot()[0].spent, 100);

    console.log("\nAll strategic management tests passed.");
}

if (require.main === module) {
    runTests();
    runDemo();
}

module.exports = {
    Organization,
    EnvironmentalIntelligence,
    SWOTMatrix,
    IndustryStructure,
    ResourcePortfolio,
    StrategicOption,
    StrategyPolicy,
    StrategyDecisionService,
    InitiativePortfolio,
    StrategicPerformanceMonitor,
    RiskRegister,
    StrategicManagementEngine,
    StrategyType,
    InitiativeState,
    RiskCategory
};
