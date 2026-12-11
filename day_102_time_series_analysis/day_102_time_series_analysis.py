#!/usr/bin/env python3
"""
Time-Series Analysis: Trends, Seasonality and Forecasting

A self-contained time-series analysis engine featuring:
- Data validation and preprocessing
- Missing-period detection
- Moving averages
- Linear trend estimation using least squares
- Additive seasonal decomposition
- Seasonal forecasting
- MAE, RMSE and MAPE evaluation
- Forecast confidence intervals
- CSV import and export
- Reproducible synthetic data
- Unit-style assertions

Python 3.10+
Standard library only.
"""

from __future__ import annotations

import csv
import json
import math
import statistics
import logging
import argparse
from dataclasses import dataclass, asdict
from datetime import date
from enum import Enum
from pathlib import Path
from typing import Optional, Sequence


logging.basicConfig(
    level=logging.INFO,
    format="%(levelname)s: %(message)s"
)
logger = logging.getLogger("timeseries")


class TimeSeriesError(Exception):
    """Base exception for time-series operations."""


class ValidationError(TimeSeriesError):
    """Raised when input observations are invalid."""


class InsufficientDataError(TimeSeriesError):
    """Raised when insufficient observations are available."""


class Frequency(Enum):
    MONTHLY = 12
    QUARTERLY = 4
    WEEKLY = 52
    DAILY = 365


@dataclass(frozen=True)
class Observation:
    period: date
    value: float

    def __post_init__(self):
        if not math.isfinite(self.value):
            raise ValidationError("Observation must be finite.")


@dataclass(frozen=True)
class Trend:
    slope: float
    intercept: float
    r_squared: float

    def predict(self, time_index: int) -> float:
        return self.intercept + self.slope * time_index


@dataclass(frozen=True)
class Forecast:
    period_index: int
    predicted_value: float
    lower_bound: float
    upper_bound: float


@dataclass(frozen=True)
class Metrics:
    mae: float
    rmse: float
    mape: Optional[float]


class TimeSeries:
    """Validated, chronologically ordered observations."""

    def __init__(self, observations: Sequence[Observation]):
        if len(observations) < 3:
            raise InsufficientDataError(
                "At least three observations are required."
            )

        ordered = sorted(observations, key=lambda x: x.period)

        if len({x.period for x in ordered}) != len(ordered):
            raise ValidationError("Duplicate observation periods detected.")

        self.observations = tuple(ordered)
        self.values = [x.value for x in ordered]

    @classmethod
    def from_csv(cls, filename: str) -> "TimeSeries":
        observations = []

        try:
            with open(filename, newline="", encoding="utf-8") as file:
                reader = csv.DictReader(file)

                if not {"period", "value"}.issubset(reader.fieldnames or []):
                    raise ValidationError(
                        "CSV requires period and value columns."
                    )

                for line, row in enumerate(reader, start=2):
                    try:
                        observations.append(
                            Observation(
                                date.fromisoformat(row["period"]),
                                float(row["value"])
                            )
                        )
                    except (ValueError, TypeError) as exc:
                        raise ValidationError(
                            f"Invalid CSV observation on line {line}."
                        ) from exc

        except OSError as exc:
            raise TimeSeriesError(f"Cannot read CSV: {exc}") from exc

        return cls(observations)

    def to_csv(self, filename: str) -> None:
        path = Path(filename)
        path.parent.mkdir(parents=True, exist_ok=True)

        with path.open("w", newline="", encoding="utf-8") as file:
            writer = csv.writer(file)
            writer.writerow(["period", "value"])

            for observation in self.observations:
                writer.writerow([
                    observation.period.isoformat(),
                    observation.value
                ])

    def detect_missing_months(self) -> list[str]:
        missing = []
        existing = {
            (x.period.year, x.period.month)
            for x in self.observations
        }

        first = self.observations[0].period
        last = self.observations[-1].period

        year, month = first.year, first.month

        while (year, month) <= (last.year, last.month):
            if (year, month) not in existing:
                missing.append(f"{year:04d}-{month:02d}")

            month += 1
            if month == 13:
                month = 1
                year += 1

        return missing


def moving_average(values: Sequence[float], window: int) -> list[Optional[float]]:
    if window <= 0:
        raise ValidationError("Window must be positive.")

    if window > len(values):
        raise ValidationError("Window exceeds observation count.")

    result = [None] * len(values)
    current_sum = sum(values[:window])

    for i in range(window - 1, len(values)):
        if i >= window:
            current_sum += values[i] - values[i - window]

        result[i] = current_sum / window

    return result


def fit_linear_trend(values: Sequence[float]) -> Trend:
    """Fit y = intercept + slope * t using ordinary least squares."""

    n = len(values)

    if n < 3:
        raise InsufficientDataError("At least three values are required.")

    x_mean = (n - 1) / 2
    y_mean = statistics.fmean(values)

    denominator = sum((i - x_mean) ** 2 for i in range(n))

    if denominator == 0:
        raise ValidationError("Cannot estimate trend.")

    slope = sum(
        (i - x_mean) * (value - y_mean)
        for i, value in enumerate(values)
    ) / denominator

    intercept = y_mean - slope * x_mean

    predictions = [intercept + slope * i for i in range(n)]

    residual_sum = sum(
        (actual - predicted) ** 2
        for actual, predicted in zip(values, predictions)
    )

    total_sum = sum((value - y_mean) ** 2 for value in values)

    r_squared = (
        1.0 - residual_sum / total_sum
        if total_sum > 0 else 1.0
    )

    return Trend(slope, intercept, r_squared)


def estimate_seasonality(
    values: Sequence[float],
    period: int
) -> list[float]:
    """
    Estimate additive seasonal effects.

    First remove the fitted linear trend, then calculate average
    residuals for each seasonal position. Centering ensures that
    seasonal effects sum to approximately zero.
    """

    if period < 2 or len(values) < 2 * period:
        raise InsufficientDataError(
            "At least two complete seasonal cycles are required."
        )

    trend = fit_linear_trend(values)

    residuals = [
        value - trend.predict(i)
        for i, value in enumerate(values)
    ]

    seasonal = []

    for position in range(period):
        group = residuals[position::period]

        if not group:
            raise InsufficientDataError("Incomplete seasonal positions.")

        seasonal.append(statistics.fmean(group))

    average_effect = statistics.fmean(seasonal)

    return [effect - average_effect for effect in seasonal]


def forecast(
    values: Sequence[float],
    seasonal: Sequence[float],
    horizon: int,
    confidence_multiplier: float = 1.96
) -> list[Forecast]:
    """Generate additive trend-seasonality forecasts."""

    if horizon <= 0 or horizon > 120:
        raise ValidationError("Horizon must be between 1 and 120.")

    if not seasonal:
        raise ValidationError("Seasonal component is empty.")

    if confidence_multiplier <= 0:
        raise ValidationError("Confidence multiplier must be positive.")

    trend = fit_linear_trend(values)
    fitted = [
        trend.predict(i) + seasonal[i % len(seasonal)]
        for i in range(len(values))
    ]

    residuals = [
        actual - predicted
        for actual, predicted in zip(values, fitted)
    ]

    degrees_of_freedom = max(1, len(values) - 2)
    residual_std = math.sqrt(
        sum(x * x for x in residuals) / degrees_of_freedom
    )

    results = []

    for step in range(horizon):
        index = len(values) + step

        # Prediction uncertainty grows with the forecast horizon.
        uncertainty = confidence_multiplier * residual_std * math.sqrt(
            1 + step / len(values)
        )

        prediction = (
            trend.predict(index) + seasonal[index % len(seasonal)]
        )

        results.append(
            Forecast(
                period_index=index,
                predicted_value=prediction,
                lower_bound=prediction - uncertainty,
                upper_bound=prediction + uncertainty
            )
        )

    return results


def evaluate(
    actual: Sequence[float],
    predicted: Sequence[float]
) -> Metrics:
    if len(actual) != len(predicted) or not actual:
        raise ValidationError("Evaluation arrays must have equal nonzero length.")

    errors = [
        a - p for a, p in zip(actual, predicted)
    ]

    mae = statistics.fmean(abs(x) for x in errors)
    rmse = math.sqrt(statistics.fmean(x * x for x in errors))

    nonzero = [
        (a, p) for a, p in zip(actual, predicted) if a != 0
    ]

    mape = (
        statistics.fmean(
            abs((a - p) / a) for a, p in nonzero
        ) * 100
        if nonzero else None
    )

    return Metrics(mae, rmse, mape)


def generate_monthly_data(
    years: int = 5,
    base: float = 1000,
    monthly_growth: float = 12
) -> TimeSeries:
    """Generate deterministic monthly business observations."""

    if years < 2 or years > 50:
        raise ValidationError("Years must be between 2 and 50.")

    if not math.isfinite(base) or not math.isfinite(monthly_growth):
        raise ValidationError("Generation parameters must be finite.")

    seasonal_pattern = [
        -100, -60, -20, 20, 60, 100,
        130, 110, 70, 20, -40, -90
    ]

    observations = []

    for index in range(years * 12):
        year = 2022 + index // 12
        month = index % 12 + 1

        noise = ((index * 17) % 19 - 9) * 2.0

        value = (
            base
            + monthly_growth * index
            + seasonal_pattern[index % 12]
            + noise
        )

        observations.append(
            Observation(date(year, month, 1), value)
        )

    return TimeSeries(observations)


def run_analysis(series: TimeSeries, horizon: int = 12) -> dict:
    values = series.values

    if len(values) < 24:
        raise InsufficientDataError(
            "Monthly seasonal analysis requires at least 24 observations."
        )

    trend = fit_linear_trend(values)
    seasonal = estimate_seasonality(values, 12)
    averages = moving_average(values, 12)

    # Hold out the final 12 observations for a simple rolling-origin
    # style validation using only the earlier history.
    training = values[:-12]
    testing = values[-12:]

    validation_seasonal = estimate_seasonality(training, 12)
    validation_trend = fit_linear_trend(training)

    validation_predictions = [
        validation_trend.predict(len(training) + i)
        + validation_seasonal[(len(training) + i) % 12]
        for i in range(len(testing))
    ]

    metrics = evaluate(testing, validation_predictions)
    future = forecast(values, seasonal, horizon)

    return {
        "observations": len(values),
        "missing_months": series.detect_missing_months(),
        "trend": asdict(trend),
        "seasonal_indices": seasonal,
        "moving_average_last": averages[-1],
        "validation_metrics": asdict(metrics),
        "forecast": [asdict(item) for item in future]
    }


def run_tests() -> None:
    assert moving_average([1, 2, 3, 4], 2) == [None, 1.5, 2.5, 3.5]

    trend = fit_linear_trend([10, 12, 14, 16, 18])
    assert abs(trend.slope - 2.0) < 1e-9

    metrics = evaluate([10, 20], [10, 18])
    assert abs(metrics.mae - 1.0) < 1e-9

    seasonal = estimate_seasonality(
        [100 + i * 2 + [10, -10][i % 2] for i in range(24)],
        2
    )
    assert abs(sum(seasonal)) < 1e-9

    try:
        TimeSeries([
            Observation(date(2025, 1, 1), 10),
            Observation(date(2025, 1, 1), 20),
            Observation(date(2025, 2, 1), 30)
        ])
        raise AssertionError("Duplicate periods were not rejected.")
    except ValidationError:
        pass

    print("All tests passed.")


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Trend, seasonality and forecasting engine."
    )

    parser.add_argument("--input", help="Input CSV with period,value columns.")
    parser.add_argument("--output", default="forecast_output.json")
    parser.add_argument("--horizon", type=int, default=12)
    parser.add_argument("--test", action="store_true")

    args = parser.parse_args()

    try:
        if args.test:
            run_tests()
            return

        series = (
            TimeSeries.from_csv(args.input)
            if args.input
            else generate_monthly_data()
        )

        report = run_analysis(series, args.horizon)

        output_path = Path(args.output)
        output_path.parent.mkdir(parents=True, exist_ok=True)

        output_path.write_text(
            json.dumps(report, indent=2, allow_nan=False),
            encoding="utf-8"
        )

        logger.info("Analysis completed.")
        logger.info("Trend slope: %.3f", report["trend"]["slope"])
        logger.info("Validation MAE: %.3f", report["validation_metrics"]["mae"])
        logger.info("Forecast saved to %s", output_path)

        print(json.dumps(report, indent=2, allow_nan=False))

    except (TimeSeriesError, OSError, ValueError) as exc:
        logger.error("%s", exc)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
