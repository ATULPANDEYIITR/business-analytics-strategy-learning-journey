-- Day 115: Supply Chain Analytics
-- EOQ, safety stock, reorder point, and days of stock cover.
BEGIN;
DROP TABLE IF EXISTS inventory_policy;
CREATE TABLE inventory_policy(
 sku TEXT PRIMARY KEY,
 annual_demand NUMERIC(14,2) NOT NULL CHECK(annual_demand>=0),
 average_daily_demand NUMERIC(12,2) NOT NULL CHECK(average_daily_demand>=0),
 daily_demand_stddev NUMERIC(12,2) NOT NULL CHECK(daily_demand_stddev>=0),
 lead_time_days INTEGER NOT NULL CHECK(lead_time_days>0),
 order_cost NUMERIC(12,2) NOT NULL CHECK(order_cost>=0),
 annual_holding_cost_per_unit NUMERIC(12,2) NOT NULL CHECK(annual_holding_cost_per_unit>0),
 current_stock NUMERIC(14,2) NOT NULL CHECK(current_stock>=0)
);
INSERT INTO inventory_policy VALUES
('A',12000,40,12,7,500,20,350),('B',6000,20,8,14,500,25,200);
WITH policy AS(
 SELECT *,SQRT(2*annual_demand*order_cost/annual_holding_cost_per_unit) AS eoq_units,
        1.65*daily_demand_stddev*SQRT(lead_time_days) AS safety_stock
 FROM inventory_policy
)
SELECT sku,ROUND(eoq_units,1) AS eoq_units,ROUND(safety_stock,1) AS safety_stock,
 ROUND(average_daily_demand*lead_time_days+safety_stock,1) AS reorder_point,
 ROUND(current_stock/NULLIF(average_daily_demand,0),1) AS days_of_stock,
 CASE WHEN current_stock<=average_daily_demand*lead_time_days+safety_stock
      THEN 'ORDER / REVIEW' ELSE 'STOCK ABOVE REORDER POINT' END AS action
FROM policy ORDER BY sku;
COMMIT;