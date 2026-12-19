# Day 118: AI for Business Strategy

## Project overview
This project screens AI use cases using four business dimensions: business impact, implementation feasibility, data readiness, and risk. It distinguishes predictive AI from generative AI and includes deployment gates so a high score cannot override serious readiness or risk concerns.

## Business problem
Organizations often receive many AI proposals but have limited budgets, staff, data access, and governance capacity. Choosing projects only because a technology is popular can lead to wasted investment or harmful deployment. A common screening method helps compare opportunities and decide which should be explored first.

## Learning objectives
1. Identify a clear business problem before choosing an AI technique.
2. Distinguish predictive, generative, and optimization use cases.
3. Rate impact, feasibility, data readiness, and risk.
4. Calculate a transparent portfolio priority score.
5. Apply risk and data gates before recommending a pilot.
6. Describe the governance requirements for responsible deployment.

## Method and score
Ratings use a 1-to-5 scale. The illustrative weighted score is:

Priority score = 0.35 * impact + 0.25 * feasibility + 0.25 * data readiness - 0.15 * risk.

The gates are:
- Data readiness below 3 or risk at least 4: Pilot only / close control gaps.
- Otherwise, score at least 3.5: Prioritize a controlled pilot.
- Otherwise: Reassess the value case.

Weights and thresholds are example management choices. They must be agreed before scoring and should not be adjusted to force a preferred project to the top.

## Demonstration use cases
| Use case | Type | Impact | Feasibility | Data readiness | Risk |
|---|---|---:|---:|---:|---:|
| Predictive churn prevention | Predictive | 5 | 4 | 4 | 2 |
| Demand forecasting | Predictive | 4 | 4 | 5 | 2 |
| GenAI service assistant | Generative | 4 | 5 | 3 | 4 |
| Automated pricing | Predictive | 5 | 3 | 2 | 5 |

All ratings are fictional workshop scores. They are not a formal assessment of any vendor or organization.

## Predictive AI and generative AI
Predictive AI estimates a future value or class from patterns in data, such as churn risk or demand. Generative AI creates or transforms content, such as drafting a service response or summarizing documents. Optimization methods select actions under constraints. A business workflow may combine these methods, but the purpose, data, and controls should remain distinct.

## Files and run instructions
```bash
python day_118_ai_for_business_strategy.py
node day_118_ai_for_business_strategy.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_118_ai_for_business_strategy.cpp -o ai_strategy
./ai_strategy
javac Day118AIForBusinessStrategy.java
java Day118AIForBusinessStrategy
psql -d your_database -f day_118_ai_for_business_strategy.sql
```

## Responsible AI review
Before a pilot, document the business owner, affected users, data sources, lawful basis and permissions, security classification, model purpose, evaluation set, failure modes, human review, escalation path, logging, monitoring, rollback plan, and supplier dependencies. Check for unfair outcomes, leakage of confidential information, hallucinations, automation bias, and model drift. Use the minimum data needed and give people a route to challenge consequential decisions.

## Interpretation
A high portfolio score indicates a promising candidate for further investigation, not permission to deploy. The risk and data gates are deliberate: weak data or unresolved high risk should lead to a limited experiment or remediation plan. Estimate total cost of ownership, including data preparation, integration, monitoring, staff training, security, and ongoing review.

## Exercises
1. Add a use case for fraud detection or document processing.
2. Change the weights and explain how the ranking changes.
3. Write a one-page AI opportunity brief for the highest-ranked use case.
4. Add explicit privacy, explainability, and human-oversight checks.
5. Define measurable pilot success and stop conditions.

## Limitations
A weighted score compresses several judgments into one number and may hide disagreement or important non-compensable constraints. The model does not estimate ROI, implementation cost, legal obligations, or actual model performance. Use it as a structured discussion aid rather than an automated approval mechanism.

## Key takeaway
AI strategy starts with the business need and proceeds through evidence, readiness, risk controls, a measured pilot, and accountable deployment.
