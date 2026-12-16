#!/usr/bin/env python3
"""
Customer Churn Prediction using Logistic Regression.

Features:
1. Customer tenure
2. Monthly charges
3. Support tickets
4. Late payments
5. Usage decline percentage

Uses gradient descent with L2 regularization.
Only Python standard library is required.
"""

import math
import sys


FEATURE_NAMES = [
    "tenure_months",
    "monthly_charges",
    "support_tickets",
    "late_payments",
    "usage_drop_pct"
]

SCALES = [60.0, 200.0, 10.0, 6.0, 100.0]

TRAINING_DATA = [
    ([48, 65, 0, 0, 5], 0),
    ([36, 80, 1, 0, 10], 0),
    ([60, 55, 0, 0, 5], 0),
    ([24, 95, 2, 1, 15], 0),
    ([12, 110, 3, 1, 30], 0),
    ([6, 150, 5, 3, 65], 1),
    ([3, 180, 8, 5, 90], 1),
    ([8, 140, 6, 4, 75], 1),
    ([4, 160, 7, 4, 85], 1),
    ([18, 120, 4, 2, 45], 1),
    ([50, 75, 1, 0, 10], 0),
    ([30, 90, 2, 1, 20], 0),
    ([2, 190, 9, 6, 95], 1),
    ([42, 70, 1, 0, 8], 0),
    ([10, 130, 5, 3, 60], 1),
    ([54, 60, 0, 0, 3], 0),
]


def validate_customer(features):
    if len(features) != 5:
        raise ValueError("Exactly five customer features are required.")

    limits = [
        (0, 600),
        (0, 100000),
        (0, 10000),
        (0, 10000),
        (0, 100)
    ]

    for name, value, (minimum, maximum) in zip(
        FEATURE_NAMES, features, limits
    ):
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise ValueError(f"{name} must be numeric.")

        if not math.isfinite(value):
            raise ValueError(f"{name} must be finite.")

        if not minimum <= value <= maximum:
            raise ValueError(
                f"{name} must be between {minimum} and {maximum}."
            )


def sigmoid(value):
    if value >= 0:
        return 1.0 / (1.0 + math.exp(-min(value, 700)))

    exp_value = math.exp(max(value, -700))
    return exp_value / (1.0 + exp_value)


class ChurnPredictor:

    def __init__(self, learning_rate=0.15, iterations=3000, l2=0.01):
        if learning_rate <= 0 or iterations <= 0 or l2 < 0:
            raise ValueError("Invalid model training parameters.")

        self.learning_rate = learning_rate
        self.iterations = iterations
        self.l2 = l2
        self.weights = [0.0] * 5
        self.bias = 0.0
        self.trained = False

    def transform(self, features):
        validate_customer(features)
        return [
            float(value) / scale
            for value, scale in zip(features, SCALES)
        ]

    def predict_probability(self, features):
        if not self.trained:
            raise RuntimeError("Model must be trained first.")

        normalized = self.transform(features)

        score = self.bias + sum(
            weight * value
            for weight, value in zip(self.weights, normalized)
        )

        return sigmoid(score)

    def train(self, dataset):
        if not dataset:
            raise ValueError("Training dataset cannot be empty.")

        if len(dataset) < 2:
            raise ValueError("At least two training records are required.")

        normalized_data = []

        for features, label in dataset:
            validate_customer(features)

            if label not in (0, 1):
                raise ValueError("Labels must be binary: 0 or 1.")

            normalized_data.append(
                (self.transform(features), label)
            )

        if len({label for _, label in normalized_data}) < 2:
            raise ValueError("Training requires both churn classes.")

        count = len(normalized_data)

        for _ in range(self.iterations):
            gradients = [0.0] * 5
            bias_gradient = 0.0

            for features, label in normalized_data:
                prediction = sigmoid(
                    self.bias + sum(
                        w * x
                        for w, x in zip(self.weights, features)
                    )
                )

                error = prediction - label
                bias_gradient += error

                for index in range(5):
                    gradients[index] += error * features[index]

            self.bias -= (
                self.learning_rate * bias_gradient / count
            )

            for index in range(5):
                gradient = (
                    gradients[index] / count
                    + self.l2 * self.weights[index]
                )

                self.weights[index] -= (
                    self.learning_rate * gradient
                )

        self.trained = True

    def predict(self, features, threshold=0.5):
        if not 0 < threshold < 1:
            raise ValueError("Threshold must be between 0 and 1.")

        probability = self.predict_probability(features)

        return {
            "churn_probability": round(probability, 4),
            "churn_prediction": int(probability >= threshold),
            "risk_level": (
                "High" if probability >= 0.70
                else "Medium" if probability >= 0.40
                else "Low"
            ),
            "recommended_action": (
                "Immediate retention intervention"
                if probability >= 0.70
                else "Targeted retention campaign"
                if probability >= 0.40
                else "Continue regular engagement"
            )
        }


def main():
    try:
        model = ChurnPredictor()
        model.train(TRAINING_DATA)

        customers = [
            [5, 175, 8, 5, 90],
            [36, 85, 1, 0, 10],
            [15, 125, 4, 2, 50]
        ]

        print("\nCUSTOMER CHURN PREDICTION")
        print("=" * 55)

        for index, customer in enumerate(customers, start=1):
            result = model.predict(customer)

            print(f"\nCustomer {index}")
            print(f"Features: {customer}")
            print(
                f"Churn probability: "
                f"{result['churn_probability']:.2%}"
            )
            print(f"Prediction: {result['churn_prediction']}")
            print(f"Risk: {result['risk_level']}")
            print(f"Action: {result['recommended_action']}")

        print("\nMODEL COEFFICIENTS")
        print("Bias:", round(model.bias, 6))

        for name, weight in zip(FEATURE_NAMES, model.weights):
            print(f"{name}: {weight:.6f}")

    except (ValueError, RuntimeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
