# Day 110: Decision Analytics

## 1. Project overview
Compare business alternatives under uncertain market conditions using scenario probabilities, expected monetary value, and outcome variability.

This lesson demonstrates how to compare alternatives before the future state is known. Five independent implementations calculate the same expected-value and risk measures.

## 2. Business problem
A business may need to choose a conservative, balanced, or aggressive investment, capacity, or market-entry plan. Each option can perform differently under recession, stable demand, or growth. Selecting only the highest upside ignores the possibility of loss.

## 3. Learning objectives
1. Define alternatives and mutually exclusive future states.
2. Assign probabilities that are non-negative and sum to one.
3. Calculate expected monetary value (EMV).
4. Quantify outcome variability with standard deviation.
5. Explain how a risk preference changes a recommendation.
6. Document what evidence could change the decision.

## 4. Method and formulas
For alternative j:
- EMV(j) = sum over states i of probability(i) multiplied by payoff(j,i).
- Variance(j) = sum of probability(i) multiplied by (payoff(j,i) - EMV(j)) squared.
- SD(j) = square root of variance(j).
- Illustrative risk-adjusted score = EMV(j) - 0.25 * SD(j).

EMV is an average over the stated probability model. It is not a promised or guaranteed payoff. The 0.25 coefficient represents an example risk preference and must be reviewed with decision owners.

## 5. Demonstration data
| Alternative | Recession (25%) | Stable (50%) | Growth (25%) |
|---|---:|---:|---:|
| Conservative | 80 | 100 | 110 |
| Balanced | 20 | 110 | 170 |
| Aggressive | -80 | 120 | 260 |

Payoffs are synthetic thousands of currency units. They are not company forecasts.

## 6. Files and implementation
| File | Purpose |
|---|---|
| `day_110_decision_analytics.py` | Validates probabilities and calculates EMV, SD, and adjusted score. |
| `day_110_decision_analytics.js` | Node.js implementation of the same calculations. |
| `day_110_decision_analytics.cpp` | C++17 implementation. |
| `day_110_decision_analytics.java` | Java 17 implementation. |
| `day_110_decision_analytics.sql` | Relational scenario and payoff tables plus analytical query. |
| `README.md` | Business explanation, run guide, and exercises. |

## 7. Run instructions
```bash
python day_110_decision_analytics.py
node day_110_decision_analytics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_110_decision_analytics.cpp -o decision_analytics
./decision_analytics
javac Day110DecisionAnalytics.java
java Day110DecisionAnalytics
psql -d your_database -f day_110_decision_analytics.sql
```

## 8. Interpretation and decision use
Compare EMV and SD together. A risk-neutral owner may prefer the highest EMV. A risk-sensitive owner may prefer a lower average return with less variability. The decision should also account for cash limits, regulatory requirements, strategic fit, downside survival, and the ability to reverse the choice.

## 9. Quality checks
- Ensure every alternative has one payoff for every state.
- Ensure probabilities sum to one and refer to comparable states.
- Keep the payoff period and currency unit consistent.
- Test negative outcomes and alternatives with identical payoffs.
- Record the source and owner for every probability and payoff estimate.

## 10. Exercises
1. Change the probability of recession and recalculate the preferred alternative.
2. Test risk-aversion coefficients of 0, 0.1, 0.25, and 0.5.
3. Add a new alternative and a new scenario.
4. Explain why the top EMV alternative may not be appropriate for a cash-constrained business.

## 11. Limitations
The model depends on the scenario set and the quality of the assigned probabilities. It omits multi-period discounting, correlated uncertainties, risk capacity, and non-financial impacts. A real investment decision should include sensitivity analysis, scenario review, legal and operational constraints, and documented approval.

## 12. Key takeaway
Decision analytics makes uncertainty and risk preferences explicit, allowing decision-makers to explain not only what they selected but why the alternative fits the stated objectives and constraints.
