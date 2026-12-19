-- Day 112: Sensitivity Analysis
BEGIN;
DROP TABLE IF EXISTS business_baseline;
CREATE TABLE business_baseline(
 volume NUMERIC(14,2) NOT NULL CHECK(volume>=0),
 selling_price NUMERIC(14,2) NOT NULL CHECK(selling_price>=0),
 variable_cost NUMERIC(14,2) NOT NULL CHECK(variable_cost>=0),
 fixed_cost NUMERIC(14,2) NOT NULL CHECK(fixed_cost>=0)
);
INSERT INTO business_baseline VALUES(1000,100,58,22000);
WITH drivers AS (
 SELECT unnest(ARRAY['volume','selling_price','variable_cost','fixed_cost']) AS driver
), factors AS (
 SELECT unnest(ARRAY[0.90,1.00,1.10]::numeric[]) AS factor
), cases AS (
 SELECT d.driver,f.factor,
  CASE WHEN d.driver='volume' THEN b.volume*f.factor ELSE b.volume END AS v,
  CASE WHEN d.driver='selling_price' THEN b.selling_price*f.factor ELSE b.selling_price END AS p,
  CASE WHEN d.driver='variable_cost' THEN b.variable_cost*f.factor ELSE b.variable_cost END AS c,
  CASE WHEN d.driver='fixed_cost' THEN b.fixed_cost*f.factor ELSE b.fixed_cost END AS fc
 FROM business_baseline b CROSS JOIN drivers d CROSS JOIN factors f
), profit_cases AS (
 SELECT driver,factor,v*(p-c)-fc AS operating_profit FROM cases
), sensitivity_summary AS (
 SELECT driver,
  MAX(operating_profit) FILTER(WHERE factor=0.90) AS low_profit,
  MAX(operating_profit) FILTER(WHERE factor=1.00) AS base_profit,
  MAX(operating_profit) FILTER(WHERE factor=1.10) AS high_profit
 FROM profit_cases GROUP BY driver
)
SELECT driver,low_profit,base_profit,high_profit,
       high_profit-low_profit AS impact_range
FROM sensitivity_summary
ORDER BY ABS(high_profit-low_profit) DESC;
COMMIT;