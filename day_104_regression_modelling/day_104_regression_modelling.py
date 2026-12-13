#!/usr/bin/env python3
"""Predictive Business Regression Model using Ordinary Least Squares."""

from __future__ import annotations

import argparse
import csv
import math
import sys
from dataclasses import dataclass
from pathlib import Path


@dataclass
class RegressionModel:
    intercept: float
    slope: float
    r_squared: float
    rmse: float
    mae: float
    observations: int

    def predict(self, x: float) -> float:
        if not math.isfinite(x):
            raise ValueError("Prediction input must be finite.")
        return self.intercept + self.slope * x


def validate_data(data: list[tuple[float, float]]) -> None:
    if len(data) < 3:
        raise ValueError("At least three observations are required.")

    for x, y in data:
        if not math.isfinite(x) or not math.isfinite(y):
            raise ValueError("Dataset contains non-finite values.")

    mean_x = sum(x for x, _ in data) / len(data)
    variance = sum((x - mean_x) ** 2 for x, _ in data)

    if variance <= 1e-12:
        raise ValueError("Independent variable must have variation.")


def load_csv(file_path: str) -> list[tuple[float, float]]:
    path = Path(file_path)

    if not path.is_file() or not path.resolve().is_relative_to(Path.cwd().resolve()):
        raise ValueError("CSV must be an existing file inside the current directory.")

    data = []

    with path.open("r", newline="", encoding="utf-8") as file:
        reader = csv.DictReader(file)

        if not reader.fieldnames or not {"marketing_spend", "revenue"}.issubset(reader.fieldnames):
            raise ValueError(
                "CSV must contain marketing_spend and revenue columns."
            )

        for row_number, row in enumerate(reader, start=2):
            try:
                x = float(row["marketing_spend"])
                y = float(row["revenue"])
                data.append((x, y))
            except (ValueError, TypeError, KeyError) as exc:
                raise ValueError(
                    f"Invalid numeric data at CSV row {row_number}."
                ) from exc

    validate_data(data)
    return data


def train_model(data: list[tuple[float, float]]) -> RegressionModel:
    validate_data(data)

    n = len(data)
    mean_x = sum(x for x, _ in data) / n
    mean_y = sum(y for _, y in data) / n

    covariance = sum(
        (x - mean_x) * (y - mean_y) for x, y in data
    )
    variance_x = sum(
        (x - mean_x) ** 2 for x, _ in data
    )

    slope = covariance / variance_x
    intercept = mean_y - slope * mean_x

    predictions = [intercept + slope * x for x, _ in data]
    residuals = [y - p for (_, y), p in zip(data, predictions)]

    ss_res = sum(r ** 2 for r in residuals)
    ss_tot = sum((y - mean_y) ** 2 for _, y in data)

    r_squared = 1.0 - ss_res / ss_tot if ss_tot > 0 else 1.0
    rmse = math.sqrt(ss_res / n)
    mae = sum(abs(r) for r in residuals) / n

    return RegressionModel(
        intercept=intercept,
        slope=slope,
        r_squared=r_squared,
        rmse=rmse,
        mae=mae,
        observations=n,
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Predict business revenue using linear regression."
    )
    parser.add_argument(
        "--csv",
        help="Optional CSV containing marketing_spend and revenue columns.",
    )
    parser.add_argument(
        "--spend",
        type=float,
        default=15000.0,
        help="Marketing budget for revenue prediction.",
    )
    args = parser.parse_args()

    try:
        if not math.isfinite(args.spend) or args.spend < 0:
            raise ValueError("Marketing spend must be finite and non-negative.")

        if args.csv:
            data = load_csv(args.csv)
        else:
            data = [
                (1000, 12000),
                (2000, 18000),
                (3000, 22000),
                (4000, 28000),
                (5000, 31000),
                (6000, 39000),
                (7000, 42000),
                (8000, 48000),
                (9000, 52000),
                (10000, 57000),
            ]

        model = train_model(data)
        prediction = model.predict(args.spend)

        print("\nPREDICTIVE BUSINESS REGRESSION MODEL")
        print("-" * 45)
        print(f"Observations       : {model.observations}")
        print(f"Intercept          : {model.intercept:.4f}")
        print(f"Slope              : {model.slope:.4f}")
        print(f"R-squared          : {model.r_squared:.4f}")
        print(f"RMSE               : {model.rmse:.4f}")
        print(f"MAE                : {model.mae:.4f}")
        print(f"Marketing spend    : {args.spend:.2f}")
        print(f"Predicted revenue  : {prediction:.2f}")
        print("-" * 45)
        print("Model equation:")
        print(f"Revenue = {model.intercept:.4f} + "
              f"{model.slope:.4f} * Marketing Spend")

        if model.r_squared < 0.5:
            print("Warning: Model explains less than 50% of target variance.")

    except (ValueError, OSError, csv.Error) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
