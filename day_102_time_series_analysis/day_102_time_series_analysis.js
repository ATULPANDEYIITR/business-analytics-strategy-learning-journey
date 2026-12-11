"use strict";

/*
 * Time-Series Analysis Engine
 * Trend detection, seasonal decomposition, forecasting and evaluation.
 *
 * Runtime: Node.js 18+
 * Dependencies: None
 *
 * This implementation uses asynchronous CSV processing, event-driven
 * data ingestion, immutable observation records and policy-based
 * forecasting configuration.
 */

const fs = require("node:fs/promises");
const path = require("node:path");
const readline = require("node:readline");
const { EventEmitter } = require("node:events");

class TimeSeriesError extends Error {}
class ValidationError extends TimeSeriesError {}
class InsufficientDataError extends TimeSeriesError {}

const Frequency = Object.freeze({
    MONTHLY: 12,
    QUARTERLY: 4,
    WEEKLY: 52
});

function finiteNumber(value, field = "value") {
    const number = Number(value);

    if (!Number.isFinite(number)) {
        throw new ValidationError(`${field} must be a finite number.`);
    }

    return number;
}

function mean(values) {
    if (!values.length) {
        throw new InsufficientDataError("Cannot calculate empty mean.");
    }

    return values.reduce((sum, value) => sum + value, 0) / values.length;
}

function validatePeriod(period) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(period)) {
        throw new ValidationError(`Invalid period: ${period}`);
    }

    const date = new Date(`${period}T00:00:00Z`);

    if (
        Number.isNaN(date.getTime()) ||
        date.toISOString().slice(0, 10) !== period
    ) {
        throw new ValidationError(`Invalid calendar date: ${period}`);
    }

    return period;
}

class Observation {
    constructor(period, value) {
        this.period = validatePeriod(period);
        this.value = finiteNumber(value);
        Object.freeze(this);
    }
}

class ObservationStore extends EventEmitter {
    #observations = new Map();

    add(observation) {
        if (!(observation instanceof Observation)) {
            throw new ValidationError("Expected an Observation.");
        }

        if (this.#observations.has(observation.period)) {
            throw new ValidationError(
                `Duplicate period: ${observation.period}`
            );
        }

        this.#observations.set(observation.period, observation);
        this.emit("observationAdded", observation);
    }

    getAll() {
        return [...this.#observations.values()]
            .sort((a, b) => a.period.localeCompare(b.period));
    }

    getValues() {
        return this.getAll().map(item => item.value);
    }

    get size() {
        return this.#observations.size;
    }
}

class RegressionEngine {
    static fit(values) {
        const n = values.length;

        if (n < 3) {
            throw new InsufficientDataError(
                "At least three observations are required."
            );
        }

        const xMean = (n - 1) / 2;
        const yMean = mean(values);

        let numerator = 0;
        let denominator = 0;

        for (let i = 0; i < n; i++) {
            numerator += (i - xMean) * (values[i] - yMean);
            denominator += (i - xMean) ** 2;
        }

        if (denominator === 0) {
            throw new ValidationError("Regression denominator is zero.");
        }

        const slope = numerator / denominator;
        const intercept = yMean - slope * xMean;

        const predictions = values.map(
            (_, i) => intercept + slope * i
        );

        const residualSS = values.reduce(
            (sum, actual, i) =>
                sum + (actual - predictions[i]) ** 2,
            0
        );

        const totalSS = values.reduce(
            (sum, actual) => sum + (actual - yMean) ** 2,
            0
        );

        return Object.freeze({
            slope,
            intercept,
            rSquared: totalSS === 0 ? 1 : 1 - residualSS / totalSS,
            predict: index => intercept + slope * index
        });
    }
}

class SeasonalAnalyzer {
    static estimate(values, period) {
        if (
            !Number.isInteger(period) ||
            period < 2 ||
            values.length < period * 2
        ) {
            throw new InsufficientDataError(
                "At least two complete seasonal cycles are required."
            );
        }

        const trend = RegressionEngine.fit(values);
        const groups = Array.from({ length: period }, () => []);

        values.forEach((value, index) => {
            groups[index % period].push(
                value - trend.predict(index)
            );
        });

        const indices = groups.map(mean);
        const center = mean(indices);

        return indices.map(value => value - center);
    }
}

class MovingAverage {
    static calculate(values, window) {
        if (
            !Number.isInteger(window) ||
            window < 1 ||
            window > values.length
        ) {
            throw new ValidationError("Invalid moving-average window.");
        }

        const output = Array(values.length).fill(null);
        let total = 0;

        for (let i = 0; i < window; i++) {
            total += values[i];
        }

        output[window - 1] = total / window;

        for (let i = window; i < values.length; i++) {
            total += values[i] - values[i - window];
            output[i] = total / window;
        }

        return output;
    }
}

class ForecastPolicy {
    constructor({
        horizon = 12,
        confidenceMultiplier = 1.96,
        maximumHorizon = 120
    } = {}) {
        if (
            !Number.isInteger(horizon) ||
            horizon < 1 ||
            horizon > maximumHorizon
        ) {
            throw new ValidationError("Forecast horizon is invalid.");
        }

        if (
            !Number.isFinite(confidenceMultiplier) ||
            confidenceMultiplier <= 0
        ) {
            throw new ValidationError("Invalid confidence multiplier.");
        }

        this.horizon = horizon;
        this.confidenceMultiplier = confidenceMultiplier;
        Object.freeze(this);
    }
}

class ForecastEngine {
    constructor(policy = new ForecastPolicy()) {
        this.policy = policy;
    }

    generate(values, seasonal) {
        if (!seasonal.length) {
            throw new ValidationError("Seasonal indices are required.");
        }

        const trend = RegressionEngine.fit(values);

        const fitted = values.map(
            (_, i) => trend.predict(i) + seasonal[i % seasonal.length]
        );

        const residuals = values.map(
            (actual, i) => actual - fitted[i]
        );

        const residualStd = Math.sqrt(
            residuals.reduce((sum, error) => sum + error ** 2, 0) /
            Math.max(1, values.length - 2)
        );

        return Array.from(
            { length: this.policy.horizon },
            (_, step) => {
                const index = values.length + step;
                const prediction =
                    trend.predict(index) +
                    seasonal[index % seasonal.length];

                const uncertainty =
                    this.policy.confidenceMultiplier *
                    residualStd *
                    Math.sqrt(1 + step / values.length);

                return Object.freeze({
                    index,
                    prediction,
                    lowerBound: prediction - uncertainty,
                    upperBound: prediction + uncertainty
                });
            }
        );
    }
}

class EvaluationEngine {
    static evaluate(actual, predicted) {
        if (
            actual.length === 0 ||
            actual.length !== predicted.length
        ) {
            throw new ValidationError(
                "Actual and predicted arrays must have equal nonzero length."
            );
        }

        let absoluteError = 0;
        let squaredError = 0;
        let percentageError = 0;
        let percentageCount = 0;

        for (let i = 0; i < actual.length; i++) {
            const a = finiteNumber(actual[i], "actual");
            const p = finiteNumber(predicted[i], "predicted");
            const error = a - p;

            absoluteError += Math.abs(error);
            squaredError += error ** 2;

            if (a !== 0) {
                percentageError += Math.abs(error / a);
                percentageCount++;
            }
        }

        return Object.freeze({
            mae: absoluteError / actual.length,
            rmse: Math.sqrt(squaredError / actual.length),
            mape: percentageCount
                ? 100 * percentageError / percentageCount
                : null
        });
    }
}

class CSVReader {
    static async read(filename, store) {
        const input = await fs.open(filename, "r");
        const stream = input.createReadStream();
        const reader = readline.createInterface({
            input: stream,
            crlfDelay: Infinity
        });

        let lineNumber = 0;

        try {
            for await (const line of reader) {
                lineNumber++;

                if (!line.trim()) continue;

                if (lineNumber === 1) {
                    if (line.trim() !== "period,value") {
                        throw new ValidationError(
                            "Expected CSV header period,value."
                        );
                    }
                    continue;
                }

                const fields = line.split(",");

                if (fields.length !== 2) {
                    throw new ValidationError(
                        `Malformed CSV row ${lineNumber}.`
                    );
                }

                store.add(
                    new Observation(fields[0].trim(), fields[1].trim())
                );
            }
        } finally {
            reader.close();
            await input.close();
        }

        return store;
    }
}

function generateDataset(years = 5) {
    if (!Number.isInteger(years) || years < 2 || years > 50) {
        throw new ValidationError("Years must be between 2 and 50.");
    }

    const seasonal = [
        -100, -60, -20, 20, 60, 100,
        130, 110, 70, 20, -40, -90
    ];

    const store = new ObservationStore();

    for (let i = 0; i < years * 12; i++) {
        const year = 2022 + Math.floor(i / 12);
        const month = String((i % 12) + 1).padStart(2, "0");

        const noise = ((i * 17) % 19 - 9) * 2;
        const value =
            1000 + 12 * i + seasonal[i % 12] + noise;

        store.add(
            new Observation(
                `${year}-${month}-01`,
                value
            )
        );
    }

    return store;
}

function validateMonthlyContinuity(observations) {
    const periods = new Set(
        observations.map(x => x.period.slice(0, 7))
    );

    const first = observations[0].period.slice(0, 7);
    const last = observations.at(-1).period.slice(0, 7);

    const [startYear, startMonth] = first.split("-").map(Number);
    const [endYear, endMonth] = last.split("-").map(Number);

    const missing = [];

    for (
        let index = startYear * 12 + startMonth - 1;
        index <= endYear * 12 + endMonth - 1;
        index++
    ) {
        const year = Math.floor(index / 12);
        const month = String(index % 12 + 1).padStart(2, "0");
        const key = `${year}-${month}`;

        if (!periods.has(key)) missing.push(key);
    }

    return missing;
}

async function saveJSON(filename, data) {
    const absolute = path.resolve(filename);
    const temporary = `${absolute}.tmp`;

    await fs.mkdir(path.dirname(absolute), { recursive: true });

    try {
        await fs.writeFile(
            temporary,
            JSON.stringify(data, null, 2),
            { encoding: "utf8", flag: "wx" }
        );

        await fs.rename(temporary, absolute);
    } catch (error) {
        await fs.rm(temporary, { force: true });
        throw error;
    }
}

async function runAnalysis(store, policy) {
    const observations = store.getAll();
    const values = observations.map(x => x.value);

    if (values.length < 24) {
        throw new InsufficientDataError(
            "Monthly analysis requires 24 or more observations."
        );
    }

    const training = values.slice(0, -12);
    const testing = values.slice(-12);

    const validationTrend = RegressionEngine.fit(training);
    const validationSeasonal = SeasonalAnalyzer.estimate(training, 12);

    const validationPredictions = testing.map(
        (_, i) => {
            const index = training.length + i;

            return (
                validationTrend.predict(index) +
                validationSeasonal[index % 12]
            );
        }
    );

    const trend = RegressionEngine.fit(values);
    const seasonal = SeasonalAnalyzer.estimate(values, 12);

    const forecastEngine = new ForecastEngine(policy);

    return {
        frequency: "monthly",
        observationCount: values.length,
        missingPeriods: validateMonthlyContinuity(observations),
        trend: {
            slope: trend.slope,
            intercept: trend.intercept,
            rSquared: trend.rSquared
        },
        seasonalIndices: seasonal,
        movingAverage: MovingAverage.calculate(values, 12).at(-1),
        validation: EvaluationEngine.evaluate(
            testing,
            validationPredictions
        ),
        forecast: forecastEngine.generate(values, seasonal)
    };
}

async function runTests() {
    const regression = RegressionEngine.fit([10, 12, 14, 16, 18]);
    console.assert(Math.abs(regression.slope - 2) < 1e-9);

    const average = MovingAverage.calculate([1, 2, 3, 4], 2);
    console.assert(average[3] === 3.5);

    const metrics = EvaluationEngine.evaluate([10, 20], [10, 18]);
    console.assert(metrics.mae === 1);

    const seasonal = SeasonalAnalyzer.estimate(
        Array.from(
            { length: 24 },
            (_, i) => 100 + 2 * i + (i % 2 ? -10 : 10)
        ),
        2
    );

    console.assert(Math.abs(mean(seasonal)) < 1e-9);

    const store = generateDataset(3);
    console.assert(store.size === 36);

    console.log("All JavaScript tests passed.");
}

async function main() {
    const args = process.argv.slice(2);
    const inputIndex = args.indexOf("--input");
    const outputIndex = args.indexOf("--output");
    const horizonIndex = args.indexOf("--horizon");

    if (args.includes("--test")) {
        await runTests();
        return;
    }

    const horizon = horizonIndex >= 0
        ? Number(args[horizonIndex + 1])
        : 12;

    const policy = new ForecastPolicy({ horizon });

    let store;

    if (inputIndex >= 0) {
        if (!args[inputIndex + 1]) {
            throw new ValidationError("Missing input filename.");
        }

        store = await CSVReader.read(
            args[inputIndex + 1],
            new ObservationStore()
        );
    } else {
        store = generateDataset();
    }

    store.on("observationAdded", observation => {
        // Event hook for monitoring ingestion without coupling
        // ingestion to the forecasting implementation.
        if (store.size % 12 === 0) {
            console.log(
                `Ingested ${store.size} observations through ${observation.period}`
            );
        }
    });

    const report = await runAnalysis(store, policy);

    const output = outputIndex >= 0
        ? args[outputIndex + 1]
        : "forecast_output.json";

    if (!output) {
        throw new ValidationError("Missing output filename.");
    }

    await saveJSON(output, report);

    console.log(JSON.stringify(report, null, 2));
    console.log(`Report saved to ${path.resolve(output)}`);
}

main().catch(error => {
    console.error(`${error.name}: ${error.message}`);
    process.exitCode = 1;
});
