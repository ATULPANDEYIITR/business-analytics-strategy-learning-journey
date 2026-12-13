#!/usr/bin/env node
"use strict";

/**
 * Predictive Business Regression Model
 * Ordinary Least Squares using native JavaScript.
 */

const fs = require("node:fs");
const path = require("node:path");

function validateDataset(data) {
    if (!Array.isArray(data) || data.length < 3) {
        throw new Error("At least three observations are required.");
    }

    for (const [index, item] of data.entries()) {
        if (
            !item ||
            !Number.isFinite(item.marketing_spend) ||
            !Number.isFinite(item.revenue)
        ) {
            throw new Error(`Invalid observation at index ${index}.`);
        }
    }

    const meanX =
        data.reduce((sum, item) => sum + item.marketing_spend, 0) /
        data.length;

    const varianceX = data.reduce(
        (sum, item) => sum + (item.marketing_spend - meanX) ** 2,
        0
    );

    if (varianceX <= 1e-12) {
        throw new Error("Marketing spend must have variation.");
    }
}

function parseCSV(filePath) {
    const resolved = path.resolve(filePath);

    if (
        !resolved.startsWith(process.cwd() + path.sep) ||
        !fs.existsSync(resolved) ||
        !fs.statSync(resolved).isFile()
    ) {
        throw new Error("CSV must be an existing file inside the current directory.");
    }

    const lines = fs.readFileSync(resolved, "utf8")
        .replace(/^\uFEFF/, "")
        .trim()
        .split(/\r?\n/);

    if (lines.length < 4) {
        throw new Error("CSV must contain a header and at least three observations.");
    }

    const headers = lines[0].split(",").map(value => value.trim());
    const xIndex = headers.indexOf("marketing_spend");
    const yIndex = headers.indexOf("revenue");

    if (xIndex === -1 || yIndex === -1) {
        throw new Error("Required CSV columns are missing.");
    }

    return lines.slice(1).map((line, index) => {
        const values = line.split(",").map(value => value.trim());

        if (values.length !== headers.length) {
            throw new Error(`Invalid CSV structure at row ${index + 2}.`);
        }

        return {
            marketing_spend: Number(values[xIndex]),
            revenue: Number(values[yIndex])
        };
    });
}

function trainRegression(data) {
    validateDataset(data);

    const n = data.length;

    const meanX = data.reduce(
        (sum, item) => sum + item.marketing_spend, 0
    ) / n;

    const meanY = data.reduce(
        (sum, item) => sum + item.revenue, 0
    ) / n;

    let covariance = 0;
    let varianceX = 0;
    let totalVariance = 0;

    for (const item of data) {
        const dx = item.marketing_spend - meanX;
        const dy = item.revenue - meanY;

        covariance += dx * dy;
        varianceX += dx * dx;
        totalVariance += dy * dy;
    }

    const slope = covariance / varianceX;
    const intercept = meanY - slope * meanX;

    let squaredError = 0;
    let absoluteError = 0;

    for (const item of data) {
        const prediction = intercept + slope * item.marketing_spend;
        const residual = item.revenue - prediction;

        squaredError += residual ** 2;
        absoluteError += Math.abs(residual);
    }

    const rSquared =
        totalVariance > 0
            ? 1 - squaredError / totalVariance
            : 1;

    return {
        intercept,
        slope,
        rSquared,
        rmse: Math.sqrt(squaredError / n),
        mae: absoluteError / n,
        observations: n
    };
}

function main() {
    try {
        const args = process.argv.slice(2);
        let spend = 15000;
        let csvFile = null;

        for (let i = 0; i < args.length; i++) {
            if (args[i] === "--spend" && args[i + 1]) {
                spend = Number(args[++i]);
            } else if (args[i] === "--csv" && args[i + 1]) {
                csvFile = args[++i];
            } else {
                throw new Error(`Unknown or incomplete argument: ${args[i]}`);
            }
        }

        if (!Number.isFinite(spend) || spend < 0) {
            throw new Error("Marketing spend must be finite and non-negative.");
        }

        const data = csvFile
            ? parseCSV(csvFile)
            : [
                [1000, 12000], [2000, 18000],
                [3000, 22000], [4000, 28000],
                [5000, 31000], [6000, 39000],
                [7000, 42000], [8000, 48000],
                [9000, 52000], [10000, 57000]
            ].map(([marketing_spend, revenue]) => ({
                marketing_spend,
                revenue
            }));

        const model = trainRegression(data);
        const prediction = model.intercept + model.slope * spend;

        console.log("\nPREDICTIVE BUSINESS REGRESSION MODEL");
        console.log("---------------------------------------------");
        console.log(`Observations      : ${model.observations}`);
        console.log(`Intercept         : ${model.intercept.toFixed(4)}`);
        console.log(`Slope             : ${model.slope.toFixed(4)}`);
        console.log(`R-squared         : ${model.rSquared.toFixed(4)}`);
        console.log(`RMSE              : ${model.rmse.toFixed(4)}`);
        console.log(`MAE               : ${model.mae.toFixed(4)}`);
        console.log(`Marketing spend   : ${spend.toFixed(2)}`);
        console.log(`Predicted revenue : ${prediction.toFixed(2)}`);
        console.log("---------------------------------------------");

        if (model.rSquared < 0.5) {
            console.log("Warning: Low explanatory power.");
        }
    } catch (error) {
        console.error(`Error: ${error.message}`);
        process.exitCode = 1;
    }
}

main();
