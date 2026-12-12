"use strict";

/*
 * Forecasting Models
 *
 * Implements:
 * 1. Simple Moving Average
 * 2. Weighted Moving Average
 * 3. Simple Exponential Smoothing
 * 4. Holt's Linear Trend Method
 * 5. Forecast Accuracy Metrics
 *
 * Compatible with Node.js 18+.
 */

const readline = require("node:readline");

function validateSeries(data) {
    if (!Array.isArray(data) || data.length < 3) {
        throw new Error("At least three observations are required.");
    }

    for (const value of data) {
        if (
            typeof value !== "number" ||
            !Number.isFinite(value)
        ) {
            throw new Error("All observations must be finite numbers.");
        }
    }

    return [...data];
}

function validatePeriods(periods) {
    if (
        !Number.isInteger(periods) ||
        periods < 1 ||
        periods > 10000
    ) {
        throw new Error("Periods must be between 1 and 10000.");
    }
}

function movingAverage(data, window) {
    if (
        !Number.isInteger(window) ||
        window < 1 ||
        window > data.length
    ) {
        throw new Error("Invalid moving average window.");
    }

    const recent = data.slice(-window);

    return recent.reduce((sum, value) => sum + value, 0) / window;
}

function weightedMovingAverage(data, weights) {
    if (
        !Array.isArray(weights) ||
        weights.length === 0 ||
        weights.length > data.length
    ) {
        throw new Error("Invalid weights.");
    }

    if (
        weights.some(
            weight =>
                typeof weight !== "number" ||
                !Number.isFinite(weight) ||
                weight < 0
        )
    ) {
        throw new Error("Weights must be finite and non-negative.");
    }

    const weightSum = weights.reduce((a, b) => a + b, 0);

    if (weightSum <= 0) {
        throw new Error("At least one weight must be positive.");
    }

    const observations = data.slice(-weights.length);

    const weightedSum = observations.reduce(
        (sum, value, index) =>
            sum + value * weights[index],
        0
    );

    return weightedSum / weightSum;
}

function exponentialSmoothing(data, alpha, periods) {
    if (!Number.isFinite(alpha) || alpha <= 0 || alpha > 1) {
        throw new Error("Alpha must be between 0 and 1.");
    }

    validatePeriods(periods);

    let level = data[0];
    const fitted = [null];

    for (let i = 1; i < data.length; i++) {
        fitted.push(level);

        level =
            alpha * data[i] +
            (1 - alpha) * level;
    }

    return {
        level,
        fitted,
        forecast: Array(periods).fill(level)
    };
}

function holtForecast(data, alpha, beta, periods) {
    if (!Number.isFinite(alpha) || alpha <= 0 || alpha > 1) {
        throw new Error("Alpha must be between 0 and 1.");
    }

    if (!Number.isFinite(beta) || beta < 0 || beta > 1) {
        throw new Error("Beta must be between 0 and 1.");
    }

    validatePeriods(periods);

    let level = data[0];
    let trend = data[1] - data[0];

    const fitted = [null, level + trend];

    for (let i = 2; i < data.length; i++) {
        const previousLevel = level;

        level =
            alpha * data[i] +
            (1 - alpha) * (level + trend);

        trend =
            beta * (level - previousLevel) +
            (1 - beta) * trend;

        fitted.push(level + trend);
    }

    const forecast = [];

    for (let step = 1; step <= periods; step++) {
        forecast.push(level + step * trend);
    }

    return {
        level,
        trend,
        fitted,
        forecast
    };
}

function evaluate(actual, predicted) {
    if (
        actual.length !== predicted.length ||
        actual.length === 0
    ) {
        throw new Error("Actual and predicted lengths must match.");
    }

    let absoluteError = 0;
    let squaredError = 0;
    let percentageError = 0;
    let percentageCount = 0;

    for (let i = 0; i < actual.length; i++) {
        const error = actual[i] - predicted[i];

        absoluteError += Math.abs(error);
        squaredError += error * error;

        if (actual[i] !== 0) {
            percentageError +=
                Math.abs(error / actual[i]) * 100;

            percentageCount++;
        }
    }

    const mae = absoluteError / actual.length;
    const mse = squaredError / actual.length;

    return {
        MAE: mae,
        MSE: mse,
        RMSE: Math.sqrt(mse),
        MAPE: percentageCount
            ? percentageError / percentageCount
            : null,
        MAPE_observations: percentageCount
    };
}

function runForecasting(
    input,
    window = 3,
    alpha = 0.3,
    beta = 0.2,
    periods = 3
) {
    const data = validateSeries(input);

    validatePeriods(periods);

    const sma = movingAverage(data, window);

    const weights = Array.from(
        { length: window },
        (_, index) => index + 1
    );

    const wma = weightedMovingAverage(data, weights);

    return {
        observations: data,

        moving_average: {
            window,
            forecast: Array(periods).fill(sma)
        },

        weighted_moving_average: {
            forecast: Array(periods).fill(wma)
        },

        exponential_smoothing:
            exponentialSmoothing(data, alpha, periods),

        holt_linear:
            holtForecast(data, alpha, beta, periods)
    };
}

function main() {
    const rl = readline.createInterface({
        input: process.stdin,
        output: process.stdout
    });

    const defaults = {
        data: [120, 125, 130, 128, 135, 140, 145, 150, 148, 155],
        window: 3,
        alpha: 0.3,
        beta: 0.2,
        periods: 3
    };

    rl.question(
        "Enter historical observations as JSON (Enter for defaults): ",
        answer => {
            try {
                const data = answer.trim()
                    ? JSON.parse(answer)
                    : defaults.data;

                const result = runForecasting(
                    data,
                    defaults.window,
                    defaults.alpha,
                    defaults.beta,
                    defaults.periods
                );

                console.log(JSON.stringify(result, null, 4));

            } catch (error) {
                console.error("Error:", error.message);
                process.exitCode = 1;
            } finally {
                rl.close();
            }
        }
    );
}

if (require.main === module) {
    main();
}

module.exports = {
    validateSeries,
    movingAverage,
    weightedMovingAverage,
    exponentialSmoothing,
    holtForecast,
    evaluate,
    runForecasting
};
