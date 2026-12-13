"use strict";

/**
 * Customer Churn and Business Outcome Prediction
 * Node.js | No External Dependencies
 *
 * Predicts churn probability using logistic regression.
 */

const MODEL_VERSION = "1.0.0";
const THRESHOLD = 0.50;

const COEFFICIENTS = Object.freeze({
    intercept: -2.4,
    tenure_months: -0.035,
    monthly_charge: 0.045,
    support_tickets: 0.42,
    late_payments: 0.65,
    usage_decline: 1.10,
    month_to_month: 0.90
});

const LIMITS = Object.freeze({
    tenure_months: [0, 600],
    monthly_charge: [0, 1000000],
    support_tickets: [0, 10000],
    late_payments: [0, 10000],
    usage_decline: [0, 1],
    month_to_month: [0, 1]
});

function validateCustomer(customer) {
    if (
        customer === null ||
        typeof customer !== "object" ||
        Array.isArray(customer)
    ) {
        throw new TypeError("Customer input must be an object.");
    }

    const validated = {};

    for (const [field, [minimum, maximum]] of Object.entries(LIMITS)) {
        if (!Object.prototype.hasOwnProperty.call(customer, field)) {
            throw new Error(`Missing required field: ${field}`);
        }

        const value = customer[field];

        if (
            typeof value !== "number" ||
            !Number.isFinite(value)
        ) {
            throw new TypeError(`${field} must be a finite number.`);
        }

        if (value < minimum || value > maximum) {
            throw new RangeError(
                `${field} must be between ${minimum} and ${maximum}.`
            );
        }

        if (
            ["tenure_months", "support_tickets", "late_payments"].includes(field) &&
            !Number.isInteger(value)
        ) {
            throw new TypeError(`${field} must be an integer.`);
        }

        if (
            ["usage_decline", "month_to_month"].includes(field) &&
            value !== 0 && value !== 1 &&
            field === "month_to_month"
        ) {
            throw new RangeError("month_to_month must be 0 or 1.");
        }

        validated[field] = value;
    }

    return validated;
}

function sigmoid(value) {
    if (value >= 0) {
        return 1 / (1 + Math.exp(-value));
    }

    const exponential = Math.exp(value);
    return exponential / (1 + exponential);
}

function predictCustomer(customer) {
    const features = validateCustomer(customer);

    let logit = COEFFICIENTS.intercept;

    for (const [feature, coefficient] of Object.entries(COEFFICIENTS)) {
        if (feature !== "intercept") {
            logit += coefficient * features[feature];
        }
    }

    const probability = sigmoid(logit);
    const prediction = probability >= THRESHOLD ? 1 : 0;

    let riskLevel;
    let recommendation;

    if (probability >= 0.75) {
        riskLevel = "HIGH";
        recommendation =
            "Immediate retention intervention. Contact customer and investigate service issues.";
    } else if (probability >= THRESHOLD) {
        riskLevel = "MEDIUM";
        recommendation =
            "Launch a proactive retention campaign and review pricing and customer experience.";
    } else {
        riskLevel = "LOW";
        recommendation =
            "Maintain engagement and monitor customer activity.";
    }

    return {
        model_version: MODEL_VERSION,
        churn_probability: Number(probability.toFixed(6)),
        churn_probability_percentage: Number((probability * 100).toFixed(2)),
        prediction,
        prediction_label: prediction === 1 ? "CHURN" : "RETAIN",
        risk_level: riskLevel,
        business_recommendation: recommendation
    };
}

function main() {
    const customer = {
        tenure_months: 8,
        monthly_charge: 85,
        support_tickets: 4,
        late_payments: 2,
        usage_decline: 0.8,
        month_to_month: 1
    };

    try {
        console.log(JSON.stringify(predictCustomer(customer), null, 4));
    } catch (error) {
        console.error(JSON.stringify({
            error: error.message
        }, null, 4));

        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    predictCustomer,
    validateCustomer,
    sigmoid
};
