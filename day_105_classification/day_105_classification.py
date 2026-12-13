#!/usr/bin/env python3
"""
Customer Churn and Business Outcome Prediction
Python 3 | Standard Library Only

Predicts customer churn probability using an interpretable
logistic regression scoring model.
"""

import argparse
import json
import math
import sys


MODEL_VERSION = "1.0.0"
THRESHOLD = 0.50

COEFFICIENTS = {
    "intercept": -2.4,
    "tenure_months": -0.035,
    "monthly_charge": 0.045,
    "support_tickets": 0.42,
    "late_payments": 0.65,
    "usage_decline": 1.10,
    "month_to_month": 0.90,
}


def validate_input(data):
    """Validate and normalize customer features."""

    required = list(COEFFICIENTS.keys())[1:]
    missing = [key for key in required if key not in data]

    if missing:
        raise ValueError(f"Missing required fields: {', '.join(missing)}")

    normalized = {}

    limits = {
        "tenure_months": (0, 600),
        "monthly_charge": (0, 1000000),
        "support_tickets": (0, 10000),
        "late_payments": (0, 10000),
        "usage_decline": (0, 1),
        "month_to_month": (0, 1),
    }

    for field, (minimum, maximum) in limits.items():
        value = data[field]

        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise ValueError(f"{field} must be a numeric value.")

        if not math.isfinite(value):
            raise ValueError(f"{field} must be finite.")

        if not minimum <= value <= maximum:
            raise ValueError(
                f"{field} must be between {minimum} and {maximum}."
            )

        if field in ("tenure_months", "support_tickets", "late_payments"):
            if not float(value).is_integer():
                raise ValueError(f"{field} must be an integer.")

        normalized[field] = value

    return normalized


def sigmoid(value):
    """Numerically stable sigmoid function."""

    if value >= 0:
        return 1.0 / (1.0 + math.exp(-value))

    exp_value = math.exp(value)
    return exp_value / (1.0 + exp_value)


def predict(customer):
    """Calculate churn probability and business recommendation."""

    features = validate_input(customer)

    logit = COEFFICIENTS["intercept"]

    for feature, coefficient in COEFFICIENTS.items():
        if feature != "intercept":
            logit += coefficient * features[feature]

    probability = sigmoid(logit)
    prediction = int(probability >= THRESHOLD)

    if probability >= 0.75:
        risk_level = "HIGH"
        recommendation = (
            "Immediate retention intervention. "
            "Contact customer and investigate service issues."
        )
    elif probability >= THRESHOLD:
        risk_level = "MEDIUM"
        recommendation = (
            "Proactive retention campaign. "
            "Review pricing, payment patterns and customer experience."
        )
    else:
        risk_level = "LOW"
        recommendation = (
            "Maintain engagement and monitor customer activity."
        )

    return {
        "model_version": MODEL_VERSION,
        "churn_probability": round(probability, 6),
        "churn_probability_percentage": round(probability * 100, 2),
        "prediction": prediction,
        "prediction_label": "CHURN" if prediction else "RETAIN",
        "risk_level": risk_level,
        "business_recommendation": recommendation,
    }


def main():
    parser = argparse.ArgumentParser(
        description="Predict customer churn and recommend business actions."
    )

    parser.add_argument("--tenure", type=int, required=True)
    parser.add_argument("--charge", type=float, required=True)
    parser.add_argument("--tickets", type=int, required=True)
    parser.add_argument("--late-payments", type=int, required=True)
    parser.add_argument("--usage-decline", type=float, required=True)
    parser.add_argument(
        "--month-to-month",
        type=int,
        choices=[0, 1],
        required=True
    )

    args = parser.parse_args()

    customer = {
        "tenure_months": args.tenure,
        "monthly_charge": args.charge,
        "support_tickets": args.tickets,
        "late_payments": args.late_payments,
        "usage_decline": args.usage_decline,
        "month_to_month": args.month_to_month,
    }

    try:
        result = predict(customer)
        print(json.dumps(result, indent=4))
    except (ValueError, OverflowError) as error:
        print(json.dumps({"error": str(error)}, indent=4))
        sys.exit(1)


if __name__ == "__main__":
    main()
