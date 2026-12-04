"use strict";

/*
 * Value Chain Analysis
 * Event-driven competitive advantage and strategic decision engine.
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");

const Category = Object.freeze({
    PRIMARY: "PRIMARY",
    SUPPORT: "SUPPORT"
});

const ActivityStatus = Object.freeze({
    STRENGTH: "STRENGTH",
    PARITY: "PARITY",
    WEAKNESS: "WEAKNESS",
    UNBENCHMARKED: "UNBENCHMARKED"
});

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class ValueChainActivity {
    constructor({
        id,
        name,
        category,
        cost,
        performance,
        strategicImportance,
        benchmark,
        driver
    }) {
        if (!id || !name || !driver) {
            throw new ValidationError(
                "Activity ID, name, and competitive driver are required."
            );
        }

        if (!Object.values(Category).includes(category)) {
            throw new ValidationError("Invalid activity category.");
        }

        for (const [key, value] of Object.entries({
            cost,
            performance,
            strategicImportance
        })) {
            if (!Number.isFinite(value) || value < 0) {
                throw new ValidationError(`${key} must be non-negative.`);
            }
        }

        if (performance > 100 || strategicImportance > 100) {
            throw new ValidationError(
                "Performance and strategic importance cannot exceed 100."
            );
        }

        if (
            benchmark !== null &&
            (!Number.isFinite(benchmark) || benchmark < 0 || benchmark > 100)
        ) {
            throw new ValidationError("Benchmark must be between 0 and 100.");
        }

        this.id = id;
        this.name = name;
        this.category = category;
        this.cost = cost;
        this.performance = performance;
        this.strategicImportance = strategicImportance;
        this.benchmark = benchmark;
        this.driver = driver;
        Object.freeze(this);
    }
}

class StrategicInitiative {
    constructor({
        id,
        activityId,
        description,
        investment,
        annualSavings,
        performanceGain,
        years
    }) {
        if (!id || !activityId || !description) {
            throw new ValidationError("Initiative identification is required.");
        }

        if (
            !Number.isFinite(investment) ||
            !Number.isFinite(annualSavings) ||
            investment < 0 ||
            annualSavings < 0
        ) {
            throw new ValidationError("Invalid financial assumptions.");
        }

        if (
            !Number.isFinite(performanceGain) ||
            performanceGain < 0 ||
            performanceGain > 100
        ) {
            throw new ValidationError("Invalid performance gain.");
        }

        if (!Number.isInteger(years) || years < 1 || years > 50) {
            throw new ValidationError("Years must be between 1 and 50.");
        }

        Object.assign(this, {
            id,
            activityId,
            description,
            investment,
            annualSavings,
            performanceGain,
            years
        });

        Object.freeze(this);
    }
}

class ValueChainModel extends EventEmitter {
    #activities = new Map();
    #initiatives = new Map();
    #revenue;

    constructor(companyName, industry, annualRevenue) {
        super();

        if (!companyName || !industry) {
            throw new ValidationError("Company and industry are required.");
        }

        if (!Number.isFinite(annualRevenue) || annualRevenue <= 0) {
            throw new ValidationError("Revenue must be positive.");
        }

        this.companyName = companyName;
        this.industry = industry;
        this.#revenue = annualRevenue;
    }

    addActivity(activity) {
        if (!(activity instanceof ValueChainActivity)) {
            throw new ValidationError("Expected a ValueChainActivity.");
        }

        if (this.#activities.has(activity.id)) {
            throw new ValidationError("Duplicate activity identifier.");
        }

        this.#activities.set(activity.id, activity);

        this.emit("activity:added", {
            activityId: activity.id,
            category: activity.category
        });
    }

    addInitiative(initiative) {
        if (!(initiative instanceof StrategicInitiative)) {
            throw new ValidationError("Invalid strategic initiative.");
        }

        if (!this.#activities.has(initiative.activityId)) {
            throw new ValidationError("Unknown target activity.");
        }

        if (this.#initiatives.has(initiative.id)) {
            throw new ValidationError("Duplicate initiative.");
        }

        this.#initiatives.set(initiative.id, initiative);

        this.emit("initiative:created", {
            initiativeId: initiative.id,
            activityId: initiative.activityId
        });
    }

    get activities() {
        return Array.from(this.#activities.values());
    }

    get totalCost() {
        return this.activities.reduce((sum, a) => sum + a.cost, 0);
    }

    get operatingSurplus() {
        return this.#revenue - this.totalCost;
    }

    get operatingMargin() {
        return this.operatingSurplus / this.#revenue * 100;
    }

    categoryBreakdown() {
        const result = {
            PRIMARY: 0,
            SUPPORT: 0
        };

        for (const activity of this.activities) {
            result[activity.category] += activity.cost;
        }

        return Object.fromEntries(
            Object.entries(result).map(([key, value]) => [
                key,
                Number(value.toFixed(2))
            ])
        );
    }

    evaluateActivities() {
        return this.activities.map(activity => {
            let status = ActivityStatus.UNBENCHMARKED;
            let gap = null;

            if (activity.benchmark !== null) {
                gap = activity.performance - activity.benchmark;

                if (gap >= 10) {
                    status = ActivityStatus.STRENGTH;
                } else if (gap <= -10) {
                    status = ActivityStatus.WEAKNESS;
                } else {
                    status = ActivityStatus.PARITY;
                }
            }

            const priority =
                activity.strategicImportance *
                (100 - activity.performance) / 100;

            return {
                activityId: activity.id,
                name: activity.name,
                category: activity.category,
                cost: activity.cost,
                costShare: this.totalCost
                    ? Number((activity.cost / this.totalCost * 100).toFixed(2))
                    : 0,
                performance: activity.performance,
                benchmark: activity.benchmark,
                benchmarkGap: gap,
                status,
                improvementPriority: Number(priority.toFixed(2)),
                driver: activity.driver
            };
        }).sort(
            (a, b) => b.improvementPriority - a.improvementPriority
        );
    }

    evaluateInitiatives(discountRate = 0) {
        if (
            !Number.isFinite(discountRate) ||
            discountRate < 0 ||
            discountRate >= 1
        ) {
            throw new ValidationError("Discount rate must be in [0, 1).");
        }

        return Array.from(this.#initiatives.values()).map(item => {
            let presentValue = 0;

            for (let year = 1; year <= item.years; year++) {
                presentValue += item.annualSavings /
                    Math.pow(1 + discountRate, year);
            }

            const npv = presentValue - item.investment;

            return {
                initiative: item.description,
                investment: item.investment,
                annualSavings: item.annualSavings,
                presentValue: Number(presentValue.toFixed(2)),
                netPresentValue: Number(npv.toFixed(2)),
                paybackYears: item.annualSavings > 0
                    ? Number(
                        (item.investment / item.annualSavings).toFixed(2)
                    )
                    : null,
                economicallyViable: npv > 0
            };
        });
    }

    simulateScenario({
        costReductionPercentage,
        revenueGrowthPercentage
    }) {
        if (
            !Number.isFinite(costReductionPercentage) ||
            costReductionPercentage < 0 ||
            costReductionPercentage > 100
        ) {
            throw new ValidationError("Invalid cost reduction.");
        }

        if (
            !Number.isFinite(revenueGrowthPercentage) ||
            revenueGrowthPercentage < -100
        ) {
            throw new ValidationError("Invalid revenue growth.");
        }

        const projectedRevenue =
            this.#revenue * (1 + revenueGrowthPercentage / 100);

        const projectedCost =
            this.totalCost * (1 - costReductionPercentage / 100);

        const surplus = projectedRevenue - projectedCost;

        const result = {
            projectedRevenue,
            projectedCost,
            operatingSurplus: surplus,
            operatingMargin: projectedRevenue
                ? surplus / projectedRevenue * 100
                : null
        };

        this.emit("scenario:evaluated", result);

        return result;
    }

    report() {
        return {
            company: this.companyName,
            industry: this.industry,
            annualRevenue: this.#revenue,
            totalActivityCost: this.totalCost,
            operatingSurplus: this.operatingSurplus,
            operatingMargin: Number(this.operatingMargin.toFixed(2)),
            categoryBreakdown: this.categoryBreakdown(),
            activities: this.evaluateActivities(),
            initiatives: this.evaluateInitiatives()
        };
    }
}

function buildModel() {
    const model = new ValueChainModel(
        "Apex Manufacturing",
        "Industrial Manufacturing",
        10_000_000
    );

    const activityRecords = [
        {
            id: "A01",
            name: "Inbound Logistics",
            category: Category.PRIMARY,
            cost: 700_000,
            performance: 78,
            strategicImportance: 80,
            benchmark: 80,
            driver: "Supplier coordination"
        },
        {
            id: "A02",
            name: "Operations",
            category: Category.PRIMARY,
            cost: 2_400_000,
            performance: 88,
            strategicImportance: 100,
            benchmark: 82,
            driver: "Production efficiency"
        },
        {
            id: "A03",
            name: "Outbound Logistics",
            category: Category.PRIMARY,
            cost: 850_000,
            performance: 82,
            strategicImportance: 75,
            benchmark: 85,
            driver: "Delivery reliability"
        },
        {
            id: "A04",
            name: "Marketing and Sales",
            category: Category.PRIMARY,
            cost: 1_000_000,
            performance: 74,
            strategicImportance: 85,
            benchmark: 78,
            driver: "Brand differentiation"
        },
        {
            id: "A05",
            name: "Service",
            category: Category.PRIMARY,
            cost: 450_000,
            performance: 91,
            strategicImportance: 90,
            benchmark: 80,
            driver: "Customer retention"
        },
        {
            id: "A06",
            name: "Procurement",
            category: Category.SUPPORT,
            cost: 550_000,
            performance: 76,
            strategicImportance: 85,
            benchmark: 80,
            driver: "Strategic sourcing"
        },
        {
            id: "A07",
            name: "Technology Development",
            category: Category.SUPPORT,
            cost: 800_000,
            performance: 86,
            strategicImportance: 95,
            benchmark: 80,
            driver: "Process innovation"
        },
        {
            id: "A08",
            name: "Human Resource Management",
            category: Category.SUPPORT,
            cost: 650_000,
            performance: 79,
            strategicImportance: 70,
            benchmark: 82,
            driver: "Workforce capability"
        },
        {
            id: "A09",
            name: "Firm Infrastructure",
            category: Category.SUPPORT,
            cost: 600_000,
            performance: 83,
            strategicImportance: 80,
            benchmark: 80,
            driver: "Organizational governance"
        }
    ];

    for (const record of activityRecords) {
        model.addActivity(new ValueChainActivity(record));
    }

    model.addInitiative(new StrategicInitiative({
        id: "I01",
        activityId: "A02",
        description: "Production automation",
        investment: 300_000,
        annualSavings: 180_000,
        performanceGain: 8,
        years: 3
    }));

    model.addInitiative(new StrategicInitiative({
        id: "I02",
        activityId: "A01",
        description: "Supplier integration",
        investment: 120_000,
        annualSavings: 75_000,
        performanceGain: 5,
        years: 3
    }));

    return model;
}

async function main() {
    const model = buildModel();

    model.on("activity:added", event => {
        console.log("Activity registered:", event.activityId);
    });

    model.on("initiative:created", event => {
        console.log("Initiative registered:", event.initiativeId);
    });

    model.on("scenario:evaluated", event => {
        console.log(
            "Scenario evaluated. Projected margin:",
            event.operatingMargin.toFixed(2) + "%"
        );
    });

    const report = model.report();

    console.log("\nVALUE CHAIN REPORT");
    console.log(JSON.stringify(report, null, 2));

    console.log("\nSTRATEGIC SCENARIO");
    const scenario = model.simulateScenario({
        costReductionPercentage: 10,
        revenueGrowthPercentage: 5
    });

    console.log(JSON.stringify(scenario, null, 2));

    const initiativeResults = model.evaluateInitiatives(0.08);
    console.log("\nINITIATIVE FINANCIAL EVALUATION");
    console.log(JSON.stringify(initiativeResults, null, 2));

    if (process.argv.includes("--export")) {
        // The report is written only when explicitly requested.
        await fs.writeFile(
            "value_chain_report.json",
            JSON.stringify(report, null, 2),
            { encoding: "utf8", flag: "w", mode: 0o600 }
        );

        console.log("Report exported.");
    }

    // Core integrity checks.
    if (model.totalCost !== 8_000_000) {
        throw new Error("Activity cost reconciliation failed.");
    }

    if (Math.abs(model.operatingMargin - 20) > 0.0001) {
        throw new Error("Operating margin calculation failed.");
    }

    try {
        model.simulateScenario({
            costReductionPercentage: 120,
            revenueGrowthPercentage: 5
        });

        throw new Error("Invalid scenario was accepted.");
    } catch (error) {
        if (!(error instanceof ValidationError)) {
            throw error;
        }

        console.log("Invalid scenario correctly rejected.");
    }
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
