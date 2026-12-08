"use strict";

/*
 * TAM, SAM & SOM: Market Sizing and Opportunity Estimation
 *
 * Node.js 18+
 *
 * Features:
 * - Customer and market segmentation
 * - Top-down and bottom-up calculations
 * - Market qualification
 * - Revenue opportunity estimation
 * - Scenario evaluation
 * - Event-driven assumption updates
 * - Asynchronous market data acquisition
 * - Competitive capture analysis
 * - Growth projections
 * - Sensitivity analysis
 * - Market validation
 * - JSON reporting
 */

const fs = require("node:fs/promises");
const { EventEmitter } = require("node:events");
const crypto = require("node:crypto");

class MarketError extends Error {
    constructor(message, code = "MARKET_ERROR") {
        super(message);
        this.name = "MarketError";
        this.code = code;
    }
}

const SegmentType = Object.freeze({
    ENTERPRISE: "ENTERPRISE",
    MID_MARKET: "MID_MARKET",
    SMB: "SMB",
    CONSUMER: "CONSUMER"
});

const ScenarioType = Object.freeze({
    CONSERVATIVE: "CONSERVATIVE",
    BASE: "BASE",
    OPTIMISTIC: "OPTIMISTIC"
});

function validateNumber(value, name, min = 0, max = Infinity) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < min ||
        value > max
    ) {
        throw new MarketError(
            `${name} must be a finite number between ${min} and ${max}`,
            "INVALID_INPUT"
        );
    }
}

function validateRate(value, name) {
    validateNumber(value, name, 0, 1);
}

class MarketSegment {
    constructor({
        name,
        type,
        geography,
        customerCount,
        annualRevenue,
        productEligible = true,
        adoptionRate = 1,
        competitiveCapture = 1
    }) {
        if (!Object.values(SegmentType).includes(type)) {
            throw new MarketError("Unknown customer segment type");
        }

        if (!name || !geography) {
            throw new MarketError("Segment name and geography are required");
        }

        if (!Number.isSafeInteger(customerCount) || customerCount < 0) {
            throw new MarketError("Customer count must be a nonnegative safe integer");
        }

        validateNumber(annualRevenue, "Annual revenue");
        validateRate(adoptionRate, "Adoption rate");
        validateRate(competitiveCapture, "Competitive capture");

        this.id = crypto.randomUUID();
        this.name = name;
        this.type = type;
        this.geography = geography;
        this.customerCount = customerCount;
        this.annualRevenue = annualRevenue;
        this.productEligible = Boolean(productEligible);
        this.adoptionRate = adoptionRate;
        this.competitiveCapture = competitiveCapture;

        Object.freeze(this);
    }

    get tam() {
        return this.customerCount * this.annualRevenue;
    }
}

class MarketAssumptions {
    constructor({
        geographicShare,
        eligibilityShare,
        penetrationRate,
        competitiveCapture,
        growthRate
    }) {
        validateRate(geographicShare, "Geographic share");
        validateRate(eligibilityShare, "Eligibility share");
        validateRate(penetrationRate, "Penetration rate");
        validateRate(competitiveCapture, "Competitive capture");

        validateNumber(growthRate, "Growth rate", -1, 10);

        this.geographicShare = geographicShare;
        this.eligibilityShare = eligibilityShare;
        this.penetrationRate = penetrationRate;
        this.competitiveCapture = competitiveCapture;
        this.growthRate = growthRate;

        Object.freeze(this);
    }
}

class MarketRepository extends EventEmitter {
    #segments = new Map();
    #assumptions;
    #version = 0;

    constructor(name, currency, assumptions) {
        super();

        if (!name || !currency) {
            throw new MarketError("Market name and currency are required");
        }

        this.name = name;
        this.currency = currency;
        this.#assumptions = assumptions;
    }

    addSegment(segment) {
        if (!(segment instanceof MarketSegment)) {
            throw new MarketError("Invalid segment object");
        }

        if (this.#segments.has(segment.id)) {
            throw new MarketError("Duplicate segment");
        }

        this.#segments.set(segment.id, segment);
        this.#version++;

        this.emit("segmentAdded", {
            segmentId: segment.id,
            version: this.#version
        });

        return segment.id;
    }

    get segments() {
        return [...this.#segments.values()];
    }

    get assumptions() {
        return this.#assumptions;
    }

    get version() {
        return this.#version;
    }

    updateAssumptions(nextAssumptions, expectedVersion = this.#version) {
        if (!(nextAssumptions instanceof MarketAssumptions)) {
            throw new MarketError("Invalid assumptions");
        }

        // Optimistic concurrency prevents stale updates.
        if (expectedVersion !== this.#version) {
            throw new MarketError(
                "Market model changed; reload before updating",
                "VERSION_CONFLICT"
            );
        }

        const previous = this.#assumptions;
        this.#assumptions = nextAssumptions;
        this.#version++;

        this.emit("assumptionsChanged", {
            previous,
            current: nextAssumptions,
            version: this.#version
        });
    }

    snapshot() {
        return Object.freeze({
            name: this.name,
            currency: this.currency,
            version: this.#version,
            assumptions: this.#assumptions,
            segments: Object.freeze(this.segments)
        });
    }
}

class MarketCalculator {
    constructor(repository) {
        this.repository = repository;
    }

    calculateBottomUp() {
        const { segments, assumptions } = this.repository.snapshot();

        let tam = 0;
        let sam = 0;
        let som = 0;
        let eligibleCustomers = 0;

        for (const segment of segments) {
            tam += segment.tam;

            if (!segment.productEligible) {
                continue;
            }

            eligibleCustomers += segment.customerCount;

            const serviceableRevenue =
                segment.tam *
                assumptions.geographicShare *
                assumptions.eligibilityShare;

            sam += serviceableRevenue;

            som +=
                serviceableRevenue *
                segment.adoptionRate *
                segment.competitiveCapture *
                assumptions.penetrationRate *
                assumptions.competitiveCapture;
        }

        return this.#result({
            tam,
            sam,
            som,
            eligibleCustomers,
            method: "BOTTOM_UP"
        });
    }

    calculateTopDown(externalTam) {
        validateNumber(externalTam, "External TAM");

        const { assumptions, segments } = this.repository.snapshot();

        const sam =
            externalTam *
            assumptions.geographicShare *
            assumptions.eligibilityShare;

        const som =
            sam *
            assumptions.penetrationRate *
            assumptions.competitiveCapture;

        const eligibleCustomers = segments
            .filter(segment => segment.productEligible)
            .reduce((total, segment) => total + segment.customerCount, 0);

        return this.#result({
            tam: externalTam,
            sam,
            som,
            eligibleCustomers,
            method: "TOP_DOWN"
        });
    }

    calculateHybrid(externalTam, externalWeight = 0.5) {
        validateRate(externalWeight, "External weight");

        const top = this.calculateTopDown(externalTam);
        const bottom = this.calculateBottomUp();

        const blend = (a, b) =>
            a * externalWeight + b * (1 - externalWeight);

        return this.#result({
            tam: blend(top.tam, bottom.tam),
            sam: blend(top.sam, bottom.sam),
            som: blend(top.som, bottom.som),
            eligibleCustomers: bottom.eligibleCustomers,
            method: "HYBRID"
        });
    }

    #result(values) {
        if (!(values.tam >= values.sam && values.sam >= values.som)) {
            throw new MarketError("Market hierarchy validation failed");
        }

        return Object.freeze({
            ...values,
            currency: this.repository.currency,
            calculatedAt: new Date().toISOString(),
            modelVersion: this.repository.version
        });
    }

    segmentBreakdown() {
        const snapshot = this.repository.snapshot();
        const a = snapshot.assumptions;

        return snapshot.segments.map(segment => {
            const tam = segment.tam;

            const sam = segment.productEligible
                ? tam * a.geographicShare * a.eligibilityShare
                : 0;

            const som = sam *
                segment.adoptionRate *
                segment.competitiveCapture *
                a.penetrationRate *
                a.competitiveCapture;

            return Object.freeze({
                segment: segment.name,
                type: segment.type,
                geography: segment.geography,
                customers: segment.customerCount,
                tam,
                sam,
                som
            });
        });
    }

    forecast(initialTam, years) {
        validateNumber(initialTam, "Initial TAM");

        if (!Number.isInteger(years) || years < 0 || years > 50) {
            throw new MarketError("Forecast period must be 0-50 years");
        }

        const growth = this.repository.assumptions.growthRate;
        const currentYear = new Date().getFullYear();

        return Array.from({ length: years + 1 }, (_, year) => ({
            year: currentYear + year,
            marketSize: initialTam * Math.pow(1 + growth, year)
        }));
    }

    sensitivity(externalTam, parameter, values) {
        const allowed = new Set([
            "geographicShare",
            "eligibilityShare",
            "penetrationRate",
            "competitiveCapture"
        ]);

        if (!allowed.has(parameter)) {
            throw new MarketError("Unsupported sensitivity parameter");
        }

        if (!Array.isArray(values) || values.length === 0) {
            throw new MarketError("Sensitivity values are required");
        }

        const original = this.repository.assumptions;
        const results = [];

        for (const value of values) {
            validateRate(value, parameter);

            const updated = new MarketAssumptions({
                ...original,
                [parameter]: value
            });

            const temporary = new MarketRepository(
                this.repository.name,
                this.repository.currency,
                updated
            );

            for (const segment of this.repository.segments) {
                temporary.addSegment(segment);
            }

            const estimate = new MarketCalculator(
                temporary
            ).calculateTopDown(externalTam);

            results.push({
                parameter,
                value,
                tam: estimate.tam,
                sam: estimate.sam,
                som: estimate.som
            });
        }

        return results;
    }
}

class MarketDataProvider {
    constructor(fetchFunction) {
        if (typeof fetchFunction !== "function") {
            throw new MarketError("A data provider function is required");
        }

        this.fetchFunction = fetchFunction;
    }

    async retrieve() {
        try {
            const result = await this.fetchFunction();

            if (
                !result ||
                typeof result !== "object" ||
                !Number.isFinite(result.totalMarketRevenue) ||
                result.totalMarketRevenue < 0
            ) {
                throw new MarketError("Invalid external market data");
            }

            return Object.freeze({
                totalMarketRevenue: result.totalMarketRevenue,
                currency: result.currency,
                source: result.source,
                retrievedAt: new Date().toISOString()
            });
        } catch (error) {
            throw new MarketError(
                `Market data retrieval failed: ${error.message}`,
                "DATA_PROVIDER_FAILURE"
            );
        }
    }
}

class MarketReport {
    static async export(calculator, estimate, filename) {
        if (
            typeof filename !== "string" ||
            !/^[a-zA-Z0-9_-]+\.json$/.test(filename)
        ) {
            throw new MarketError("Unsafe report filename");
        }

        const report = {
            market: calculator.repository.name,
            currency: calculator.repository.currency,
            estimate,
            segments: calculator.segmentBreakdown(),
            assumptions: calculator.repository.assumptions,
            forecast: calculator.forecast(estimate.tam, 5)
        };

        const output = JSON.stringify(report, null, 2);

        // Exclusive creation prevents accidental overwriting.
        await fs.writeFile(filename, output, {
            encoding: "utf8",
            flag: "wx",
            mode: 0o600
        });

        return filename;
    }
}

function buildMarket() {
    const assumptions = new MarketAssumptions({
        geographicShare: 0.60,
        eligibilityShare: 0.75,
        penetrationRate: 0.08,
        competitiveCapture: 0.25,
        growthRate: 0.12
    });

    const repository = new MarketRepository(
        "Enterprise Cybersecurity Software",
        "USD",
        assumptions
    );

    repository.addSegment(new MarketSegment({
        name: "Large Enterprises",
        type: SegmentType.ENTERPRISE,
        geography: "India",
        customerCount: 5000,
        annualRevenue: 24000,
        adoptionRate: 0.75,
        competitiveCapture: 0.30
    }));

    repository.addSegment(new MarketSegment({
        name: "Mid-Market Organizations",
        type: SegmentType.MID_MARKET,
        geography: "India",
        customerCount: 25000,
        annualRevenue: 6000,
        adoptionRate: 0.55,
        competitiveCapture: 0.25
    }));

    repository.addSegment(new MarketSegment({
        name: "Small Businesses",
        type: SegmentType.SMB,
        geography: "India",
        customerCount: 80000,
        annualRevenue: 1200,
        adoptionRate: 0.35,
        competitiveCapture: 0.20
    }));

    repository.addSegment(new MarketSegment({
        name: "Individual Consumers",
        type: SegmentType.CONSUMER,
        geography: "India",
        customerCount: 500000,
        annualRevenue: 60,
        productEligible: false
    }));

    return repository;
}

async function main() {
    const repository = buildMarket();
    const calculator = new MarketCalculator(repository);

    repository.on("segmentAdded", event => {
        console.log(
            `Segment registered. Model version: ${event.version}`
        );
    });

    repository.on("assumptionsChanged", event => {
        console.log(
            `Assumptions updated at version ${event.version}`
        );
    });

    console.log("\nTAM, SAM AND SOM");
    console.log("==============================");

    const bottomUp = calculator.calculateBottomUp();
    const topDown = calculator.calculateTopDown(2_000_000_000);
    const hybrid = calculator.calculateHybrid(2_000_000_000);

    console.table([bottomUp, topDown, hybrid]);

    console.log("\nCUSTOMER SEGMENTS");
    console.table(calculator.segmentBreakdown());

    console.log("\nSCENARIO ANALYSIS");

    for (const [scenario, multiplier] of [
        [ScenarioType.CONSERVATIVE, 0.7],
        [ScenarioType.BASE, 1],
        [ScenarioType.OPTIMISTIC, 1.15]
    ]) {
        console.log(scenario, {
            adjustedTam: topDown.tam * multiplier,
            adjustedSam: topDown.sam * multiplier,
            adjustedSom: topDown.som * multiplier
        });
    }

    console.log("\nSENSITIVITY ANALYSIS");

    console.table(
        calculator.sensitivity(
            2_000_000_000,
            "penetrationRate",
            [0.04, 0.06, 0.08, 0.10, 0.12]
        )
    );

    console.log("\nFIVE-YEAR FORECAST");
    console.table(calculator.forecast(bottomUp.tam, 5));

    console.log("\nEXTERNAL MARKET DATA");

    const provider = new MarketDataProvider(async () => ({
        totalMarketRevenue: 2_000_000_000,
        currency: "USD",
        source: "Illustrative industry research dataset"
    }));

    const externalData = await provider.retrieve();
    console.log(externalData);

    console.log("\nREPORT GENERATION");

    try {
        const filename = await MarketReport.export(
            calculator,
            hybrid,
            "market_sizing_report.json"
        );

        console.log(`Report saved: ${filename}`);
    } catch (error) {
        if (error.code === "EEXIST") {
            console.error("Report already exists; refusing to overwrite.");
        } else {
            throw error;
        }
    }

    console.log("\nVALIDATION TESTS");

    try {
        new MarketAssumptions({
            geographicShare: 1.5,
            eligibilityShare: 0.75,
            penetrationRate: 0.08,
            competitiveCapture: 0.25,
            growthRate: 0.12
        });
    } catch (error) {
        console.log(`Expected validation error: ${error.message}`);
    }

    console.log("\nExecution completed.");
}

main().catch(error => {
    console.error("Market sizing failed:", error.message);
    process.exitCode = 1;
});
