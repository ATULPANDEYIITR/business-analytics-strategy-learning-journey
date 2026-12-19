-- Day 120: Business Analytics & Strategy Capstone
-- Integrates demand, unit economics, inventory signals, and customer churn.
BEGIN;
DROP TABLE IF EXISTS capstone_product_snapshot;
CREATE TABLE capstone_product_snapshot(
 sku TEXT PRIMARY KEY,
 demand_month_1 NUMERIC(12,2) NOT NULL CHECK(demand_month_1>=0),
 demand_month_2 NUMERIC(12,2) NOT NULL CHECK(demand_month_2>=0),
 demand_month_3 NUMERIC(12,2) NOT NULL CHECK(demand_month_3>=0),
 selling_price NUMERIC(12,2) NOT NULL CHECK(selling_price>0),
 unit_cost NUMERIC(12,2) NOT NULL CHECK(unit_cost>=0),
 stock_on_hand NUMERIC(14,2) NOT NULL CHECK(stock_on_hand>=0),
 lead_time_days INTEGER NOT NULL CHECK(lead_time_days>0),
 active_customers INTEGER NOT NULL CHECK(active_customers>=0),
 churned_customers INTEGER NOT NULL CHECK(churned_customers>=0),
 CHECK(active_customers+churned_customers>0)
);
INSERT INTO capstone_product_snapshot VALUES
('Alpha',100,110,120,50,30,260,10,800,40),
('Beta',80,75,90,80,52,130,14,500,30),
('Gamma',40,45,44,120,90,10,8,300,18);

WITH forecast AS(
 SELECT *, (demand_month_1+demand_month_2+demand_month_3)/3.0 AS forecast_units
 FROM capstone_product_snapshot
), economics AS(
 SELECT *,
  forecast_units*selling_price AS forecast_revenue,
  forecast_units*(selling_price-unit_cost) AS forecast_gross_profit,
  forecast_units/30.0 AS forecast_daily_demand,
  churned_customers::numeric/(active_customers+churned_customers)*100 AS churn_rate_pct
 FROM forecast
), signals AS(
 SELECT *,
  forecast_gross_profit/NULLIF(forecast_revenue,0)*100 AS gross_margin_pct,
  forecast_daily_demand*lead_time_days*1.20 AS planning_reorder_point,
  stock_on_hand/NULLIF(forecast_daily_demand,0) AS stock_cover_days
 FROM economics
)
SELECT sku,ROUND(forecast_units,1) AS forecast_units,
 ROUND(forecast_revenue,2) AS forecast_revenue,
 ROUND(forecast_gross_profit,2) AS gross_profit,
 ROUND(gross_margin_pct,2) AS gross_margin_pct,
 ROUND(planning_reorder_point,1) AS planning_reorder_point,
 ROUND(stock_cover_days,1) AS stock_cover_days,
 ROUND(churn_rate_pct,2) AS churn_rate_pct,
 CASE WHEN stock_on_hand<=planning_reorder_point THEN 'REORDER REVIEW'
      WHEN gross_margin_pct<25 THEN 'MARGIN REVIEW'
      WHEN churn_rate_pct>5 THEN 'RETENTION REVIEW'
      ELSE 'MONITOR' END AS recommended_action
FROM signals ORDER BY sku;

-- Portfolio-level indicators. Gross margin is weighted by forecast revenue.
WITH totals AS(
 SELECT SUM(forecast_units) AS forecast_demand,
        SUM(forecast_revenue) AS forecast_revenue,
        SUM(forecast_gross_profit) AS forecast_gross_profit,
        SUM(active_customers) AS active_customers,
        SUM(churned_customers) AS churned_customers
 FROM(
  SELECT (demand_month_1+demand_month_2+demand_month_3)/3.0 AS forecast_units,
         ((demand_month_1+demand_month_2+demand_month_3)/3.0)*selling_price AS forecast_revenue,
         ((demand_month_1+demand_month_2+demand_month_3)/3.0)*(selling_price-unit_cost) AS forecast_gross_profit,
         active_customers,churned_customers
  FROM capstone_product_snapshot
 ) x
)
SELECT ROUND(forecast_demand,1) AS forecast_demand,
 ROUND(forecast_revenue,2) AS forecast_revenue,
 ROUND(forecast_gross_profit,2) AS gross_profit,
 ROUND(forecast_gross_profit/NULLIF(forecast_revenue,0)*100,2) AS weighted_gross_margin_pct,
 ROUND(churned_customers::numeric/NULLIF(active_customers+churned_customers,0)*100,2) AS portfolio_churn_rate_pct
FROM totals;
COMMIT;