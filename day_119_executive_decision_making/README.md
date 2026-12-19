# Day 119: Executive Decision-Making

## Project overview
Executive decision-making converts evidence and analysis into a clear choice, an accountable owner, a funding decision, and measurable follow-up. This project ranks strategic initiatives and applies explicit readiness and funding gates.

## Business problem
Leadership teams may have many competing projects. A score can help structure a discussion, but the highest score should not bypass weak evidence, insufficient delivery readiness, or a budget constraint. Executives need a concise view of strategic value, financial impact, confidence, urgency, and execution conditions.

## Learning objectives
1. Compare initiatives using agreed decision criteria.
2. Calculate a weighted priority score.
3. Apply non-negotiable readiness and funding gates.
4. Separate a recommendation from formal approval.
5. Translate a recommendation into owners, milestones, risks, and KPIs.

## Method
Ratings use a 1-to-5 scale. The weighted score is:
Priority = 0.30 * strategic fit + 0.25 * financial impact + 0.20 * evidence confidence + 0.15 * execution readiness + 0.10 * urgency.

Decision gates:
- Readiness below 3 or budget above 50 lakh: gated for readiness or funding.
- Otherwise, score at least 4.0: approve for execution planning.
- Otherwise, score at least 3.5: pilot or validate.
- Otherwise: defer or rework.

These weights, thresholds, and budget limits are illustrative. A real organization should approve them before scoring proposals.

## Demonstration initiatives
| Initiative | Fit | Impact | Confidence | Readiness | Urgency | Budget (INR lakh) |
|---|---:|---:|---:|---:|---:|---:|
| Regional distribution expansion | 5 | 5 | 3 | 3 | 4 | 70 |
| Procurement workflow automation | 4 | 4 | 4 | 5 | 4 | 35 |
| New product tier | 4 | 5 | 3 | 2 | 3 | 55 |
| Customer retention program | 5 | 4 | 4 | 4 | 5 | 25 |

## Files and run instructions
```bash
python day_119_executive_decision_making.py
node day_119_executive_decision_making.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_119_executive_decision_making.cpp -o executive_decisions
./executive_decisions
javac Day119ExecutiveDecisionMaking.java
java Day119ExecutiveDecisionMaking
psql -d your_database -f day_119_executive_decision_making.sql
```

## Executive recommendation memo
A recommendation should fit on one page and contain:
1. Decision requested and deadline.
2. Business problem and strategic objective.
3. Evidence, data period, and assumptions.
4. Options considered and why alternatives were not selected.
5. Expected benefit, cost, funding source, and sensitivity.
6. Key risks, mitigations, and approval conditions.
7. Accountable executive, delivery owner, milestones, and dependencies.
8. Success measures, review dates, and stop conditions.

## Interpretation
The score ranks proposals under the chosen criteria. The gates expose cases where more funding or stronger readiness is required. Before approval, verify the business case, capacity, procurement route, legal obligations, cyber and privacy risks, change impact, and dependencies. A high-ranked initiative can still be declined for a valid reason; record that reason.

## Quality checks
- Rate all initiatives using the same definitions.
- Keep supporting evidence beside each rating.
- Show the budget period and currency.
- Avoid double-counting benefits across proposals.
- Record dissenting views, conflicts of interest, and approval conditions.
- Revisit scores when material assumptions change.

## Exercises
1. Add a named accountable executive and expected delivery quarter.
2. Add expected annual benefit and payback period.
3. Conduct a sensitivity test on the weights.
4. Write a one-page decision memo for the highest-ranked eligible initiative.
5. Define measurable 90-day success criteria and a stop condition.

## Limitations
Weighted scoring can hide trade-offs and can make subjective ratings look more precise than they are. It does not replace due diligence, financial appraisal, legal review, or formal governance. Readiness and funding gates are simplified and should be expanded for large or irreversible decisions.

## Key takeaway
An executive recommendation is complete only when the choice, evidence, funding, owner, risk controls, timeline, and measures of success are explicit.
