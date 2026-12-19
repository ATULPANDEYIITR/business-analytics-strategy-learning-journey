-- Day 114: Operations Analytics
BEGIN;
DROP TABLE IF EXISTS process_shift_metrics;
CREATE TABLE process_shift_metrics(
 process_name TEXT PRIMARY KEY,
 available_capacity INTEGER NOT NULL CHECK(available_capacity>0),
 actual_output INTEGER NOT NULL CHECK(actual_output BETWEEN 0 AND available_capacity),
 defective_units INTEGER NOT NULL CHECK(defective_units BETWEEN 0 AND actual_output),
 labor_hours NUMERIC(10,2) NOT NULL CHECK(labor_hours>0)
);
INSERT INTO process_shift_metrics VALUES
('Receiving',500,420,4,28),('Assembly',400,380,19,40),('Packaging',450,360,7,24);
WITH metrics AS(
 SELECT process_name,actual_output,available_capacity,
        actual_output-defective_units AS good_output,labor_hours,
        actual_output::numeric/available_capacity*100 AS utilization_pct,
        (actual_output-defective_units)::numeric/NULLIF(actual_output,0)*100 AS first_pass_yield_pct,
        (actual_output-defective_units)::numeric/labor_hours AS good_units_per_labor_hour
 FROM process_shift_metrics
)
SELECT *,RANK() OVER(ORDER BY utilization_pct DESC) AS utilization_rank
FROM metrics ORDER BY utilization_rank;
COMMIT;