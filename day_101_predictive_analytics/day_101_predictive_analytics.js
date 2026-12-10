'use strict';

/**
 * Predictive Analytics
 * Event-driven forecasting and model monitoring.
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 */

const fs = require('node:fs/promises');
const { EventEmitter } = require('node:events');

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = 'ValidationError';
    }
}

class ModelError extends Error {
    constructor(message) {
        super(message);
        this.name = 'ModelError';
    }
}

const ModelState = Object.freeze({
    CREATED: 'CREATED',
    TRAINED: 'TRAINED',
    EVALUATED: 'EVALUATED',
    DEPLOYABLE: 'DEPLOYABLE',
    REJECTED: 'REJECTED'
});

class Dataset {
    #observations;

    constructor(observations) {
        this.#observations = Object.freeze(
            observations.map(item => Object.freeze({
                period: item.period,
                actual: item.actual
            }))
        );

        this.validate();
    }

    validate() {
        if (this.#observations.length < 6) {
            throw new ValidationError(
                'At least six observations are required.'
            );
        }

        const seen = new Set();
        let previous = -1;

        for (const item of this.#observations) {
            if (!Number.isSafeInteger(item.period) || item.period < 0) {
                throw new ValidationError('Invalid observation period.');
            }

            if (!Number.isFinite(item.actual) || item.actual < 0) {
                throw new ValidationError('Invalid actual value.');
            }

            if (seen.has(item.period)) {
                throw new ValidationError('Duplicate period detected.');
            }

            if (item.period <= previous) {
                throw new ValidationError(
                    'Periods must be strictly increasing.'
                );
            }

            seen.add(item.period);
            previous = item.period;
        }
    }

    get observations() {
        return this.#observations;
    }

    split(testSize) {
        if (
            !Number.isInteger(testSize) ||
            testSize <= 0 ||
            testSize >= this.#observations.length
        ) {
            throw new ValidationError('Invalid chronological test size.');
        }

        return {
            training: this.#observations.slice(0, -testSize),
            testing: this.#observations.slice(-testSize)
        };
    }
}

class LinearRegression {
    constructor() {
        this.intercept = null;
        this.slope = null;
        this.residualVariance = null;
        this.trainingSize = 0;
    }

    train(observations) {
        if (!Array.isArray(observations) || observations.length < 3) {
            throw new ModelError('Insufficient training data.');
        }

        const n = observations.length;

        const meanX = observations.reduce(
            (sum, item) => sum + item.period, 0
        ) / n;

        const meanY = observations.reduce(
            (sum, item) => sum + item.actual, 0
        ) / n;

        let covariance = 0;
        let variance = 0;

        for (const item of observations) {
            covariance +=
                (item.period - meanX) * (item.actual - meanY);

            variance += (item.period - meanX) ** 2;
        }

        if (variance === 0) {
            throw new ModelError('Independent variable has zero variance.');
        }

        this.slope = covariance / variance;
        this.intercept = meanY - this.slope * meanX;

        let squaredError = 0;

        for (const item of observations) {
            const residual = item.actual - this.rawPredict(item.period);
            squaredError += residual ** 2;
        }

        this.residualVariance = squaredError / Math.max(1, n - 2);
        this.trainingSize = n;

        return this;
    }

    rawPredict(period) {
        return this.intercept + this.slope * period;
    }

    predict(period) {
        if (this.slope === null) {
            throw new ModelError('Model has not been trained.');
        }

        if (!Number.isSafeInteger(period) || period < 0) {
            throw new ValidationError('Invalid prediction period.');
        }

        return Math.max(0, this.rawPredict(period));
    }

    predictionInterval(period) {
        const predicted = this.predict(period);
        const margin = 1.96 * Math.sqrt(this.residualVariance);

        return Object.freeze({
            period,
            predicted,
            lower: Math.max(0, predicted - margin),
            upper: predicted + margin
        });
    }
}

class ModelEvaluator {
    static evaluate(actual, predicted) {
        if (
            actual.length === 0 ||
            actual.length !== predicted.length
        ) {
            throw new ValidationError('Evaluation arrays must have equal nonzero lengths.');
        }

        let absoluteError = 0;
        let squaredError = 0;
        let percentageError = 0;
        let percentageCount = 0;

        for (let index = 0; index < actual.length; index++) {
            const a = actual[index];
            const p = predicted[index];

            if (!Number.isFinite(a) || !Number.isFinite(p)) {
                throw new ValidationError('Non-finite evaluation value.');
            }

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
                : null,
            count: actual.length
        });
    }
}

class ForecastEngine extends EventEmitter {
    constructor({ maximumMAPE = 15 } = {}) {
        super();

        if (!Number.isFinite(maximumMAPE) || maximumMAPE < 0) {
            throw new ValidationError('Invalid deployment threshold.');
        }

        this.maximumMAPE = maximumMAPE;
        this.model = new LinearRegression();
        this.state = ModelState.CREATED;
    }

    async train(dataset, testSize) {
        if (!(dataset instanceof Dataset)) {
            throw new ValidationError('A validated Dataset is required.');
        }

        this.emit('trainingStarted');

        try {
            const { training, testing } = dataset.split(testSize);

            this.model.train(training);
            this.state = ModelState.TRAINED;

            const predictions = testing.map(
                item => this.model.predict(item.period)
            );

            const metrics = ModelEvaluator.evaluate(
                testing.map(item => item.actual),
                predictions
            );

            this.state = ModelState.EVALUATED;

            const deployable =
                metrics.mape !== null &&
                metrics.mape <= this.maximumMAPE;

            this.state = deployable
                ? ModelState.DEPLOYABLE
                : ModelState.REJECTED;

            const result = Object.freeze({
                state: this.state,
                metrics,
                coefficients: Object.freeze({
                    intercept: this.model.intercept,
                    slope: this.model.slope
                })
            });

            this.emit('trainingCompleted', result);

            return result;
        } catch (error) {
            this.state = ModelState.REJECTED;
            this.emit('trainingFailed', error);
            throw error;
        }
    }

    forecast(periods) {
        if (this.state !== ModelState.DEPLOYABLE) {
            throw new ModelError(
                'Forecasting requires a deployable model.'
            );
        }

        if (!Array.isArray(periods) || periods.length === 0) {
            throw new ValidationError('Forecast periods are required.');
        }

        const results = periods.map(
            period => this.model.predictionInterval(period)
        );

        this.emit('forecastGenerated', results);

        return results;
    }
}

async function saveForecasts(filename, forecasts) {
    if (!Array.isArray(forecasts)) {
        throw new ValidationError('Invalid forecast output.');
    }

    const header = 'period,predicted,lower,upper';

    const rows = forecasts.map(item =>
        [
            item.period,
            item.predicted.toFixed(4),
            item.lower.toFixed(4),
            item.upper.toFixed(4)
        ].join(',')
    );

    await fs.writeFile(
        filename,
        [header, ...rows].join('\n') + '\n',
        { encoding: 'utf8', mode: 0o600 }
    );
}

function createHistoricalDataset() {
    const values = [
        120, 126, 131, 135, 143, 148,
        154, 159, 165, 171, 176, 184,
        188, 195, 202, 208, 215, 221,
        227, 234, 241, 247, 254, 262
    ];

    return new Dataset(
        values.map((actual, period) => ({ period, actual }))
    );
}

async function main() {
    const engine = new ForecastEngine({
        maximumMAPE: 15
    });

    engine.on('trainingStarted', () => {
        console.log('Model training started.');
    });

    engine.on('trainingCompleted', result => {
        console.log('Model training completed:', result.state);
    });

    engine.on('trainingFailed', error => {
        console.error('Training failure:', error.message);
    });

    engine.on('forecastGenerated', results => {
        console.log(`Generated ${results.length} forecasts.`);
    });

    const dataset = createHistoricalDataset();

    const result = await engine.train(dataset, 4);

    console.log('\nEVALUATION');
    console.table(result.metrics);

    console.log('\nMODEL COEFFICIENTS');
    console.table(result.coefficients);

    if (result.state === ModelState.DEPLOYABLE) {
        const periods = Array.from(
            { length: 6 },
            (_, index) => dataset.observations.length + index
        );

        const forecasts = engine.forecast(periods);

        console.log('\nFUTURE FORECASTS');
        console.table(forecasts);

        await saveForecasts(
            'javascript_forecasts.csv',
            forecasts
        );

        console.log('Saved javascript_forecasts.csv');
    } else {
        console.log('Deployment rejected by model quality policy.');
    }

    // Verify invalid input handling.
    try {
        new Dataset([
            { period: 0, actual: 10 },
            { period: 0, actual: 20 },
            { period: 1, actual: 30 },
            { period: 2, actual: 40 },
            { period: 3, actual: 50 },
            { period: 4, actual: 60 }
        ]);
    } catch (error) {
        console.log('\nValidation test:', error.message);
    }
}

main().catch(error => {
    console.error('Application failure:', error.message);
    process.exitCode = 1;
});
