"use strict";

/*
 * Competitive Strategy and Competitor Intelligence Engine
 *
 * Node.js 18+
 *
 * Features:
 * - Event-driven competitor intelligence
 * - Competitor profiles and market observations
 * - Strategic positioning evaluation
 * - Relative market-share analysis
 * - Competitive benchmarking
 * - Market segment prioritization
 * - Threat monitoring
 * - Strategic response evaluation
 * - Asynchronous report generation
 * - Input validation and event auditing
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");
const path = require("node:path");
const crypto = require("node:crypto");

class DomainError extends Error {
    constructor(message) {
        super(message);
        this.name = "DomainError";
    }
}

const Strategy = Object.freeze({
    COST: "cost_leadership",
    DIFFERENTIATION: "differentiation",
    FOCUS: "focus",
    INTEGRATED: "integrated"
});

const REQUIRED_METRICS = [
    "productQuality",
    "innovation",
    "customerSatisfaction",
    "distributionStrength",
    "brandStrength",
    "operationalEfficiency"
];

const WEIGHTS = Object.freeze({
    marketShare: 0.15,
    priceCompetitiveness: 0.15,
    productQuality: 0.15,
    innovation: 0.15,
    customerSatisfaction: 0.15,
    distributionStrength: 0.10,
    brandStrength: 0.10,
    operationalEfficiency: 0.05
});

function validateName(value, label) {
    if (
        typeof value !== "string" ||
        value.trim().length === 0 ||
        value.length > 100
    ) {
        throw new DomainError(`${label} must contain 1-100 characters.`);
    }
}

function validateScore(value, label) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < 0 ||
        value > 100
    ) {
        throw new DomainError(`${label} must be between 0 and 100.`);
    }
}

function validateEntity(entity) {
    if (!entity || typeof entity !== "object") {
        throw new DomainError("Entity must be an object.");
    }

    validateName(entity.name, "Entity name");
    validateScore(entity.marketShare, "Market share");
    validateScore(entity.priceIndex, "Price index");

    for (const metric of REQUIRED_METRICS) {
        validateScore(entity[metric], metric);
    }

    if (!Object.values(Strategy).includes(entity.strategy)) {
        throw new DomainError("Unknown competitive strategy.");
    }

    return true;
}

function normalizeEntity(entity) {
    validateEntity(entity);

    return Object.freeze({
        id: entity.id || crypto.randomUUID(),
        name: entity.name.trim(),
        marketShare: entity.marketShare,
        priceIndex: entity.priceIndex,
        productQuality: entity.productQuality,
        innovation: entity.innovation,
        customerSatisfaction: entity.customerSatisfaction,
        distributionStrength: entity.distributionStrength,
        brandStrength: entity.brandStrength,
        operationalEfficiency: entity.operationalEfficiency,
        strategy: entity.strategy
    });
}

class CompetitorRegistry extends EventEmitter {
    #competitors = new Map();

    register(entity) {
        const competitor = normalizeEntity(entity);
        const key = competitor.name.toLowerCase();

        if (this.#competitors.has(key)) {
            throw new DomainError(
                `Competitor already registered: ${competitor.name}`
            );
        }

        this.#competitors.set(key, competitor);

        this.emit("competitor:registered", {
            id: competitor.id,
            name: competitor.name
        });

        return competitor;
    }

    update(name, changes) {
        const key = name.toLowerCase();
        const existing = this.#competitors.get(key);

        if (!existing) {
            throw new DomainError(`Unknown competitor: ${name}`);
        }

        const updated = normalizeEntity({
            ...existing,
            ...changes,
            id: existing.id,
            name: existing.name
        });

        this.#competitors.set(key, updated);

        this.emit("competitor:updated", {
            name: updated.name,
            previous: existing,
            current: updated
        });

        return updated;
    }

    remove(name) {
        const key = name.toLowerCase();

        if (!this.#competitors.has(key)) {
            return false;
        }

        const removed = this.#competitors.get(key);
        this.#competitors.delete(key);

        this.emit("competitor:removed", {
            name: removed.name
        });

        return true;
    }

    get(name) {
        return this.#competitors.get(name.toLowerCase()) || null;
    }

    list() {
        return [...this.#competitors.values()];
    }
}

class MarketIntelligence extends EventEmitter {
    #observations = [];

    record(observation) {
        if (!observation || typeof observation !== "object") {
            throw new DomainError("Invalid market observation.");
        }

        validateName(observation.competitor, "Competitor");
        validateName(observation.category, "Observation category");

        if (
            typeof observation.description !== "string" ||
            observation.description.trim().length === 0 ||
            observation.description.length > 1000
        ) {
            throw new DomainError("Observation description is invalid.");
        }

        const severity = observation.severity;

        if (!Number.isInteger(severity) || severity < 1 || severity > 5) {
            throw new DomainError("Severity must be between 1 and 5.");
        }

        const item = Object.freeze({
            id: crypto.randomUUID(),
            competitor: observation.competitor,
            category: observation.category,
            description: observation.description,
            severity,
            recordedAt: new Date().toISOString()
        });

        this.#observations.push(item);

        this.emit("market:observation", item);

        return item;
    }

    getHighPriority(minimumSeverity = 4) {
        return this.#observations.filter(
            item => item.severity >= minimumSeverity
        );
    }

    list() {
        return [...this.#observations];
    }
}

class CompetitiveEngine {
    constructor(registry) {
        if (!(registry instanceof CompetitorRegistry)) {
            throw new DomainError("A valid competitor registry is required.");
        }

        this.registry = registry;
    }

    static score(entity) {
        validateEntity(entity);

        const metrics = {
            marketShare: entity.marketShare,
            priceCompetitiveness: Math.max(
                0,
                Math.min(100, 200 - entity.priceIndex)
            ),
            productQuality: entity.productQuality,
            innovation: entity.innovation,
            customerSatisfaction: entity.customerSatisfaction,
            distributionStrength: entity.distributionStrength,
            brandStrength: entity.brandStrength,
            operationalEfficiency: entity.operationalEfficiency
        };

        return Number(
            Object.entries(WEIGHTS)
                .reduce(
                    (total, [metric, weight]) =>
                        total + metrics[metric] * weight,
                    0
                )
                .toFixed(2)
        );
    }

    benchmark(ownCompany) {
        validateEntity(ownCompany);

        const competitors = this.registry.list();

        if (competitors.length === 0) {
            throw new DomainError("No competitors available.");
        }

        const results = [
            ownCompany,
            ...competitors
        ].map(entity => ({
            name: entity.name,
            score: CompetitiveEngine.score(entity),
            marketShare: entity.marketShare,
            strategy: entity.strategy
        }));

        return results.sort(
            (a, b) => b.score - a.score
        );
    }

    relativeMarketShare(ownCompany) {
        validateEntity(ownCompany);

        const competitors = this.registry.list();

        const largestShare = Math.max(
            ...competitors.map(item => item.marketShare),
            0
        );

        return largestShare === 0
            ? 0
            : Number(
                (ownCompany.marketShare / largestShare).toFixed(3)
            );
    }

    strategyDistance(company, competitor) {
        validateEntity(company);
        validateEntity(competitor);

        const attributes = [
            "priceIndex",
            ...REQUIRED_METRICS
        ];

        const distance = Math.sqrt(
            attributes.reduce(
                (sum, attribute) =>
                    sum + Math.pow(
                        company[attribute] - competitor[attribute],
                        2
                    ),
                0
            )
        );

        return Number(distance.toFixed(2));
    }

    segmentEvaluation(segments) {
        if (!Array.isArray(segments) || segments.length === 0) {
            throw new DomainError("At least one market segment is required.");
        }

        const names = new Set();

        const results = segments.map(segment => {
            validateName(segment.name, "Segment name");

            if (names.has(segment.name.toLowerCase())) {
                throw new DomainError("Duplicate market segment.");
            }

            names.add(segment.name.toLowerCase());

            validateScore(segment.growth, "Segment growth");
            validateScore(segment.profitability, "Profitability");
            validateScore(segment.accessibility, "Accessibility");
            validateScore(segment.strategicFit, "Strategic fit");

            const score =
                segment.growth * 0.20 +
                segment.profitability * 0.30 +
                segment.accessibility * 0.20 +
                segment.strategicFit * 0.30;

            return {
                name: segment.name,
                attractiveness: Number(score.toFixed(2))
            };
        });

        return results.sort(
            (a, b) => b.attractiveness - a.attractiveness
        );
    }
}

class StrategyMonitor extends EventEmitter {
    constructor(registry, intelligence) {
        super();

        this.registry = registry;
        this.intelligence = intelligence;

        registry.on("competitor:updated", event => {
            this.emit("strategy:reassessment", {
                competitor: event.name,
                timestamp: new Date().toISOString()
            });
        });

        intelligence.on("market:observation", observation => {
            if (observation.severity >= 4) {
                this.emit("strategy:alert", observation);
            }
        });
    }
}

class StrategyReport {
    static create(company, engine, intelligence, segments) {
        const benchmark = engine.benchmark(company);

        const weakestMetric = [...REQUIRED_METRICS]
            .sort(
                (a, b) => company[a] - company[b]
            )[0];

        const highestThreats = intelligence.getHighPriority();

        const segmentRanking = engine.segmentEvaluation(segments);

        const recommendations = [
            `Improve ${weakestMetric} through targeted investment.`
        ];

        if (engine.relativeMarketShare(company) < 1) {
            recommendations.push(
                "Strengthen competitive position against the market leader."
            );
        }

        if (highestThreats.length > 0) {
            recommendations.push(
                "Review high-severity competitor developments."
            );
        }

        if (company.innovation < 60) {
            recommendations.push(
                "Increase innovation capacity and product development."
            );
        }

        recommendations.push(
            `Evaluate the ${segmentRanking[0].name} market segment.`
        );

        return {
            reportId: crypto.randomUUID(),
            generatedAt: new Date().toISOString(),
            company: company.name,
            benchmark,
            relativeMarketShare: engine.relativeMarketShare(company),
            strongestCompetitor: benchmark
                .filter(item => item.name !== company.name)[0].name,
            weakestMetric,
            segmentRanking,
            highestThreats,
            recommendations
        };
    }
}

async function saveReport(report, filename) {
    const resolved = path.resolve(filename);

    if (path.extname(resolved).toLowerCase() !== ".json") {
        throw new DomainError("Report must have a JSON extension.");
    }

    // Exclusive creation prevents accidental overwriting.
    const handle = await fs.open(resolved, "wx", 0o600);

    try {
        await handle.writeFile(
            JSON.stringify(report, null, 2),
            "utf8"
        );
    } finally {
        await handle.close();
    }
}

async function main() {
    const registry = new CompetitorRegistry();
    const intelligence = new MarketIntelligence();

    const monitor = new StrategyMonitor(
        registry,
        intelligence
    );

    const company = normalizeEntity({
        name: "Apex Technologies",
        marketShare: 22,
        priceIndex: 105,
        productQuality: 84,
        innovation: 78,
        customerSatisfaction: 82,
        distributionStrength: 75,
        brandStrength: 80,
        operationalEfficiency: 76,
        strategy: Strategy.DIFFERENTIATION
    });

    const competitorData = [
        {
            name: "Vertex Systems",
            marketShare: 35,
            priceIndex: 95,
            productQuality: 82,
            innovation: 85,
            customerSatisfaction: 79,
            distributionStrength: 90,
            brandStrength: 88,
            operationalEfficiency: 84,
            strategy: Strategy.INTEGRATED
        },
        {
            name: "Nova Digital",
            marketShare: 18,
            priceIndex: 80,
            productQuality: 73,
            innovation: 70,
            customerSatisfaction: 76,
            distributionStrength: 68,
            brandStrength: 72,
            operationalEfficiency: 90,
            strategy: Strategy.COST
        },
        {
            name: "Orion Innovations",
            marketShare: 12,
            priceIndex: 120,
            productQuality: 94,
            innovation: 95,
            customerSatisfaction: 88,
            distributionStrength: 65,
            brandStrength: 85,
            operationalEfficiency: 70,
            strategy: Strategy.DIFFERENTIATION
        }
    ];

    for (const competitor of competitorData) {
        registry.register(competitor);
    }

    monitor.on("strategy:alert", observation => {
        console.log(
            `[ALERT] ${observation.competitor}: ${observation.description}`
        );
    });

    monitor.on("strategy:reassessment", event => {
        console.log(
            `[REASSESSMENT] ${event.competitor}`
        );
    });

    intelligence.record({
        competitor: "Vertex Systems",
        category: "Pricing",
        description: "Competitor announced a new enterprise pricing model.",
        severity: 4
    });

    intelligence.record({
        competitor: "Orion Innovations",
        category: "Innovation",
        description: "Competitor released a new premium product.",
        severity: 5
    });

    const engine = new CompetitiveEngine(registry);

    const segments = [
        {
            name: "Enterprise Solutions",
            growth: 18,
            profitability: 85,
            accessibility: 70,
            strategicFit: 90
        },
        {
            name: "Small Business",
            growth: 25,
            profitability: 65,
            accessibility: 90,
            strategicFit: 75
        },
        {
            name: "Public Sector",
            growth: 12,
            profitability: 78,
            accessibility: 60,
            strategicFit: 88
        }
    ];

    const report = StrategyReport.create(
        company,
        engine,
        intelligence,
        segments
    );

    console.log("\nCOMPETITIVE INTELLIGENCE REPORT");
    console.log("================================");

    console.log(JSON.stringify(report, null, 2));

    console.log("\nCOMPETITOR UPDATE SIMULATION");

    registry.update("Vertex Systems", {
        innovation: 92
    });

    console.log("\nSTRATEGIC ANALYSIS COMPLETE.");
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
