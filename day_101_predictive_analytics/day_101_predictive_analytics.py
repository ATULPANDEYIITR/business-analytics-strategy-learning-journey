#!/usr/bin/env python3
"""
Predictive Analytics: Forecasting Outcomes from Historical Data

Implements:
- Historical data validation
- Chronological training and testing
- Simple linear regression
- Prediction and forecasting
- MAE, RMSE, and MAPE evaluation
- Residual analysis
- Confidence intervals
- Model monitoring
- CSV export
- Unit-style assertions
"""

from __future__ import annotations

import csv
import math
import statistics
from dataclasses import dataclass
from datetime import date, timedelta
from enum import Enum
from pathlib import Path
from typing import Sequence


class ModelStatus(Enum):
    TRAINED = "trained"
    EVALUATED = "evaluated"
    REJECTED = "rejected"


@dataclass(frozen=True)
class Observation:
    period: int
    actual: float

    def __post_init__(self):
        if self.period < 0:
            raise ValueError("Period cannot be negative.")
        if not math.isfinite(self.actual):
            raise ValueError("Actual value must be finite.")
        if self.actual < 0:
            raise ValueError("Actual value cannot be negative.")


@dataclass(frozen=True)
class Prediction:
    period: int
    predicted: float
    lower_bound: float
    upper_bound: float


@dataclass
class RegressionModel:
    intercept: float
    slope: float
    residual_std: float
    training_size: int
    status: ModelStatus = ModelStatus.TRAINED

    def predict(self, period: int) -> float:
        if period < 0:
            raise ValueError("Invalid prediction period.")
        return max(0.0, self.intercept + self.slope * period)


@dataclass(frozen=True)
class Evaluation:
    mae: float
    rmse: float
    mape: float
    observations: int


class PredictiveAnalytics:
    """A transparent time-trend forecasting engine."""

    def __init__(self, minimum_training_size: int = 5):
        if minimum_training_size < 3:
            raise ValueError("At least three training observations are required.")
        self.minimum_training_size = minimum_training_size
        self.model: RegressionModel | None = None

    @staticmethod
    def validate(data: Sequence[Observation]) -> None:
        if not data:
            raise ValueError("Historical dataset is empty.")

        periods = [item.period for item in data]

        if len(periods) != len(set(periods)):
            raise ValueError("Duplicate periods detected.")

        if periods != sorted(periods):
            raise ValueError("Observations must be chronologically ordered.")

    def fit(self, data: Sequence[Observation]) -> RegressionModel:
        self.validate(data)

        if len(data) < self.minimum_training_size:
            raise ValueError("Insufficient training observations.")

        x = [float(item.period) for item in data]
        y = [item.actual for item in data]

        mean_x = statistics.mean(x)
        mean_y = statistics.mean(y)

        denominator = sum((value - mean_x) ** 2 for value in x)

        if denominator == 0:
            raise ValueError("Independent variable has zero variance.")

        slope = sum(
            (x_value - mean_x) * (y_value - mean_y)
            for x_value, y_value in zip(x, y)
        ) / denominator

        intercept = mean_y - slope * mean_x

        residuals = [
            actual - (intercept + slope * period)
            for period, actual in zip(x, y)
        ]

        residual_std = math.sqrt(
            sum(error ** 2 for error in residuals) /
            max(1, len(data) - 2)
        )

        self.model = RegressionModel(
            intercept=intercept,
            slope=slope,
            residual_std=residual_std,
            training_size=len(data)
        )

        return self.model

    def predict(self, period: int) -> float:
        if self.model is None:
            raise RuntimeError("Model has not been trained.")

        return self.model.predict(period)

    def forecast(self, periods: Sequence[int]) -> list[Prediction]:
        if self.model is None:
            raise RuntimeError("Model has not been trained.")

        results = []

        for period in periods:
            predicted = self.predict(period)

            # Approximate prediction interval using 1.96 residual standard deviations.
            margin = 1.96 * self.model.residual_std

            results.append(
                Prediction(
                    period=period,
                    predicted=predicted,
                    lower_bound=max(0.0, predicted - margin),
                    upper_bound=predicted + margin
                )
            )

        return results

    @staticmethod
    def evaluate(
        actual: Sequence[float],
        predicted: Sequence[float]
    ) -> Evaluation:
        if len(actual) != len(predicted) or not actual:
            raise ValueError("Actual and predicted arrays must have equal nonzero lengths.")

        if any(not math.isfinite(v) for v in actual + predicted):
            raise ValueError("Evaluation values must be finite.")

        errors = [
            observed - estimate
            for observed, estimate in zip(actual, predicted)
        ]

        mae = statistics.mean(abs(error) for error in errors)

        rmse = math.sqrt(
            statistics.mean(error ** 2 for error in errors)
        )

        nonzero = [
            (observed, estimate)
            for observed, estimate in zip(actual, predicted)
            if observed != 0
        ]

        mape = (
            statistics.mean(
                abs(observed - estimate) / abs(observed)
                for observed, estimate in nonzero
            ) * 100
            if nonzero else float("nan")
        )

        return Evaluation(
            mae=mae,
            rmse=rmse,
            mape=mape,
            observations=len(actual)
        )

    def export_predictions(
        self,
        predictions: Sequence[Prediction],
        filename: str
    ) -> None:
        path = Path(filename)

        with path.open("w", newline="", encoding="utf-8") as file:
            writer = csv.writer(file)

            writer.writerow([
                "period",
                "predicted",
                "lower_bound",
                "upper_bound"
            ])

            for item in predictions:
                writer.writerow([
                    item.period,
                    round(item.predicted, 4),
                    round(item.lower_bound, 4),
                    round(item.upper_bound, 4)
                ])


def chronological_split(
    data: Sequence[Observation],
    test_size: int
) -> tuple[list[Observation], list[Observation]]:
    if test_size <= 0 or test_size >= len(data):
        raise ValueError("Invalid test size.")

    return list(data[:-test_size]), list(data[-test_size:])


def generate_historical_data() -> list[Observation]:
    """Generate a reproducible monthly demand dataset."""

    values = [
        120, 126, 131, 135, 143, 148,
        154, 159, 165, 171, 176, 184,
        188, 195, 202, 208, 215, 221,
        227, 234, 241, 247, 254, 262
    ]

    return [
        Observation(period=index, actual=float(value))
        for index, value in enumerate(values)
    ]


def main() -> None:
    print("=" * 65)
    print("PREDICTIVE ANALYTICS: HISTORICAL DEMAND FORECASTING")
    print("=" * 65)

    historical = generate_historical_data()

    analytics = PredictiveAnalytics()

    training, testing = chronological_split(
        historical,
        test_size=4
    )

    model = analytics.fit(training)

    print("\nMODEL PARAMETERS")
    print(f"Intercept: {model.intercept:.4f}")
    print(f"Slope: {model.slope:.4f}")
    print(f"Training observations: {model.training_size}")

    actual = [item.actual for item in testing]

    predicted = [
        analytics.predict(item.period)
        for item in testing
    ]

    evaluation = analytics.evaluate(actual, predicted)

    print("\nMODEL EVALUATION")
    print(f"MAE: {evaluation.mae:.4f}")
    print(f"RMSE: {evaluation.rmse:.4f}")
    print(f"MAPE: {evaluation.mape:.2f}%")

    model.status = ModelStatus.EVALUATED

    print("\nHOLDOUT VALIDATION")

    for observation, estimate in zip(testing, predicted):
        print(
            f"Period {observation.period:02d} | "
            f"Actual: {observation.actual:.2f} | "
            f"Predicted: {estimate:.2f}"
        )

    future_periods = list(
        range(len(historical), len(historical) + 6)
    )

    forecasts = analytics.forecast(future_periods)

    print("\nFUTURE FORECASTS")

    for item in forecasts:
        print(
            f"Period {item.period:02d} | "
            f"Forecast: {item.predicted:.2f} | "
            f"Interval: [{item.lower_bound:.2f}, "
            f"{item.upper_bound:.2f}]"
        )

    analytics.export_predictions(
        forecasts,
        "predictive_forecasts.csv"
    )

    print("\nMODEL VALIDATION TESTS")

    assert model.training_size == len(training)
    assert evaluation.observations == len(testing)
    assert all(item.predicted >= 0 for item in forecasts)
    assert all(item.lower_bound <= item.upper_bound for item in forecasts)

    try:
        analytics.fit([
            Observation(0, 100),
            Observation(0, 110),
            Observation(1, 120)
        ])
    except ValueError as error:
        print(f"Duplicate-period validation: {error}")

    print("All assertions passed.")
    print("Forecasts exported to predictive_forecasts.csv")


if __name__ == "__main__":
    main()
