# Day 109: Prescriptive Analytics

## 1. Project overview

Turn analytical estimates into an action recommendation by finding the most profitable feasible product mix under labor, material, and demand constraints.

This lesson turns the topic into a small, reproducible business-analysis exercise. It contains six independent files: Python 3, JavaScript for Node.js, C++17, Java 17, PostgreSQL SQL, and this guide. Each program is self-contained and uses demonstration data embedded in the source.

## 2. Business problem

A production manager knows the contribution earned by each product and the resources available for the planning period. The manager must choose quantities, not merely predict demand. A plan with the highest theoretical profit may be impossible if it exceeds labor or material capacity, so the recommendation must respect every stated constraint.

The analytical output is intended to support a decision, not replace business ownership. The person responsible for the decision should check the data, assumptions, operating constraints, and consequences before acting.

## 3. Learning objectives

By completing this day, you should be able to:

1. Explain the business question and the decision that the analysis supports.
2. Identify the input variables, units, constraints, and expected output.
3. Apply the calculation method described below.
4. Validate inputs and handle zero, negative, missing, or out-of-range values.
5. Interpret the result in business language and explain its limitations.
6. Reproduce the same core analysis in five technologies.

## 4. Analytical method and formulas

For product A quantity x and product B quantity y, maximize contribution = 40x + 30y. Respect 2x + y <= 100 labor hours, 3x + 2y <= 140 material units, 0 <= x <= 50 demand units, and 0 <= y <= 70 demand units. The example uses integer quantities and exhaustive enumeration, which is exact for this small decision space. Larger problems may require linear or mixed-integer optimization software.

The implementation keeps the formula visible in code so that assumptions can be reviewed and changed. Where the method uses a forecast, score, ranking, or recommendation, the result is a decision-support estimate rather than a guarantee.

## 5. Demonstration data

Product A earns 40 contribution units, uses 2 labor hours and 3 material units, and has demand capped at 50. Product B earns 30 contribution units, uses 1 labor hour and 2 material units, and has demand capped at 70. Available capacity is 100 labor hours and 140 material units.

All values are synthetic and are provided only to demonstrate the method. They are not taken from a real company, customer, supplier, market, or operational system. Monetary values are illustrative currency units unless otherwise stated.

## 6. Implementation guide

| File | Purpose |
|---|---|
| `day_109_prescriptive_analytics.py` | Python implementation with validation and explanatory comments. |
| `day_109_prescriptive_analytics.js` | Independent Node.js implementation of the same analysis. |
| `day_109_prescriptive_analytics.cpp` | C++17 implementation using standard library containers and calculations. |
| `day_109_prescriptive_analytics.java` | Java 17 implementation using standard library types. |
| `day_109_prescriptive_analytics.sql` | PostgreSQL schema, sample data, calculations, and result queries. |
| `README.md` | Business context, method, run instructions, interpretation, and exercises. |

## 7. How to run

### Python 3

```bash
python day_109_prescriptive_analytics.py
```

### JavaScript (Node.js)

```bash
node day_109_prescriptive_analytics.js
```

### C++17

```bash
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_109_prescriptive_analytics.cpp -o day_109_prescriptive_analytics
./day_109_prescriptive_analytics
```

### Java 17

```bash
javac Day109PrescriptiveAnalytics.java
java Day109PrescriptiveAnalytics
```

### PostgreSQL

Run the SQL file in a PostgreSQL 14+ session:

```bash
psql -d your_database -f day_109_prescriptive_analytics.sql
```

The SQL script creates demonstration objects and runs the analysis. Review its DROP statements before executing it in a database containing work you need to retain.

## 8. How to interpret the output

The optimal combination is the feasible quantity pair with the largest total contribution. Inspect which constraint is binding and whether a resource has unused capacity. The answer depends on the contribution estimates, demand limits, and resource availability; changing any of these may change the product mix.

A useful business explanation should state the result, the most important driver, the assumption behind it, the action being considered, and the metric that will show whether the action worked.

## 9. Data quality and safeguards

- Check units and time periods before comparing values.
- Reject invalid numeric values and impossible ranges rather than silently correcting them.
- Keep source data, assumptions, and calculated outputs distinguishable.
- Recalculate results when assumptions or operating conditions change.
- Use a holdout period, independent review, or real operating evidence before adopting material decisions.
- Do not treat synthetic examples as validated business forecasts or policy.

## 10. Practical exercises

1. Replace the demonstration data with a small dataset from a business case you understand.
2. Change one assumption at a time and record how the output changes.
3. Add at least one boundary test and one invalid-input test.
4. Explain the result to a non-technical manager in five sentences.
5. Compare the outputs from all five programming/database implementations.

## 11. Limitations

Exhaustive enumeration is easy to verify for two products and small integer ranges, but it scales poorly as the number of products and decision variables grow. The example omits setup costs, minimum batch sizes, overtime, uncertainty, product precedence, and workforce skill constraints. A real model must include all binding operational rules.

The result is only as reliable as the inputs, definitions, assumptions, and execution process. For high-impact decisions, document data lineage, obtain domain review, test alternative assumptions, and monitor outcomes after implementation.

## 12. Key takeaway

Prescriptive analytics compares possible actions and selects the best one that remains feasible under business constraints.
