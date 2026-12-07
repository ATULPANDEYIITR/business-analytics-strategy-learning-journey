"use strict";

/*
 * Market Analysis Engine
 *
 * Event-driven market intelligence and evaluation system.
 *
 * Capabilities:
 * - TAM/SAM/SOM calculations
 * - Market growth and CAGR
 * - Segmentation and competitive analysis
 * - Market attractiveness policy evaluation
 * - Trend detection
 * - Scenario forecasting
 * - Asynchronous report generation
 * - Event-based audit logging
 * - JSON and CSV export
 *
 * All demonstration figures are synthetic.
 */

const fs = require("node:fs/promises");
const path = require("node:path");
const EventEmitter = require("node:events");
const crypto = require("node:crypto");

class MarketError extends Error {
    constructor(message) {
        super(message);
        this.name = "MarketError";
    }
}

class ValidationError extends MarketError {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

function assertFinite(value, field, minimum = 0) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < minimum
    ) {
        throw new ValidationError(
            `${field} must be a finite number >= ${minimum}.`
        );
    }
}

function validatePercentage(value, field) {
    assertFinite(value, field, 0);

    if (value > 1) {
        throw new ValidationError(`${field} must not exceed 1.`);
    }
}

class MarketSegment {
    constructor({
        name,
        customerCount,
        annualSpend,
        addressableRate,
        serviceableRate,
        obtainableRate,
        growthRate,
        competitionIntensity
    }) {
        if (typeof name !== "string" || !name.trim()) {
            throw new ValidationError("Segment name is required.");
        }

        assertFinite(customerCount, "Customer count");
        assertFinite(annualSpend, "Annual spend");
        assertFinite(growthRate, "Growth rate", -0.999999);

        validatePercentage(addressableRate, "Addressable rate");
        validatePercentage(serviceableRate, "Serviceable rate");
        validatePercentage(obtainableRate, "Obtainable rate");
        validatePercentage(competitionIntensity, "Competition intensity");

        this.name = name;
        this.customerCount = customerCount;
        this.annualSpend = annualSpend;
        this.addressableRate = addressableRate;
        this.serviceableRate = serviceableRate;
        this.obtainableRate = obtainableRate;
        this.growthRate = growthRate;
        this.competitionIntensity = competitionIntensity;
        Object.freeze(this);
    }

    get tam() {
        return this.customerCount * this.annualSpend;
    }

    get sam() {
        return this.tam * this.addressableRate;
    }

    get serviceableMarket() {
        return this.sam * this.serviceableRate;
    }

    get som() {
        return this.serviceableMarket * this.obtainableRate;
    }
}

class MarketDataset {
    constructor(observations) {
        if (!Array.isArray(observations) || observations.length < 2) {
            throw new ValidationError(
                "At least two market observations are required."
            );
        }

        const sorted = observations
            .map(item => {
                if (
                    !Number.isInteger(item.year) ||
                    item.year < 1900 ||
                    item.year > 2200
                ) {
                    throw new ValidationError("Invalid observation year.");
                }

                assertFinite(item.revenue, "Revenue");

                return Object.freeze({
                    year: item.year,
                    revenue: item.revenue
                });
            })
            .sort((a, b) => a.year - b.year);

        for (let index = 1; index < sorted.length; index++) {
            if (
                sorted[index].year === sorted[index - 1].year
            ) {
                throw new ValidationError("Duplicate observation year.");
            }
        }

        this.observations = Object.freeze(sorted);
    }

    calculateCAGR() {
        const first = this.observations[0];
        const last = this.observations.at(-1);

        if (first.revenue === 0) {
            throw new ValidationError(
                "CAGR is undefined when initial revenue is zero."
            );
        }

        if (last.revenue === 0) {
            return -1;
        }

        return (
            Math.pow(
                last.revenue / first.revenue,
                1 / (last.year - first.year)
            ) - 1
        );
    }
}

class MarketEventBus extends EventEmitter {
    constructor() {
        super();
        this.setMaxListeners(50);
    }

    publish(event, payload) {
        this.emit(event, Object.freeze({
            eventId: crypto.randomUUID(),
            event,
            timestamp: new Date().toISOString(),
            ...payload
        }));
    }
}

class MarketPolicy {
    constructor() {
        this.weights = new Map([
            ["growth", 0.25],
            ["size", 0.20],
            ["access", 0.20],
            ["competition", 0.20],
            ["obtainability", 0.15]
        ]);

        const totalWeight = [...this.weights.values()]
            .reduce((sum, value) => sum + value, 0);

        if (Math.abs(totalWeight - 1) > 1e-9) {
            throw new MarketError("Policy weights must total 1.");
        }
    }

    evaluate(metrics) {
        const components = new Map([
            ["growth", Math.min(100, Math.max(0, metrics.growth * 1000))],
            [
                "size",
                metrics.sam > 0
                    ? Math.min(100, Math.log10(1 + metrics.sam) * 10)
                    : 0
            ],
            ["access", metrics.access],
            ["competition", 100 - metrics.competition],
            ["obtainability", metrics.obtainability]
        ]);

        let score = 0;

        for (const [key, weight] of this.weights) {
            score += components.get(key) * weight;
        }

        let rating;

        if (score >= 75) {
            rating = "Highly attractive";
        } else if (score >= 60) {
            rating = "Attractive";
        } else if (score >= 40) {
            rating = "Moderately attractive";
        } else {
            rating = "Low attractiveness";
        }

        return Object.freeze({
            score: Number(score.toFixed(2)),
            rating,
            components: Object.fromEntries(components)
        });
    }
}

class MarketAnalyzer {
    constructor(segments, dataset, forecastYears = 5, eventBus) {
        if (!Array.isArray(segments) || segments.length === 0) {
            throw new ValidationError("Market segments are required.");
        }

        if (
            new Set(segments.map(segment => segment.name)).size !==
            segments.length
        ) {
            throw new ValidationError("Segment names must be unique.");
        }

        if (!Number.isInteger(forecastYears) ||
            forecastYears < 1 || forecastYears > 50) {
            throw new ValidationError("Invalid forecast horizon.");
        }

        this.segments = Object.freeze([...segments]);
        this.dataset = dataset;
        this.forecastYears = forecastYears;
        this.events = eventBus;
        this.policy = new MarketPolicy();
    }

    calculateSize() {
        return Object.freeze({
            tam: this.segments.reduce((sum, item) => sum + item.tam, 0),
            sam: this.segments.reduce((sum, item) => sum + item.sam, 0),
            som: this.segments.reduce((sum, item) => sum + item.som, 0)
        });
    }

    calculateGrowth() {
        const totalMarket = this.segments.reduce(
            (sum, segment) => sum + segment.tam,
            0
        );

        if (totalMarket === 0) {
            return 0;
        }

        return this.segments.reduce(
            (sum, segment) =>
                sum + segment.growthRate * segment.tam,
            0
        ) / totalMarket;
    }

    forecast() {
        const current = this.dataset.observations.at(-1);
        const growth = this.calculateGrowth();

        return Array.from(
            { length: this.forecastYears },
            (_, index) => {
                const year = index + 1;

                return Object.freeze({
                    year: current.year + year,
                    revenue: current.revenue *
                        Math.pow(1 + growth, year)
                });
            }
        );
    }

    segmentReport() {
        return this.segments
            .map(segment => ({
                name: segment.name,
                tam: segment.tam,
                sam: segment.sam,
                som: segment.som,
                growth: segment.growthRate,
                competition: segment.competitionIntensity
            }))
            .sort((a, b) => b.sam - a.sam);
    }

    attractiveness() {
        const sizes = this.calculateSize();

        const average = selector =>
            this.segments.reduce(
                (sum, segment) => sum + selector(segment),
                0
            ) / this.segments.length;

        return this.policy.evaluate({
            growth: this.calculateGrowth(),
            sam: sizes.sam,
            access: average(
                segment =>
                    segment.addressableRate *
                    segment.serviceableRate * 100
            ),
            competition: average(
                segment => segment.competitionIntensity * 100
            ),
            obtainability: average(
                segment => segment.obtainableRate * 100
            )
        });
    }

    identifyTrends() {
        const historical = this.dataset.calculateCAGR();
        const projected = this.calculateGrowth();
        const trends = [];

        trends.push({
            name: projected > historical
                ? "Growth acceleration"
                : projected < historical
                    ? "Growth deceleration"
                    : "Stable growth",
            historicalCAGR: historical,
            forecastGrowth: projected
        });

        for (const segment of this.segments) {
            if (segment.growthRate >= 0.20) {
                trends.push({
                    name: `High growth: ${segment.name}`,
                    growth: segment.growthRate
                });
            }

            if (segment.competitionIntensity >= 0.80) {
                trends.push({
                    name: `High competitive pressure: ${segment.name}`,
                    intensity: segment.competitionIntensity
                });
            }
        }

        return trends;
    }

    scenarioAnalysis() {
        const current = this.dataset.observations.at(-1).revenue;
        const growth = this.calculateGrowth();

        return Object.freeze({
            pessimistic: current *
                Math.pow(1 + growth - 0.05, this.forecastYears),
            base: current *
                Math.pow(1 + growth, this.forecastYears),
            optimistic: current *
                Math.pow(1 + growth + 0.05, this.forecastYears)
        });
    }

    generateReport() {
        const report = {
            generatedAt: new Date().toISOString(),
            classification: "Synthetic demonstration data",
            marketSize: this.calculateSize(),
            historicalCAGR: this.dataset.calculateCAGR(),
            forecastGrowth: this.calculateGrowth(),
            forecast: this.forecast(),
            segments: this.segmentReport(),
            attractiveness: this.attractiveness(),
            trends: this.identifyTrends(),
            scenarios: this.scenarioAnalysis()
        };

        this.events.publish("market.report.generated", {
            segmentCount: this.segments.length,
            forecastYears: this.forecastYears
        });

        return Object.freeze(report);
    }
}

class MarketReportService {
    constructor(outputDirectory) {
        this.outputDirectory = outputDirectory;
    }

    async save(report) {
        await fs.mkdir(this.outputDirectory, { recursive: true });

        const file = path.join(
            this.outputDirectory,
            "market_report.json"
        );

        const temporary = `${file}.${crypto.randomUUID()}.tmp`;

        try {
            await fs.writeFile(
                temporary,
                JSON.stringify(report, null, 2),
                {
                    encoding: "utf8",
                    flag: "wx",
                    mode: 0o600
                }
            );

            await fs.rename(temporary, file);
            return file;
        } catch (error) {
            await fs.rm(temporary, { force: true }).catch(() => {});
            throw new MarketError(
                `Report export failed: ${error.message}`
            );
        }
    }
}

function createSampleData() {
    const segments = [
        new MarketSegment({
            name: "Enterprise",
            customerCount: 10000,
            annualSpend: 50000,
            addressableRate: 0.75,
            serviceableRate: 0.60,
            obtainableRate: 0.10,
            growthRate: 0.16,
            competitionIntensity: 0.70
        }),
        new MarketSegment({
            name: "Mid-market",
            customerCount: 40000,
            annualSpend: 12000,
            addressableRate: 0.80,
            serviceableRate: 0.65,
            obtainableRate: 0.08,
            growthRate: 0.21,
            competitionIntensity: 0.55
        }),
        new MarketSegment({
            name: "Small business",
            customerCount: 150000,
            annualSpend: 2500,
            addressableRate: 0.55,
            serviceableRate: 0.50,
            obtainableRate: 0.04,
            growthRate: 0.12,
            competitionIntensity: 0.85
        })
    ];

    const dataset = new MarketDataset([
        { year: 2021, revenue: 250000000 },
        { year: 2022, revenue: 280000000 },
        { year: 2023, revenue: 320000000 },
        { year: 2024, revenue: 360000000 },
        { year: 2025, revenue: 410000000 }
    ]);

    return { segments, dataset };
}

async function runTests(analyzer) {
    const size = analyzer.calculateSize();

    if (!(size.tam >= size.sam && size.sam >= size.som)) {
        throw new MarketError("Market size hierarchy failed.");
    }

    if (analyzer.forecast().length !== 5) {
        throw new MarketError("Forecast length validation failed.");
    }

    if (analyzer.attractiveness().score < 0) {
        throw new MarketError("Attractiveness score is invalid.");
    }

    let rejected = false;

    try {
        new MarketSegment({
            name: "Invalid",
            customerCount: 100,
            annualSpend: 1000,
            addressableRate: 2,
            serviceableRate: 0.5,
            obtainableRate: 0.1,
            growthRate: 0.1,
            competitionIntensity: 0.5
        });
    } catch (error) {
        rejected = error instanceof ValidationError;
    }

    if (!rejected) {
        throw new MarketError("Invalid market input was accepted.");
    }

    console.log("All validation tests passed.");
}

async function main() {
    const eventBus = new MarketEventBus();

    eventBus.on("market.report.generated", event => {
        console.log(
            `Event ${event.eventId}: report generated for ` +
            `${event.segmentCount} segments.`
        );
    });

    const { segments, dataset } = createSampleData();

    const analyzer = new MarketAnalyzer(
        segments,
        dataset,
        5,
        eventBus
    );

    await runTests(analyzer);

    const report = analyzer.generateReport();

    console.log("\nMARKET ANALYSIS");
    console.log("==============================");
    console.log(JSON.stringify(report, null, 2));

    const service = new MarketReportService(
        path.resolve("market_analysis_output")
    );

    const savedPath = await service.save(report);

    console.log(`\nReport saved: ${savedPath}`);
}

main().catch(error => {
    console.error("Market analysis failed:", error.message);
    process.exitCode = 1;
});
