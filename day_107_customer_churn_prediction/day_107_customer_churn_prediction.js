"use strict";

/*
 * Customer Churn Prediction
 * Logistic Regression with Batch Gradient Descent.
 * Requires Node.js. No external dependencies.
 */

const FEATURE_NAMES = [
    "tenure_months",
    "monthly_charges",
    "support_tickets",
    "late_payments",
    "usage_drop_pct"
];

const SCALES = [60, 200, 10, 6, 100];

const TRAINING_DATA = [
    [[48, 65, 0, 0, 5], 0],
    [[36, 80, 1, 0, 10], 0],
    [[60, 55, 0, 0, 5], 0],
    [[24, 95, 2, 1, 15], 0],
    [[12, 110, 3, 1, 30], 0],
    [[6, 150, 5, 3, 65], 1],
    [[3, 180, 8, 5, 90], 1],
    [[8, 140, 6, 4, 75], 1],
    [[4, 160, 7, 4, 85], 1],
    [[18, 120, 4, 2, 45], 1],
    [[50, 75, 1, 0, 10], 0],
    [[30, 90, 2, 1, 20], 0],
    [[2, 190, 9, 6, 95], 1],
    [[42, 70, 1, 0, 8], 0],
    [[10, 130, 5, 3, 60], 1],
    [[54, 60, 0, 0, 3], 0]
];

function validateCustomer(features) {
    if (!Array.isArray(features) || features.length !== 5) {
        throw new Error("Exactly five customer features are required.");
    }

    const limits = [
        [0, 600],
        [0, 100000],
        [0, 10000],
        [0, 10000],
        [0, 100]
    ];

    features.forEach((value, index) => {
        if (
            typeof value !== "number" ||
            !Number.isFinite(value)
        ) {
            throw new Error(
                `${FEATURE_NAMES[index]} must be a finite number.`
            );
        }

        const [minimum, maximum] = limits[index];

        if (value < minimum || value > maximum) {
            throw new Error(
                `${FEATURE_NAMES[index]} is outside the allowed range.`
            );
        }
    });
}

function sigmoid(value) {
    if (value >= 0) {
        return 1 / (1 + Math.exp(-Math.min(value, 700)));
    }

    const expValue = Math.exp(Math.max(value, -700));
    return expValue / (1 + expValue);
}

class ChurnPredictor {
    constructor(
        learningRate = 0.15,
        iterations = 3000,
        l2 = 0.01
    ) {
        if (
            !Number.isFinite(learningRate) ||
            learningRate <= 0 ||
            !Number.isInteger(iterations) ||
            iterations <= 0 ||
            !Number.isFinite(l2) ||
            l2 < 0
        ) {
            throw new Error("Invalid training parameters.");
        }

        this.learningRate = learningRate;
        this.iterations = iterations;
        this.l2 = l2;

        this.weights = Array(5).fill(0);
        this.bias = 0;
        this.trained = false;
    }

    transform(features) {
        validateCustomer(features);

        return features.map(
            (value, index) => value / SCALES[index]
        );
    }

    train(dataset) {
        if (!Array.isArray(dataset) || dataset.length < 2) {
            throw new Error(
                "At least two training records are required."
            );
        }

        const normalizedData = dataset.map(([features, label]) => {
            if (label !== 0 && label !== 1) {
                throw new Error("Labels must be binary.");
            }

            return [this.transform(features), label];
        });

        if (
            new Set(normalizedData.map(item => item[1])).size < 2
        ) {
            throw new Error(
                "Training requires both churn classes."
            );
        }

        const count = normalizedData.length;

        for (let iteration = 0;
             iteration < this.iterations;
             iteration++) {

            const gradients = Array(5).fill(0);
            let biasGradient = 0;

            for (const [features, label] of normalizedData) {
                let score = this.bias;

                for (let i = 0; i < 5; i++) {
                    score += this.weights[i] * features[i];
                }

                const error = sigmoid(score) - label;

                biasGradient += error;

                for (let i = 0; i < 5; i++) {
                    gradients[i] += error * features[i];
                }
            }

            this.bias -= (
                this.learningRate * biasGradient / count
            );

            for (let i = 0; i < 5; i++) {
                const gradient =
                    gradients[i] / count +
                    this.l2 * this.weights[i];

                this.weights[i] -= (
                    this.learningRate * gradient
                );
            }
        }

        this.trained = true;
    }

    predictProbability(features) {
        if (!this.trained) {
            throw new Error("Train the model before prediction.");
        }

        const normalized = this.transform(features);

        let score = this.bias;

        for (let i = 0; i < 5; i++) {
            score += this.weights[i] * normalized[i];
        }

        return sigmoid(score);
    }

    predict(features, threshold = 0.5) {
        if (
            !Number.isFinite(threshold) ||
            threshold <= 0 ||
            threshold >= 1
        ) {
            throw new Error("Threshold must be between 0 and 1.");
        }

        const probability = this.predictProbability(features);

        return {
            churn_probability: Number(probability.toFixed(4)),
            churn_prediction: Number(probability >= threshold),
            risk_level:
                probability >= 0.70 ? "High" :
                probability >= 0.40 ? "Medium" : "Low",
            recommended_action:
                probability >= 0.70
                    ? "Immediate retention intervention"
                    : probability >= 0.40
                    ? "Targeted retention campaign"
                    : "Continue regular engagement"
        };
    }
}

function main() {
    const model = new ChurnPredictor();

    model.train(TRAINING_DATA);

    const customers = [
        [5, 175, 8, 5, 90],
        [36, 85, 1, 0, 10],
        [15, 125, 4, 2, 50]
    ];

    console.log("\nCUSTOMER CHURN PREDICTION");
    console.log("=".repeat(55));

    customers.forEach((customer, index) => {
        const result = model.predict(customer);

        console.log(`\nCustomer ${index + 1}`);
        console.log("Features:", customer);
        console.log(
            "Churn probability:",
            `${(result.churn_probability * 100).toFixed(2)}%`
        );
        console.log("Prediction:", result.churn_prediction);
        console.log("Risk:", result.risk_level);
        console.log("Action:", result.recommended_action);
    });

    console.log("\nMODEL COEFFICIENTS");
    console.log("Bias:", model.bias.toFixed(6));

    FEATURE_NAMES.forEach((name, index) => {
        console.log(
            `${name}: ${model.weights[index].toFixed(6)}`
        );
    });
}

try {
    main();
} catch (error) {
    console.error("Error:", error.message);
    process.exitCode = 1;
}
