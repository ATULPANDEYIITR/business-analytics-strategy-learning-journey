#!/usr/bin/env python3
"""
Day 108: Demand Forecasting
Estimate future product demand from historical observations using a transparent linear-trend forecast, then quantify in-sample forecast error.

Standard-library-only implementation. The comments explain the business logic,
assumptions, validation checks, calculations, and interpretation.
"""

import math


def main():
        # Historical monthly demand; the sequence is intentionally small and readable.
        demand = [120, 125, 130, 128, 136, 142, 145, 151, 149, 158, 164, 170]
        if len(demand) < 3 or any((not isinstance(v, (int, float)) or v < 0) for v in demand):
            raise ValueError("Demand must contain at least three non-negative numeric values.")
        n = len(demand)
        periods = list(range(1, n + 1))
        mean_t = sum(periods) / n
        mean_y = sum(demand) / n
        denominator = sum((t - mean_t) ** 2 for t in periods)
        if denominator == 0:
            raise ValueError("Historical periods must contain variation.")
        slope = sum((t - mean_t) * (y - mean_y) for t, y in zip(periods, demand)) / denominator
        intercept = mean_y - slope * mean_t
        fitted = [intercept + slope * t for t in periods]
        mae = sum(abs(actual - estimate) for actual, estimate in zip(demand, fitted)) / n
        mape = sum(abs(actual - estimate) / actual for actual, estimate in zip(demand, fitted) if actual != 0) / sum(1 for actual in demand if actual != 0) * 100
        print("DEMAND FORECASTING | Linear trend")
        print(f"Trend equation: demand = {intercept:.2f} + {slope:.2f} * period")
        print(f"MAE: {mae:.2f} units | MAPE: {mape:.2f}%")
        print("Forecast:")
        for t in range(n + 1, n + 4):
            print(f"  Month {t}: {max(0.0, intercept + slope * t):.2f} units")
    
if __name__ == "__main__":
    main()
