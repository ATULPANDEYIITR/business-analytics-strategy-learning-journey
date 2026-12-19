-- Day 108: Demand Forecasting
-- PostgreSQL 14+. Uses built-in regression aggregates for a transparent trend fit.
BEGIN;
DROP TABLE IF EXISTS monthly_demand;
CREATE TABLE monthly_demand (
    period_no INTEGER PRIMARY KEY CHECK (period_no > 0),
    demand_units NUMERIC(12,2) NOT NULL CHECK (demand_units >= 0)
);
INSERT INTO monthly_demand(period_no, demand_units) VALUES
(1,120),(2,125),(3,130),(4,128),(5,136),(6,142),
(7,145),(8,151),(9,149),(10,158),(11,164),(12,170);

-- Fit demand = intercept + slope * period and report error on observed periods.
WITH model AS (
    SELECT regr_slope(demand_units, period_no) AS slope,
           regr_intercept(demand_units, period_no) AS intercept
    FROM monthly_demand
),
fitted AS (
    SELECT d.period_no, d.demand_units,
           m.intercept + m.slope * d.period_no AS fitted_demand
    FROM monthly_demand d CROSS JOIN model m
)
SELECT ROUND(AVG(ABS(demand_units - fitted_demand))::numeric, 2) AS mae_units,
       ROUND((AVG(ABS(demand_units - fitted_demand) /
           NULLIF(demand_units, 0)) * 100)::numeric, 2) AS mape_pct
FROM fitted;

-- Forecast the next three monthly periods. Negative forecasts are floored at zero.
WITH model AS (
    SELECT regr_slope(demand_units, period_no) AS slope,
           regr_intercept(demand_units, period_no) AS intercept
    FROM monthly_demand
)
SELECT future.period_no,
       ROUND(GREATEST(0, model.intercept + model.slope * future.period_no)::numeric, 2) AS forecast_units
FROM model
CROSS JOIN generate_series(13, 15) AS future(period_no)
ORDER BY future.period_no;
COMMIT;