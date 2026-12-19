# Day 115: Supply Chain Analytics

## Project overview
This project calculates inventory replenishment parameters from demand, supplier lead time, ordering cost, holding cost, and stock on hand. It demonstrates Economic Order Quantity (EOQ), safety stock, and reorder point.

## Business problem
Too much inventory ties up working capital and increases storage, insurance, damage, and obsolescence costs. Too little inventory risks production stoppages and lost sales. Supply chain analytics connects demand behavior and replenishment lead time to an explicit ordering rule.

## Learning objectives
1. Distinguish cycle stock, safety stock, and reorder point.
2. Calculate EOQ from annual demand and cost assumptions.
3. Calculate safety stock from demand variability and lead time.
4. Calculate reorder point and days of stock cover.
5. Identify when stock has reached the reorder trigger.

## Formulas
- EOQ = sqrt((2 * annual demand * order cost) / annual holding cost per unit).
- Safety stock = z * daily demand standard deviation * sqrt(lead time in days).
- Reorder point = average daily demand * lead time + safety stock.
- Days of stock cover = current stock / average daily demand.

The example uses z = 1.65 as an illustrative service factor. The relationship assumes independent daily demand variation and a fixed lead time.

## Demonstration data
| SKU | Annual demand | Avg. daily demand | Daily std. dev. | Lead days | Order cost | Holding cost/unit/year | Stock |
|---|---:|---:|---:|---:|---:|---:|---:|
| A | 12,000 | 40 | 12 | 7 | 500 | 20 | 350 |
| B | 6,000 | 20 | 8 | 14 | 500 | 25 | 200 |

All figures are synthetic. Costs use illustrative currency units.

## Files and run instructions
```bash
python day_115_supply_chain_analytics.py
node day_115_supply_chain_analytics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_115_supply_chain_analytics.cpp -o supply_chain
./supply_chain
javac Day115SupplyChainAnalytics.java
java Day115SupplyChainAnalytics
psql -d your_database -f day_115_supply_chain_analytics.sql
```

The five implementations use the same sample inputs and calculations. The SQL creates a table with range checks and returns a reorder recommendation.

## Interpretation
EOQ is a cost-balancing order quantity under the model assumptions. Safety stock provides a buffer for demand variation during replenishment lead time. Reorder point is the stock level at which an order should be reviewed or triggered. Days of cover is a useful companion measure, but open purchase orders, backorders, minimum order quantities, and warehouse constraints must be included in a real inventory position.

## Quality checks
- Confirm annual demand and holding cost use the same annual time basis.
- Use daily demand and lead time in the same day definition.
- Validate that holding cost is positive and lead time is greater than zero.
- Recalculate after supplier lead times or demand variability change.
- Avoid double-counting stock already on order.

## Exercises
1. Change the service factor from 1.65 to 1.28 and 2.05.
2. Add open purchase orders and backorders to calculate inventory position.
3. Add minimum order quantity and pack-size rounding.
4. Compare the EOQ policy with a fixed periodic-review policy.

## Limitations
The model assumes known average demand, stable demand variability, and fixed lead time. It does not handle intermittent demand, supplier capacity limits, quantity discounts, perishability, multi-echelon networks, or correlated disruptions. For production use, calibrate the service factor and validate the demand distribution.

## Key takeaway
An inventory rule is only as good as its demand data, lead-time measurement, service target, and operational definitions of available stock.
