# Day 113: Risk Analytics

## Project overview
This project converts a qualitative risk register into a consistent numerical view of inherent exposure and the amount that remains after existing controls are considered.

## Business problem
Risk lists are often difficult to compare because one risk may be described in operational terms, another in financial terms, and a third in compliance terms. A common scoring method gives managers a first-pass basis for prioritization and control review.

## Learning objectives
1. Define a risk event, likelihood, impact, control, and owner.
2. Distinguish inherent risk from residual risk.
3. Calculate a simple expected-loss estimate.
4. Rank risks using residual exposure.
5. Explain what the score does not capture.

## Method and formulas
Likelihood is captured on an illustrative 1-to-5 scale. For this exercise, probability proxy = likelihood score / 5.
- Inherent expected loss = probability proxy * financial impact.
- Residual expected loss = inherent expected loss * (1 - control effectiveness).
- Control effectiveness must be between 0 and 1.
The scale conversion is only for teaching and must not be treated as calibrated event frequency.

## Demonstration risk register
| Risk | Likelihood (1–5) | Impact | Control effectiveness |
|---|---:|---:|---:|
| Cyber incident | 4 | 500,000 | 40% |
| Supplier disruption | 3 | 300,000 | 50% |
| Demand shock | 2 | 250,000 | 20% |
| Compliance failure | 2 | 600,000 | 30% |

Values are synthetic and expressed in illustrative currency units.

## Files
- `day_113_risk_analytics.py`: validates scores and ranks residual expected loss.
- `day_113_risk_analytics.js`: Node.js implementation.
- `day_113_risk_analytics.cpp`: C++17 implementation.
- `day_113_risk_analytics.java`: Java 17 implementation.
- `day_113_risk_analytics.sql`: risk register schema, constraints, ownership, and ranking query.
- `README.md`: method, interpretation, controls, and practice.

## Run commands
```bash
python day_113_risk_analytics.py
node day_113_risk_analytics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_113_risk_analytics.cpp -o risk_analytics
./risk_analytics
javac Day113RiskAnalytics.java
java Day113RiskAnalytics
psql -d your_database -f day_113_risk_analytics.sql
```

## Interpretation
Residual expected loss provides a first-pass priority order. Review the underlying likelihood and impact estimates, confirm whether controls actually operate, and agree on treatment with the risk owner. A high-impact but rare risk may still need immediate attention because expected value alone can understate catastrophic consequences.

## Quality checks and safeguards
- Keep risk definitions specific enough to identify an event and consequence.
- Document the source and date of likelihood and impact assessments.
- Require evidence before assigning high control effectiveness.
- Do not compare amounts that use different currency or time horizons.
- Keep legal, safety, reputation, and service consequences visible beside financial scores.

## Exercises
1. Add a risk owner and mitigation action for each record.
2. Change control effectiveness and observe the residual exposure.
3. Add an unlikely but very high-impact event and discuss whether the ranking is appropriate.
4. Replace the illustrative likelihood mapping with an evidence-based frequency estimate.

## Limitations
This simplified expected-loss score does not model uncertainty ranges, correlations, event sequences, recovery time, reputational harm, or risk appetite. A real enterprise risk process requires accountable owners, verified controls, escalation rules, and periodic reassessment.

## Key takeaway
Risk analytics supports prioritization, but the quality of risk definitions, evidence, control testing, and management judgment matters more than the arithmetic alone.
