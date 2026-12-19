#!/usr/bin/env python3
"""Day 110: Decision Analytics. Expected value and risk comparison."""
import math

def main():
    # Probabilities express current beliefs about three mutually exclusive states.
    probabilities = [0.25, 0.50, 0.25]  # recession, stable, growth
    alternatives = {
        "Conservative": [80, 100, 110],
        "Balanced": [20, 110, 170],
        "Aggressive": [-80, 120, 260],
    }
    if any(not math.isfinite(p) or p < 0 for p in probabilities) or not math.isclose(sum(probabilities), 1.0, abs_tol=1e-9):
        raise ValueError("Probabilities must be finite, non-negative, and sum to one.")
    risk_aversion = 0.25  # illustrative preference coefficient, not a universal constant
    results = []
    for name, payoffs in alternatives.items():
        if len(payoffs) != len(probabilities):
            raise ValueError(f"Payoff/state count mismatch for {name}.")
        emv = sum(p * value for p, value in zip(probabilities, payoffs))
        variance = sum(p * (value - emv) ** 2 for p, value in zip(probabilities, payoffs))
        sd = math.sqrt(variance)
        results.append((name, emv, sd, emv - risk_aversion * sd))
    print("DECISION ANALYTICS | Expected payoff comparison")
    for name, emv, sd, adjusted in results:
        print(f"{name:12s} EMV={emv:7.2f} | SD={sd:7.2f} | risk-adjusted={adjusted:7.2f}")
    print("Preferred under the stated risk preference:", max(results, key=lambda r: r[3])[0])

if __name__ == "__main__":
    main()
