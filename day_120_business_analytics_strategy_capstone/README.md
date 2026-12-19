# Day 120: Business Analytics & Strategy Capstone

## 1. Project overview
This capstone applies the full business analytics cycle to a fictional product business. It starts with historical demand and customer data, calculates a short-term demand estimate, measures product economics, checks inventory against a replenishment trigger, quantifies customer churn, and translates the results into management actions.

The solution contains six files: Python, JavaScript, C++17, Java 17, PostgreSQL, and this guide. The five implementations are independent and use the same demonstration inputs and decision rules.

## 2. Business problem
Management needs to decide which products to replenish, where margins need review, and where customer retention requires attention. Sales, finance, inventory, and customer metrics are often stored in separate systems. The capstone combines these signals into one comparable product-level view and a portfolio summary.

## 3. Business questions
1. What is the near-term demand estimate for each product?
2. What revenue and gross profit could that demand generate at current prices and unit costs?
3. Does stock on hand fall below a planning reorder point?
4. Which products have a customer churn rate above the review threshold?
5. What actions should be considered first, and what evidence must be checked before execution?

## 4. Learning objectives
By completing this capstone, you should be able to:
- Define a business problem and turn it into measurable questions.
- Validate and combine product, demand, inventory, and customer data.
- Calculate a simple demand forecast from recent history.
- Calculate revenue, gross profit, and gross margin.
- Estimate inventory coverage and a reorder planning signal.
- Calculate customer churn rate using a consistent denominator.
- Apply transparent decision rules and write an executive recommendation.
- Explain limitations, risks, and the data needed before execution.

## 5. Dataset and data dictionary
| Field | Meaning |
|---|---|
| SKU | Product identifier. |
| Demand month 1–3 | Units sold or required in each of the previous three months. |
| Selling price | Current selling price per unit. |
| Unit cost | Current direct cost per unit. |
| Stock on hand | Available physical inventory. |
| Lead time days | Typical supplier replenishment time in days. |
| Active customers | Customers who remained active in the stated measurement window. |
| Churned customers | Customers who left during the same measurement window. |

Synthetic demonstration data:

| SKU | Demand (three months) | Price | Unit cost | Stock | Lead days | Active | Churned |
|---|---|---:|---:|---:|---:|---:|---:|
| Alpha | 100, 110, 120 | 50 | 30 | 260 | 10 | 800 | 40 |
| Beta | 80, 75, 90 | 80 | 52 | 130 | 14 | 500 | 30 |
| Gamma | 40, 45, 44 | 120 | 90 | 10 | 8 | 300 | 18 |

All values are fictional and are not actual data from a company or customer system.

## 6. Analytical method and formulas

### 6.1 Demand estimate
Forecast units = (month 1 demand + month 2 demand + month 3 demand) / 3.

This three-period average is intentionally simple. It assumes recent demand is a reasonable baseline and does not separately estimate trend or seasonality.

### 6.2 Product economics
- Forecast revenue = forecast units * selling price.
- Forecast gross profit = forecast units * (selling price - unit cost).
- Gross margin = gross profit / forecast revenue * 100.

Gross margin is weighted by revenue for the portfolio summary. It is not the unweighted average of product margins.

### 6.3 Inventory planning signal
- Forecast daily demand = forecast units / 30.
- Planning reorder point = forecast daily demand * supplier lead time * 1.20.
- Stock cover days = stock on hand / forecast daily demand.

The 20% buffer is an illustrative planning assumption. It is not a statistically derived safety stock or service-level guarantee. A live inventory position must account for open purchase orders, reservations, backorders, minimum order quantities, and actual supplier variability.

### 6.4 Customer churn
Churn rate = churned customers / (active customers + churned customers) * 100.

Active and churned counts must refer to the same cohort, period, and population definition. Do not combine monthly churn counts with a different active-customer snapshot.

### 6.5 Management action rules
The demonstration applies rules in this order:
1. If stock on hand is at or below the planning reorder point, return **REORDER REVIEW**.
2. Else, if gross margin is below 25%, return **MARGIN REVIEW**.
3. Else, if churn rate is above 5%, return **RETENTION REVIEW**.
4. Otherwise, return **MONITOR**.

The order matters because an item may meet more than one condition. A production policy should assign owners and allow multiple simultaneous actions when required.

## 7. End-to-end workflow
1. **Define:** identify the product, inventory, margin, and retention decisions.
2. **Collect:** assemble the three-month demand history and current product/customer snapshot.
3. **Validate:** check units, non-negative values, price, lead time, and customer denominator.
4. **Analyze:** calculate demand, revenue, gross profit, stock cover, reorder signal, and churn.
5. **Interpret:** identify the largest product-level exception and portfolio-level pattern.
6. **Recommend:** assign a review action, owner, evidence requirement, and deadline.
7. **Monitor:** compare forecast with actual demand and track whether interventions improve margin, availability, and retention.

## 8. Files and run instructions

| File | Purpose |
|---|---|
| `day_120_business_analytics_strategy_capstone.py` | Python end-to-end calculations and validations. |
| `day_120_business_analytics_strategy_capstone.js` | Node.js implementation. |
| `day_120_business_analytics_strategy_capstone.cpp` | C++17 implementation. |
| `day_120_business_analytics_strategy_capstone.java` | Java 17 implementation. |
| `day_120_business_analytics_strategy_capstone.sql` | PostgreSQL tables, constraints, product analysis, and portfolio summary. |
| `README.md` | Business case, formulas, interpretation, and exercises. |

Run Python:

```bash
python day_120_business_analytics_strategy_capstone.py
```

Run JavaScript:

```bash
node day_120_business_analytics_strategy_capstone.js
```

Compile and run C++17:

```bash
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_120_business_analytics_strategy_capstone.cpp -o capstone
./capstone
```

Compile and run Java 17:

```bash
javac Day120BusinessAnalyticsStrategyCapstone.java
java Day120BusinessAnalyticsStrategyCapstone
```

Run PostgreSQL:

```bash
psql -d your_database -f day_120_business_analytics_strategy_capstone.sql
```

The SQL file drops and recreates its demonstration table. Review those statements before running against a database that contains data you need to retain.

## 9. Executive interpretation

The program presents product-level operating signals and aggregate portfolio KPIs. In the synthetic dataset:
- Gamma is flagged for reorder review because available stock is below the planning reorder point.
- Beta and Gamma have churn rates above the 5% review threshold, so they warrant retention investigation when the reorder priority is addressed.
- Alpha remains in the monitor category under the stated rules.

These are rule-based flags, not final instructions to purchase stock, change pricing, or contact customers. Validate real orders, inventory position, supplier lead times, margin definitions, and cohort dates first.

A concise executive recommendation should state the business issue, evidence, proposed action, estimated cost and benefit, responsible owner, timeline, risks, success metric, and review date.

## 10. Data quality, governance, and controls
- Reconcile sales demand with returns, cancellations, and stockout periods.
- Ensure price and unit cost use the same currency and product unit.
- Confirm whether unit cost includes freight, duties, packaging, and overhead.
- Distinguish physical stock from available-to-promise inventory.
- Use supplier lead-time observations rather than an assumed fixed value.
- Define churn consistently and avoid exposing unnecessary customer information.
- Retain source timestamps, data owners, and refresh status.
- Keep human approval for purchasing, pricing, and customer interventions.

## 11. Practical exercises
1. Replace the simple average with a trend or seasonal forecast and compare forecast error.
2. Add open purchase orders and backorders to calculate inventory position.
3. Add holding cost, order cost, and a service target to calculate EOQ and safety stock.
4. Add contribution margin, returns, discounts, and product-level fixed costs.
5. Segment churn by tenure or acquisition channel using privacy-safe aggregated data.
6. Add a budget constraint and rank which actions should be funded first.
7. Write a one-page executive memo based on your revised results.

## 12. Limitations
This is a small, static demonstration rather than a production planning system. It does not include seasonality, price elasticity, stockout-censored demand, supplier uncertainty, warehouse capacity, working capital, customer lifetime value, or causal evaluation of retention campaigns. The rule thresholds and 20% buffer are teaching assumptions. Validate the method on time-ordered data and involve the relevant business owners before acting.

## 13. Final learning outcome
The capstone demonstrates the complete chain from data to action: define the business question, validate evidence, calculate relevant metrics, identify a decision, explain the assumptions, assign ownership, and measure the result. Analytics creates business value when its output changes a decision in a controlled and measurable way.
