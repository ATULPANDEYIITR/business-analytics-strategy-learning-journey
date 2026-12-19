-- Day 117: Business Intelligence KPI scorecard
-- Higher-is-better and lower-is-better measures use different attainment logic.
BEGIN;
DROP TABLE IF EXISTS kpi_snapshot;
CREATE TABLE kpi_snapshot(
 metric_name TEXT PRIMARY KEY,
 department TEXT NOT NULL,
 actual_value NUMERIC(14,3) NOT NULL CHECK(actual_value>=0),
 target_value NUMERIC(14,3) NOT NULL CHECK(target_value>0),
 prior_value NUMERIC(14,3) NOT NULL CHECK(prior_value>0),
 unit_label TEXT NOT NULL,
 higher_is_better BOOLEAN NOT NULL
);
INSERT INTO kpi_snapshot VALUES
('Revenue','Sales',540,500,470,'INR lakh',TRUE),
('On-time delivery','Operations',92,95,90,'%',TRUE),
('Customer satisfaction','Service',4.3,4.5,4.1,'score',TRUE),
('Operating cost','Finance',390,400,410,'INR lakh',FALSE);
WITH scored AS(
 SELECT *,
  CASE WHEN higher_is_better THEN actual_value-target_value ELSE target_value-actual_value END AS favorable_gap,
  CASE WHEN higher_is_better THEN actual_value/target_value*100
       ELSE target_value/NULLIF(actual_value,0)*100 END AS attainment_pct,
  (actual_value/prior_value-1)*100 AS period_change_pct
 FROM kpi_snapshot
)
SELECT department,metric_name,actual_value,unit_label,ROUND(favorable_gap,2) AS favorable_gap,
 ROUND(attainment_pct,1) AS attainment_pct,ROUND(period_change_pct,1) AS period_change_pct,
 CASE WHEN attainment_pct>=100 THEN 'ON TARGET'
      WHEN attainment_pct>=95 THEN 'WATCH' ELSE 'GAP' END AS status
FROM scored ORDER BY department;
COMMIT;