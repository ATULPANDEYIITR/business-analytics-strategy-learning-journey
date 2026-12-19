# Day 108: Demand Forecasting

## 1. Project overview

Estimate future product demand from historical observations using a transparent linear-trend forecast, then quantify in-sample forecast error.

This lesson turns the topic into a small, reproducible business-analysis exercise. It contains six independent files: Python 3, JavaScript for Node.js, C++17, Java 17, PostgreSQL SQL, and this guide. Each program is self-contained and uses demonstration data embedded in the source.

## 2. Business problem

A business must decide how much inventory, staffing, and production capacity to prepare for future periods. Ordering too much ties up cash and increases storage or obsolescence costs. Ordering too little creates stockouts and lost sales. Historical demand is useful, but it must be converted into an explicit forecast and checked for error.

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

Let t be the period number and y the observed demand. Fit a straight-line trend y-hat = a + b*t, where b = sum((t-mean(t))*(y-mean(y))) / sum((t-mean(t))^2), and a = mean(y) - b*mean(t). Forecast future periods by substituting their t values. Evaluate the historical fit with MAE = mean(|y-y-hat|) and MAPE = mean(|y-y-hat|/y)*100. MAPE is only calculated where actual demand is non-zero. A linear trend is deliberately simple; it does not automatically model seasonality, promotions, stockouts, or sudden market changes.

The implementation keeps the formula visible in code so that assumptions can be reviewed and changed. Where the method uses a forecast, score, ranking, or recommendation, the result is a decision-support estimate rather than a guarantee.

## 5. Demonstration data

Twelve monthly demand observations are used: 120, 125, 130, 128, 136, 142, 145, 151, 149, 158, 164, and 170 units. Periods 1–12 represent consecutive months. The program forecasts periods 13–15.

All values are synthetic and are provided only to demonstrate the method. They are not taken from a real company, customer, supplier, market, or operational system. Monetary values are illustrative currency units unless otherwise stated.

## 6. Implementation guide

| File | Purpose |
|---|---|
| `day_108_demand_forecasting.py` | Python implementation with validation and explanatory comments. |
| `day_108_demand_forecasting.js` | Independent Node.js implementation of the same analysis. |
| `day_108_demand_forecasting.cpp` | C++17 implementation using standard library containers and calculations. |
| `day_108_demand_forecasting.java` | Java 17 implementation using standard library types. |
| `day_108_demand_forecasting.sql` | PostgreSQL schema, sample data, calculations, and result queries. |
| `README.md` | Business context, method, run instructions, interpretation, and exercises. |

## 7. How to run

### Python 3

```bash
python day_108_demand_forecasting.py
```

### JavaScript (Node.js)

```bash
node day_108_demand_forecasting.js
```

### C++17

```bash
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_108_demand_forecasting.cpp -o day_108_demand_forecasting
./day_108_demand_forecasting
```

### Java 17

```bash
javac Day108DemandForecasting.java
java Day108DemandForecasting
```

### PostgreSQL

Run the SQL file in a PostgreSQL 14+ session:

```bash
psql -d your_database -f day_108_demand_forecasting.sql
```

The SQL script creates demonstration objects and runs the analysis. Review its DROP statements before executing it in a database containing work you need to retain.

## 8. How to interpret the output

Read the forecast as a baseline estimate of the direction and level of demand. Compare it with inventory on hand, supplier lead time, minimum order quantity, storage limits, and the cost of a stockout. Review MAE in units and MAPE as a relative error measure. A low historical error does not prove that the next period will behave similarly.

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

A straight-line trend can mislead when demand is seasonal, intermittent, constrained by stock availability, affected by price changes, or exposed to structural breaks. This demonstration does not include prediction intervals or external drivers. Production use should compare several methods using time-ordered validation and monitor forecast bias.

The result is only as reliable as the inputs, definitions, assumptions, and execution process. For high-impact decisions, document data lineage, obtain domain review, test alternative assumptions, and monitor outcomes after implementation.

## 12. Key takeaway

A forecast is useful only when its horizon, error, assumptions, and operational decision are all visible.
