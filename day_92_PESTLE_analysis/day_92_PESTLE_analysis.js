"use strict";

/*
 * PESTLE Analysis and Strategic Decision Engine
 * Node.js 18+
 *
 * Event-driven assessment, configurable policies,
 * factor lifecycle, scenario simulation and reporting.
 */

const fs = require("node:fs/promises");
const EventEmitter = require("node:events");

const CATEGORIES = Object.freeze([
    "Political",
    "Economic",
    "Social",
    "Technological",
    "Legal",
    "Environmental"
]);

const PRIORITIES = Object.freeze({
    CRITICAL: "Critical",
    HIGH: "High",
    MEDIUM: "Medium",
    LOW: "Low"
});

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class ConflictError extends Error {
    constructor(message) {
        super(message);
        this.name = "ConflictError";
    }
}

class PESTLEFactor {
    constructor(data) {
        this.id = String(data.id ?? "").trim();
        this.category = data.category;
        this.title = String(data.title ?? "").trim();
        this.description = String(data.description ?? "").trim();
        this.likelihood = data.likelihood;
        this.impact = data.impact;
        this.owner = String(data.owner ?? "").trim();
        this.evidence = String(data.evidence ?? "").trim();
        this.mitigation = String(data.mitigation ?? "");
        this.opportunity = data.opportunity === true;
        this.tags = Object.freeze([...(data.tags ?? [])]);
        this.version = data.version ?? 1;

        this.validate();
        Object.freeze(this);
    }

    validate() {
        if (!this.id || !this.title || !this.description || !this.owner) {
            throw new ValidationError(
                "ID, title, description and owner are required."
            );
        }

        if (!CATEGORIES.includes(this.category)) {
            throw new ValidationError("Unknown PESTLE category.");
        }

        for (const value of [this.likelihood, this.impact]) {
            if (!Number.isInteger(value) || value < 1 || value > 5) {
                throw new ValidationError(
                    "Likelihood and impact must be integers from 1 to 5."
                );
            }
        }

        if (!Array.isArray(this.tags)) {
            throw new ValidationError("Tags must be an array.");
        }
    }

    get score() {
        return this.likelihood * this.impact;
    }

    get priority() {
        if (this.score >= 20) return PRIORITIES.CRITICAL;
        if (this.score >= 15) return PRIORITIES.HIGH;
        if (this.score >= 8) return PRIORITIES.MEDIUM;
        return PRIORITIES.LOW;
    }

    get type() {
        return this.opportunity ? "Opportunity" : "Threat";
    }

    toJSON() {
        return {
            ...this,
            score: this.score,
            priority: this.priority,
            type: this.type
        };
    }
}

class StrategicPolicy {
    constructor() {
        this.weights = new Map(
            CATEGORIES.map(category => [category, 1])
        );

        this.thresholds = Object.freeze({
            critical: 20,
            high: 15,
            medium: 8
        });
    }

    setWeight(category, weight) {
        if (!this.weights.has(category)) {
            throw new ValidationError("Invalid category.");
        }

        if (!Number.isFinite(weight) || weight <= 0 || weight > 10) {
            throw new ValidationError("Weight must be between 0 and 10.");
        }

        this.weights.set(category, weight);
    }

    calculate(factor) {
        return factor.score * this.weights.get(factor.category);
    }
}

class PESTLEEngine extends EventEmitter {
    #factors = new Map();
    #revision = 0;

    constructor(organisation, industry, country) {
        super();

        if (![organisation, industry, country].every(
            value => typeof value === "string" && value.trim()
        )) {
            throw new ValidationError("Invalid organisation details.");
        }

        this.organisation = organisation;
        this.industry = industry;
        this.country = country;
        this.policy = new StrategicPolicy();
    }

    get revision() {
        return this.#revision;
    }

    addFactor(data) {
        const factor = new PESTLEFactor(data);

        if (this.#factors.has(factor.id)) {
            throw new ConflictError("Factor already exists.");
        }

        this.#factors.set(factor.id, factor);
        this.#revision++;

        this.emit("factorAdded", factor.toJSON());

        return factor;
    }

    updateFactor(id, changes, expectedVersion) {
        const current = this.#factors.get(id);

        if (!current) {
            throw new ValidationError("Factor not found.");
        }

        if (expectedVersion !== current.version) {
            throw new ConflictError("Stale factor version.");
        }

        const updated = new PESTLEFactor({
            ...current,
            ...changes,
            id,
            version: current.version + 1
        });

        this.#factors.set(id, updated);
        this.#revision++;

        this.emit("factorUpdated", updated.toJSON());

        return updated;
    }

    removeFactor(id) {
        const factor = this.#factors.get(id);

        if (!factor) {
            throw new ValidationError("Factor not found.");
        }

        this.#factors.delete(id);
        this.#revision++;

        this.emit("factorRemoved", { id });

        return true;
    }

    getFactor(id) {
        return this.#factors.get(id) ?? null;
    }

    getFactors() {
        return [...this.#factors.values()];
    }

    rankedFactors() {
        return this.getFactors().sort(
            (a, b) =>
                this.policy.calculate(b) - this.policy.calculate(a)
                || b.score - a.score
        );
    }

    categoryStatistics() {
        const result = new Map();

        for (const category of CATEGORIES) {
            const items = this.getFactors().filter(
                factor => factor.category === category
            );

            const total = items.reduce(
                (sum, factor) => sum + factor.score,
                0
            );

            result.set(category, {
                count: items.length,
                average: items.length
                    ? Number((total / items.length).toFixed(2))
                    : 0,
                threats: items.filter(f => !f.opportunity).length,
                opportunities: items.filter(f => f.opportunity).length,
                weightedScore: Number(
                    items.reduce(
                        (sum, f) => sum + this.policy.calculate(f),
                        0
                    ).toFixed(2)
                )
            });
        }

        return Object.fromEntries(result);
    }

    simulateScenario({ likelihood = 0, impact = 0 } = {}) {
        for (const adjustment of [likelihood, impact]) {
            if (!Number.isInteger(adjustment) ||
                adjustment < -4 || adjustment > 4) {
                throw new ValidationError("Invalid scenario adjustment.");
            }
        }

        return this.rankedFactors().map(factor => {
            const newLikelihood = Math.max(
                1, Math.min(5, factor.likelihood + likelihood)
            );

            const newImpact = Math.max(
                1, Math.min(5, factor.impact + impact)
            );

            return {
                id: factor.id,
                category: factor.category,
                originalScore: factor.score,
                scenarioScore: newLikelihood * newImpact
            };
        });
    }

    assess() {
        const ranked = this.rankedFactors();

        return {
            organisation: this.organisation,
            industry: this.industry,
            country: this.country,
            revision: this.#revision,
            generatedAt: new Date().toISOString(),
            totalFactors: ranked.length,
            categoryStatistics: this.categoryStatistics(),
            threats: ranked.filter(f => !f.opportunity).map(f => f.toJSON()),
            opportunities: ranked.filter(f => f.opportunity).map(f => f.toJSON()),
            criticalFactors: ranked.filter(
                f => f.priority === PRIORITIES.CRITICAL
            ).map(f => f.toJSON())
        };
    }

    async exportJSON(filename) {
        const report = this.assess();

        await fs.mkdir(
            require("node:path").dirname(filename),
            { recursive: true }
        );

        await fs.writeFile(
            filename,
            JSON.stringify(report, null, 2),
            { encoding: "utf8", mode: 0o600 }
        );

        return filename;
    }
}

async function main() {
    const engine = new PESTLEEngine(
        "National Digital Infrastructure Ltd",
        "Information Technology",
        "India"
    );

    engine.on("factorAdded", factor => {
        console.log(`EVENT: Added ${factor.id}`);
    });

    engine.on("factorUpdated", factor => {
        console.log(`EVENT: Updated ${factor.id}`);
    });

    const examples = [
        {
            id: "P001",
            category: "Political",
            title: "Digital infrastructure policy",
            description: "Government support for digital infrastructure.",
            likelihood: 4,
            impact: 5,
            owner: "Policy Team",
            evidence: "Policy monitoring",
            mitigation: "Monitor policy developments."
        },
        {
            id: "E001",
            category: "Economic",
            title: "Interest rate volatility",
            description: "Financing costs may affect investment.",
            likelihood: 3,
            impact: 4,
            owner: "Finance Team",
            evidence: "Market analysis"
        },
        {
            id: "S001",
            category: "Social",
            title: "Digital literacy expansion",
            description: "Digital adoption creates market opportunities.",
            likelihood: 4,
            impact: 4,
            owner: "Research Team",
            evidence: "Adoption study",
            opportunity: true
        },
        {
            id: "T001",
            category: "Technological",
            title: "Cybersecurity threats",
            description: "Advanced attacks can disrupt operations.",
            likelihood: 5,
            impact: 5,
            owner: "Security Team",
            evidence: "Threat intelligence",
            mitigation: "Strengthen security monitoring."
        },
        {
            id: "L001",
            category: "Legal",
            title: "Data protection compliance",
            description: "Privacy obligations affect data processing.",
            likelihood: 4,
            impact: 5,
            owner: "Legal Team",
            evidence: "Compliance assessment"
        },
        {
            id: "ENV001",
            category: "Environmental",
            title: "Data centre energy demand",
            description: "Energy costs and environmental impact may rise.",
            likelihood: 4,
            impact: 4,
            owner: "Infrastructure Team",
            evidence: "Energy assessment"
        },
        {
            id: "T002",
            category: "Technological",
            title: "Cloud automation",
            description: "Automation can improve service scalability.",
            likelihood: 4,
            impact: 4,
            owner: "Engineering Team",
            evidence: "Technology assessment",
            opportunity: true
        }
    ];

    for (const data of examples) {
        engine.addFactor(data);
    }

    engine.policy.setWeight("Technological", 1.3);
    engine.policy.setWeight("Legal", 1.2);

    const before = engine.revision;

    engine.updateFactor(
        "E001",
        { likelihood: 4 },
        1
    );

    console.log("Revision:", before, "->", engine.revision);

    console.log("\nPRIORITISED FACTORS");

    for (const factor of engine.rankedFactors()) {
        console.log({
            id: factor.id,
            category: factor.category,
            score: factor.score,
            priority: factor.priority,
            type: factor.type
        });
    }

    console.log("\nCATEGORY STATISTICS");
    console.log(engine.categoryStatistics());

    console.log("\nSCENARIO");
    console.log(engine.simulateScenario({
        likelihood: 1,
        impact: 0
    }));

    const report = engine.assess();

    await engine.exportJSON("output/pestle-report.json");

    console.log("\nEXECUTIVE REPORT");
    console.log(JSON.stringify(report, null, 2));

    try {
        engine.updateFactor("T001", { impact: 6 }, 1);
    } catch (error) {
        console.log("Expected validation failure:", error.message);
    }
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
