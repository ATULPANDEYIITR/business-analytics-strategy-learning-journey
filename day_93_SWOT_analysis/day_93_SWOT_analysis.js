"use strict";

/*
 * SWOT Analysis: Event-Driven Strategic Evaluation Engine
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library
 *
 * Features:
 * - EventEmitter-based factor management
 * - Asynchronous evidence verification
 * - SWOT classification
 * - Risk and opportunity evaluation
 * - TOWS strategy generation
 * - Strategy prioritization
 * - Resource allocation
 * - JSON report persistence
 */

const fs = require("node:fs/promises");
const path = require("node:path");
const { EventEmitter } = require("node:events");

const Category = Object.freeze({
    STRENGTH: "strength",
    WEAKNESS: "weakness",
    OPPORTUNITY: "opportunity",
    THREAT: "threat"
});

const StrategyType = Object.freeze({
    SO: "SO",
    WO: "WO",
    ST: "ST",
    WT: "WT"
});

const ORIGIN = Object.freeze({
    strength: "internal",
    weakness: "internal",
    opportunity: "external",
    threat: "external"
});

class SWOTError extends Error {
    constructor(message) {
        super(message);
        this.name = "SWOTError";
    }
}

function validateFactor(factor) {
    if (!factor || typeof factor !== "object") {
        throw new SWOTError("Factor must be an object.");
    }

    if (!Object.values(Category).includes(factor.category)) {
        throw new SWOTError("Invalid SWOT category.");
    }

    for (const field of ["id", "description", "evidence", "owner"]) {
        if (
            typeof factor[field] !== "string" ||
            factor[field].trim() === ""
        ) {
            throw new SWOTError(`Invalid ${field}.`);
        }
    }

    if (
        !Number.isInteger(factor.impact) ||
        factor.impact < 1 ||
        factor.impact > 5
    ) {
        throw new SWOTError("Impact must be an integer from 1 to 5.");
    }

    if (
        typeof factor.confidence !== "number" ||
        !Number.isFinite(factor.confidence) ||
        factor.confidence < 0 ||
        factor.confidence > 1
    ) {
        throw new SWOTError("Confidence must be between 0 and 1.");
    }

    return Object.freeze({
        ...factor,
        origin: ORIGIN[factor.category],
        priority: Number(
            (factor.impact * factor.confidence).toFixed(2)
        )
    });
}

class EvidenceVerifier {
    constructor(verificationDelay = 5) {
        this.verificationDelay = verificationDelay;
    }

    async verify(factor) {
        // Simulates an asynchronous evidence verification service.
        await new Promise(resolve =>
            setTimeout(resolve, this.verificationDelay)
        );

        return factor.evidence.trim().length >= 5;
    }
}

class SWOTEngine extends EventEmitter {
    #factors = new Map();
    #strategies = [];
    #verifier;

    constructor(organization, verifier = new EvidenceVerifier()) {
        super();

        if (
            typeof organization !== "string" ||
            organization.trim() === ""
        ) {
            throw new SWOTError("Organization is required.");
        }

        this.organization = organization;
        this.#verifier = verifier;
    }

    async addFactor(rawFactor) {
        const factor = validateFactor(rawFactor);

        if (this.#factors.has(factor.id)) {
            throw new SWOTError(
                `Duplicate factor ID: ${factor.id}`
            );
        }

        if (!(await this.#verifier.verify(factor))) {
            throw new SWOTError(
                `Evidence verification failed: ${factor.id}`
            );
        }

        this.#factors.set(factor.id, factor);

        this.emit("factorAdded", factor);

        return factor;
    }

    getFactors(category = null) {
        return [...this.#factors.values()]
            .filter(factor =>
                category === null || factor.category === category
            )
            .sort((a, b) => b.priority - a.priority);
    }

    getFactor(id) {
        return this.#factors.get(id) ?? null;
    }

    generateStrategies() {
        const groups = {
            strength: this.getFactors(Category.STRENGTH),
            weakness: this.getFactors(Category.WEAKNESS),
            opportunity: this.getFactors(Category.OPPORTUNITY),
            threat: this.getFactors(Category.THREAT)
        };

        const definitions = [
            [StrategyType.SO, "strength", "opportunity"],
            [StrategyType.WO, "weakness", "opportunity"],
            [StrategyType.ST, "strength", "threat"],
            [StrategyType.WT, "weakness", "threat"]
        ];

        const strategies = [];

        for (const [type, leftKey, rightKey] of definitions) {
            for (const left of groups[leftKey]) {
                for (const right of groups[rightKey]) {
                    const benefit = Math.max(
                        1,
                        Math.min(
                            10,
                            Math.round(
                                (left.priority + right.priority)
                                * 2
                            )
                        )
                    );

                    const feasibility = Number(
                        ((left.confidence + right.confidence) / 2)
                            .toFixed(2)
                    );

                    const cost = Math.max(1, 11 - benefit);

                    strategies.push(Object.freeze({
                        id: `${type}-${left.id}-${right.id}`,
                        type,
                        factors: [left.id, right.id],
                        benefit,
                        cost,
                        feasibility,
                        score: Number(
                            (benefit * feasibility / cost).toFixed(2)
                        )
                    }));
                }
            }
        }

        this.#strategies = strategies.sort(
            (a, b) => b.score - a.score
        );

        this.emit("strategiesGenerated", this.#strategies);

        return [...this.#strategies];
    }

    evaluateMergeLikeDecision(strategyId, maximumCost) {
        const strategy = this.#strategies.find(
            item => item.id === strategyId
        );

        if (!strategy) {
            throw new SWOTError("Unknown strategy.");
        }

        if (!Number.isFinite(maximumCost) || maximumCost < 0) {
            throw new SWOTError("Invalid resource limit.");
        }

        const eligible =
            strategy.cost <= maximumCost &&
            strategy.feasibility >= 0.5;

        this.emit("strategyEvaluated", {
            strategyId,
            eligible
        });

        return {
            strategyId,
            eligible,
            reason: eligible
                ? "Resource and feasibility conditions satisfied."
                : "Insufficient resources or feasibility."
        };
    }

    allocateResources(totalBudget) {
        if (
            !Number.isFinite(totalBudget) ||
            totalBudget <= 0
        ) {
            throw new SWOTError("Budget must be positive.");
        }

        if (this.#strategies.length === 0) {
            throw new SWOTError("No strategies available.");
        }

        const totalCost = this.#strategies.reduce(
            (sum, item) => sum + item.cost,
            0
        );

        const allocations = this.#strategies.map(strategy => ({
            strategyId: strategy.id,
            allocation: Number(
                (
                    totalBudget *
                    strategy.cost /
                    totalCost
                ).toFixed(2)
            )
        }));

        return allocations;
    }

    report() {
        return {
            organization: this.organization,
            factors: Object.fromEntries(
                Object.values(Category).map(category => [
                    category,
                    this.getFactors(category)
                ])
            ),
            strategies: this.#strategies
        };
    }
}

async function saveReport(report, filename) {
    const destination = path.resolve(filename);

    if (path.extname(destination).toLowerCase() !== ".json") {
        throw new SWOTError("Report must use JSON format.");
    }

    const temporary = `${destination}.tmp`;

    try {
        await fs.writeFile(
            temporary,
            JSON.stringify(report, null, 2),
            { encoding: "utf8", mode: 0o600 }
        );

        await fs.rename(temporary, destination);
    } catch (error) {
        await fs.rm(temporary, { force: true }).catch(() => {});
        throw new SWOTError(`Report saving failed: ${error.message}`);
    }
}

async function main() {
    const engine = new SWOTEngine(
        "Enterprise Technology Services"
    );

    engine.on("factorAdded", factor => {
        console.log(`Registered ${factor.category}: ${factor.id}`);
    });

    engine.on("strategiesGenerated", strategies => {
        console.log(`Generated ${strategies.length} strategies.`);
    });

    const factors = [
        {
            id: "S1",
            category: Category.STRENGTH,
            description: "Experienced technical workforce",
            impact: 5,
            confidence: 0.95,
            evidence: "Workforce assessment",
            owner: "Human Resources"
        },
        {
            id: "S2",
            category: Category.STRENGTH,
            description: "Established enterprise customers",
            impact: 4,
            confidence: 0.9,
            evidence: "Customer retention report",
            owner: "Business Development"
        },
        {
            id: "W1",
            category: Category.WEAKNESS,
            description: "Legacy technology infrastructure",
            impact: 5,
            confidence: 0.95,
            evidence: "Infrastructure audit",
            owner: "IT Operations"
        },
        {
            id: "W2",
            category: Category.WEAKNESS,
            description: "Limited R&D funding",
            impact: 4,
            confidence: 0.85,
            evidence: "Financial assessment",
            owner: "Finance"
        },
        {
            id: "O1",
            category: Category.OPPORTUNITY,
            description: "Growing cloud services demand",
            impact: 5,
            confidence: 0.9,
            evidence: "Market demand report",
            owner: "Strategy"
        },
        {
            id: "O2",
            category: Category.OPPORTUNITY,
            description: "Cybersecurity market expansion",
            impact: 4,
            confidence: 0.95,
            evidence: "Industry market report",
            owner: "Sales"
        },
        {
            id: "T1",
            category: Category.THREAT,
            description: "Increasing cyberattack frequency",
            impact: 5,
            confidence: 0.95,
            evidence: "Threat intelligence report",
            owner: "Security"
        },
        {
            id: "T2",
            category: Category.THREAT,
            description: "Intensifying competition",
            impact: 4,
            confidence: 0.9,
            evidence: "Competitor assessment",
            owner: "Strategy"
        }
    ];

    // Verify independent evidence submissions concurrently.
    await Promise.all(
        factors.map(factor => engine.addFactor(factor))
    );

    console.log("\nSWOT FACTOR PRIORITIES");

    for (const category of Object.values(Category)) {
        console.log(`\n${category.toUpperCase()}`);

        for (const factor of engine.getFactors(category)) {
            console.log(
                `${factor.id}: ${factor.description} | ` +
                `Priority=${factor.priority}`
            );
        }
    }

    const strategies = engine.generateStrategies();

    console.log("\nTOWS STRATEGY RANKING");

    for (const strategy of strategies) {
        console.log(
            `${strategy.id} | Score=${strategy.score} | ` +
            `Cost=${strategy.cost}`
        );
    }

    if (strategies.length > 0) {
        console.log(
            "\nStrategy evaluation:",
            engine.evaluateMergeLikeDecision(
                strategies[0].id,
                5
            )
        );
    }

    console.log("\nRESOURCE ALLOCATION");

    console.table(engine.allocateResources(100000));

    await saveReport(
        engine.report(),
        "swot_analysis_report.json"
    );

    console.log("\nReport saved successfully.");
}

main().catch(error => {
    console.error("SWOT execution failed:", error.message);
    process.exitCode = 1;
});
