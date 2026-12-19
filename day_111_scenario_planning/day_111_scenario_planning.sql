-- Day 111: Scenario Planning
BEGIN;
DROP TABLE IF EXISTS operating_scenarios;
CREATE TABLE operating_scenarios(
 scenario_name TEXT PRIMARY KEY,
 units INTEGER NOT NULL CHECK(units>=0),
 selling_price NUMERIC(12,2) NOT NULL CHECK(selling_price>=0),
 variable_cost_per_unit NUMERIC(12,2) NOT NULL CHECK(variable_cost_per_unit>=0),
 fixed_cost NUMERIC(14,2) NOT NULL CHECK(fixed_cost>=0)
);
INSERT INTO operating_scenarios VALUES
('Downside',850,95,60,22000),('Base',1000,100,58,22000),('Upside',1150,103,57,22500);
SELECT scenario_name,units*selling_price AS revenue,
 units*variable_cost_per_unit AS variable_cost,fixed_cost,
 units*(selling_price-variable_cost_per_unit)-fixed_cost AS ebitda_proxy,
 ROUND((units*(selling_price-variable_cost_per_unit)-fixed_cost)/NULLIF(units*selling_price,0)*100,2) AS margin_pct
FROM operating_scenarios
ORDER BY CASE scenario_name WHEN 'Downside' THEN 1 WHEN 'Base' THEN 2 ELSE 3 END;
COMMIT;