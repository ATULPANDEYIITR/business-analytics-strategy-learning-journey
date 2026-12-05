"use strict";

/*
 * Business Strategy Event-Driven Decision System
 * Evaluates competitive positioning through:
 * 1. Cost leadership
 * 2. Differentiation
 * 3. Focus
 *
 * Node.js standard library only.
 */

const { EventEmitter } = require("node:events");
const { randomUUID } = require("node:crypto");

const StrategyType = Object.freeze({
    COST_LEADERSHIP: "COST_LEADERSHIP",
    DIFFERENTIATION: "DIFFERENTIATION",
    FOCUS: "FOCUS"
});

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class StrategyEvaluationError extends Error {
    constructor(message) {
        super(message);
        this.name = "StrategyEvaluationError";
    }
}

function validateRange(name, value, min = 0, max = 100) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < min ||
        value > max
    ) {
        throw new ValidationError(
            `${name} must be between ${min} and ${max}.`
        );
    }
}

function validateInvestment(value) {
    validateRange("Investment", value, 0, Number.MAX_SAFE_INTEGER);
}

function normalize(value) {
    return Math.max(0, Math.min(100, value));
}

class MarketSegment {
    constructor(data) {
        this.name = String(data.name ?? "").trim();

        if (!this.name) {
            throw new ValidationError("Segment name is required.");
        }

        this.size = data.size;

        if (
            !Number.isFinite(this.size) ||
            this.size <= 0
        ) {
            throw new ValidationError("Market size must be positive.");
        }

        this.growth = data.growth;
        this.priceSensitivity = data.priceSensitivity;
        this.differentiationDemand = data.differentiationDemand;
        this.competitiveIntensity = data.competitiveIntensity;
        this.profitability = data.profitability;

        for (const [key, value] of Object.entries({
            growth: this.growth,
            priceSensitivity: this.priceSensitivity,
            differentiationDemand: this.differentiationDemand,
            competitiveIntensity: this.competitiveIntensity,
            profitability: this.profitability
        })) {
            validateRange(key, value);
        }

        Object.freeze(this);
    }
}

class StrategyOption {
    constructor(data) {
        if (!Object.values(StrategyType).includes(data.type)) {
            throw new ValidationError("Unknown strategy type.");
        }

        this.id = data.id ?? randomUUID();
        this.type = data.type;
        this.investment = data.investment;
        this.margin = data.margin;
        this.risk = data.risk;
        this.coverage = data.coverage;
        this.advantage = data.advantage;
        this.dependencies = new Set(data.dependencies ?? []);

        validateInvestment(this.investment);

        for (const [name, value] of Object.entries({
            margin: this.margin,
            risk: this.risk,
            coverage: this.coverage,
            advantage: this.advantage
        })) {
            validateRange(name, value);
        }

        Object.freeze(this);
    }
}

class StrategyPolicy {
    constructor(budget, minimumCapabilityFit = 30) {
        validateInvestment(budget);
        validateRange("Minimum capability fit", minimumCapabilityFit);

        if (budget === 0) {
            throw new ValidationError("Budget must be positive.");
        }

        this.budget = budget;
        this.minimumCapabilityFit = minimumCapabilityFit;
        Object.freeze(this);
    }
}

class BusinessStrategyEngine extends EventEmitter {
    constructor(policy) {
        super();

        this.policy = policy;
        this.history = [];
        this.latestResults = new Map();
        this.running = false;
    }

    capabilityFit(strategy, capabilities) {
        const capabilityMap = {
            [StrategyType.COST_LEADERSHIP]: [
                "operationalEfficiency",
                "financialCapacity"
            ],
            [StrategyType.DIFFERENTIATION]: [
                "innovation",
                "brandStrength",
                "customerRelationships"
            ],
            [StrategyType.FOCUS]: [
                "specialization",
                "customerRelationships"
            ]
        };

        const values = capabilityMap[strategy.type].map(key => {
            const value = capabilities[key];
            validateRange(key, value);
            return value;
        });

        return values.reduce((sum, value) => sum + value, 0)
            / values.length;
    }

    marketFit(strategy, segment) {
        switch (strategy.type) {
            case StrategyType.COST_LEADERSHIP:
                return (
                    segment.priceSensitivity * 0.4 +
                    Math.min(100, segment.profitability) * 0.2 +
                    strategy.coverage * 0.2 +
                    20
                );

            case StrategyType.DIFFERENTIATION:
                return (
                    segment.differentiationDemand * 0.45 +
                    segment.profitability * 0.25 +
                    segment.growth * 0.15 +
                    strategy.coverage * 0.15
                );

            case StrategyType.FOCUS:
                return (
                    segment.differentiationDemand * 0.25 +
                    segment.priceSensitivity * 0.15 +
                    segment.profitability * 0.3 +
                    strategy.advantage * 0.3
                );

            default:
                throw new StrategyEvaluationError(
                    "Unsupported strategy."
                );
        }
    }

    evaluate(strategy, segment, capabilities) {
        if (!(strategy instanceof StrategyOption)) {
            throw new ValidationError("Invalid strategy object.");
        }

        if (!(segment instanceof MarketSegment)) {
            throw new ValidationError("Invalid market segment.");
        }

        const capability = this.capabilityFit(
            strategy,
            capabilities
        );

        const market = this.marketFit(strategy, segment);

        const advantage =
            strategy.advantage * 0.6 + market * 0.4;

        const riskPenalty =
            strategy.risk * 0.35 +
            segment.competitiveIntensity * 0.2;

        const score = normalize(
            capability * 0.3 +
            market * 0.3 +
            advantage * 0.4 -
            riskPenalty * 0.25
        );

        const eligible =
            strategy.investment <= this.policy.budget &&
            capability >= this.policy.minimumCapabilityFit;

        return Object.freeze({
            evaluationId: randomUUID(),
            strategyId: strategy.id,
            strategy: strategy.type,
            segment: segment.name,
            capabilityFit: Number(capability.toFixed(2)),
            marketFit: Number(market.toFixed(2)),
            advantage: Number(advantage.toFixed(2)),
            riskPenalty: Number(riskPenalty.toFixed(2)),
            score: Number(score.toFixed(2)),
            investment: strategy.investment,
            eligible,
            timestamp: new Date().toISOString()
        });
    }

    async evaluateAsync(strategy, segment, capabilities) {
        await new Promise(resolve => setImmediate(resolve));

        const result = this.evaluate(
            strategy,
            segment,
            capabilities
        );

        this.history.push(result);
        this.latestResults.set(result.strategyId, result);

        this.emit("strategy:evaluated", result);

        return result;
    }

    async evaluateBatch(strategies, segment, capabilities) {
        if (this.running) {
            throw new StrategyEvaluationError(
                "Another evaluation batch is running."
            );
        }

        if (!Array.isArray(strategies) || strategies.length === 0) {
            throw new ValidationError(
                "At least one strategy is required."
            );
        }

        this.running = true;
        this.emit("batch:started", {
            count: strategies.length
        });

        try {
            const results = await Promise.all(
                strategies.map(strategy =>
                    this.evaluateAsync(
                        strategy,
                        segment,
                        capabilities
                    )
                )
            );

            const ranked = results.sort(
                (a, b) => b.score - a.score
            );

            this.emit("batch:completed", ranked);

            return ranked;
        } catch (error) {
            this.emit("batch:failed", {
                message: error.message
            });

            throw error;
        } finally {
            this.running = false;
        }
    }

    optimizePortfolio(strategies, segment, capabilities) {
        if (strategies.length > 20) {
            throw new ValidationError(
                "Portfolio optimization is limited to 20 options."
            );
        }

        const evaluated = strategies
            .map(strategy => ({
                strategy,
                result: this.evaluate(
                    strategy,
                    segment,
                    capabilities
                )
            }))
            .filter(item => item.result.eligible);

        let best = [];
        let bestScore = 0;
        let bestCost = 0;

        // Exact subset search is appropriate for small strategy portfolios.
        const total = 1 << evaluated.length;

        for (let mask = 1; mask < total; mask++) {
            const selected = [];
            let cost = 0;
            let score = 0;
            let valid = true;
            const ids = new Set();

            for (let i = 0; i < evaluated.length; i++) {
                if ((mask & (1 << i)) === 0) continue;

                const item = evaluated[i];

                if (
                    [...item.strategy.dependencies].some(
                        dependency => !ids.has(dependency)
                    )
                ) {
                    valid = false;
                    break;
                }

                selected.push(item);
                ids.add(item.strategy.id);
                cost += item.strategy.investment;
                score += item.result.score;
            }

            if (!valid || cost > this.policy.budget) continue;

            const types = new Set(
                selected.map(item => item.strategy.type)
            );

            score -= (selected.length - types.size) * 12;

            if (score > bestScore) {
                best = selected;
                bestScore = score;
                bestCost = cost;
            }
        }

        const portfolio = {
            strategies: best.map(item => ({
                id: item.strategy.id,
                type: item.strategy.type,
                score: item.result.score,
                investment: item.strategy.investment
            })),
            totalInvestment: bestCost,
            unusedBudget: this.policy.budget - bestCost,
            portfolioScore: Number(bestScore.toFixed(2))
        };

        this.emit("portfolio:optimized", portfolio);

        return portfolio;
    }

    getAuditLog() {
        return this.history.map(item => ({ ...item }));
    }
}

async function main() {
    const policy = new StrategyPolicy(1000000, 30);

    const engine = new BusinessStrategyEngine(policy);

    engine.on("batch:started", event => {
        console.log("Evaluation started:", event.count);
    });

    engine.on("strategy:evaluated", result => {
        console.log(
            `Evaluated ${result.strategy}: ${result.score}`
        );
    });

    engine.on("batch:completed", () => {
        console.log("Evaluation batch completed.");
    });

    engine.on("batch:failed", error => {
        console.error("Batch failure:", error.message);
    });

    engine.on("portfolio:optimized", portfolio => {
        console.log(
            "Portfolio investment:",
            portfolio.totalInvestment
        );
    });

    const segment = new MarketSegment({
        name: "Premium Enterprise Technology",
        size: 250000,
        growth: 22,
        priceSensitivity: 30,
        differentiationDemand: 90,
        competitiveIntensity: 55,
        profitability: 85
    });

    const capabilities = Object.freeze({
        operationalEfficiency: 85,
        financialCapacity: 85,
        innovation: 90,
        brandStrength: 75,
        customerRelationships: 80,
        specialization: 95
    });

    const strategies = [
        new StrategyOption({
            type: StrategyType.COST_LEADERSHIP,
            investment: 400000,
            margin: 15,
            risk: 35,
            coverage: 95,
            advantage: 85
        }),
        new StrategyOption({
            type: StrategyType.DIFFERENTIATION,
            investment: 600000,
            margin: 35,
            risk: 45,
            coverage: 75,
            advantage: 90
        }),
        new StrategyOption({
            type: StrategyType.FOCUS,
            investment: 250000,
            margin: 30,
            risk: 25,
            coverage: 35,
            advantage: 88
        })
    ];

    try {
        const results = await engine.evaluateBatch(
            strategies,
            segment,
            capabilities
        );

        console.log("\nRANKED STRATEGIES");
        console.table(results);

        console.log("\nOPTIMIZED PORTFOLIO");
        console.log(
            JSON.stringify(
                engine.optimizePortfolio(
                    strategies,
                    segment,
                    capabilities
                ),
                null,
                2
            )
        );

        console.log("\nAUDIT RECORDS:", engine.getAuditLog().length);

        // Invalid investment must be rejected.
        try {
            new StrategyOption({
                type: StrategyType.FOCUS,
                investment: -500,
                margin: 20,
                risk: 30,
                coverage: 20,
                advantage: 70
            });
        } catch (error) {
            console.log("Validation test:", error.message);
        }
    } catch (error) {
        console.error("Execution failed:", error.message);
        process.exitCode = 1;
    }
}

main();
