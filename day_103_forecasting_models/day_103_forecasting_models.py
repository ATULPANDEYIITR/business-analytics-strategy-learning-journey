#!/usr/bin/env python3
"""
Forecasting Models
Implements:
1. Simple Moving Average (SMA)
2. Weighted Moving Average (WMA)
3. Simple Exponential Smoothing (SES)
4. Holt's Linear Trend Method
5. Forecast accuracy metrics: MAE, MSE, RMSE, MAPE

Input: Historical numerical time-series data.
Output: Forecasts and model evaluation metrics.
"""

import argparse
import json
import math
import statistics
import sys
from typing import List, Dict, Optional


def validate_series(data: List[float]) -> List[float]:
    if not isinstance(data, list) or len(data) < 3:
        raise ValueError("At least three observations are required.")

    result = []

    for value in data:
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            raise ValueError("All observations must be numerical.")

        value = float(value)

        if not math.isfinite(value):
            raise ValueError("Observations must be finite.")

        result.append(value)

    return result


def moving_average(data: List[float], window: int) -> float:
    if not isinstance(window, int) or isinstance(window, bool):
        raise ValueError("Window must be an integer.")

    if window < 1 or window > len(data):
        raise ValueError("Invalid moving average window.")

    return statistics.fmean(data[-window:])


def weighted_moving_average(
    data: List[float],
    weights: List[float]
) -> float:
    if not weights or len(weights) > len(data):
        raise ValueError("Invalid number of weights.")

    if any(not math.isfinite(w) or w < 0 for w in weights):
        raise ValueError("Weights must be finite and non-negative.")

    total_weight = sum(weights)

    if total_weight <= 0:
        raise ValueError("At least one weight must be positive.")

    observations = data[-len(weights):]

    return sum(
        value * weight
        for value, weight in zip(observations, weights)
    ) / total_weight


def exponential_smoothing(
    data: List[float],
    alpha: float,
    periods: int
) -> Dict:
    if not 0 < alpha <= 1:
        raise ValueError("Alpha must be between 0 and 1.")

    if periods < 1:
        raise ValueError("Forecast periods must be positive.")

    level = data[0]
    fitted = [None]

    for actual in data[1:]:
        fitted.append(level)
        level = alpha * actual + (1 - alpha) * level

    return {
        "level": level,
        "fitted": fitted,
        "forecast": [level] * periods
    }


def holt_forecast(
    data: List[float],
    alpha: float,
    beta: float,
    periods: int
) -> Dict:
    if not 0 < alpha <= 1:
        raise ValueError("Alpha must be between 0 and 1.")

    if not 0 <= beta <= 1:
        raise ValueError("Beta must be between 0 and 1.")

    if periods < 1:
        raise ValueError("Forecast periods must be positive.")

    level = data[0]
    trend = data[1] - data[0]
    fitted = [None, level + trend]

    for actual in data[2:]:
        previous_level = level

        level = (
            alpha * actual
            + (1 - alpha) * (level + trend)
        )

        trend = (
            beta * (level - previous_level)
            + (1 - beta) * trend
        )

        fitted.append(level + trend)

    forecasts = [
        level + step * trend
        for step in range(1, periods + 1)
    ]

    return {
        "level": level,
        "trend": trend,
        "fitted": fitted,
        "forecast": forecasts
    }


def evaluate(actual: List[float], predicted: List[float]) -> Dict:
    if len(actual) != len(predicted) or not actual:
        raise ValueError("Actual and predicted lengths must match.")

    errors = [
        a - p
        for a, p in zip(actual, predicted)
    ]

    mae = statistics.fmean(abs(e) for e in errors)
    mse = statistics.fmean(e * e for e in errors)
    rmse = math.sqrt(mse)

    nonzero = [
        (abs(a - p) / abs(a)) * 100
        for a, p in zip(actual, predicted)
        if a != 0
    ]

    return {
        "MAE": mae,
        "MSE": mse,
        "RMSE": rmse,
        "MAPE": statistics.fmean(nonzero) if nonzero else None,
        "MAPE_observations": len(nonzero)
    }


def run_forecasting(
    data: List[float],
    window: int,
    alpha: float,
    beta: float,
    periods: int
) -> Dict:
    data = validate_series(data)

    sma = moving_average(data, window)
    wma = weighted_moving_average(
        data,
        list(range(1, window + 1))
    )

    ses = exponential_smoothing(data, alpha, periods)
    holt = holt_forecast(data, alpha, beta, periods)

    return {
        "observations": data,
        "moving_average": {
            "window": window,
            "forecast": [sma] * periods
        },
        "weighted_moving_average": {
            "forecast": [wma] * periods
        },
        "exponential_smoothing": ses,
        "holt_linear": holt
    }


def main():
    parser = argparse.ArgumentParser(
        description="Time-series forecasting using statistical models."
    )

    parser.add_argument(
        "--data",
        type=str,
        default="[120,125,130,128,135,140,145,150,148,155]",
        help="JSON array of historical observations."
    )

    parser.add_argument("--window", type=int, default=3)
    parser.add_argument("--alpha", type=float, default=0.3)
    parser.add_argument("--beta", type=float, default=0.2)
    parser.add_argument("--periods", type=int, default=3)

    args = parser.parse_args()

    try:
        if args.periods < 1 or args.periods > 10000:
            raise ValueError("Periods must be between 1 and 10000.")

        if args.window < 1:
            raise ValueError("Window must be positive.")

        if not math.isfinite(args.alpha) or not math.isfinite(args.beta):
            raise ValueError("Smoothing parameters must be finite.")

        data = json.loads(args.data)

        result = run_forecasting(
            data,
            args.window,
            args.alpha,
            args.beta,
            args.periods
        )

        print(json.dumps(result, indent=4, allow_nan=False))

    except (ValueError, TypeError, json.JSONDecodeError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
