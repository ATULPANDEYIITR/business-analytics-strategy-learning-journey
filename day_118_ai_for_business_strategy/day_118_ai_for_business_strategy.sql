-- Day 118: AI for Business Strategy
BEGIN;
DROP TABLE IF EXISTS ai_use_case_portfolio;
CREATE TABLE ai_use_case_portfolio(
 use_case TEXT PRIMARY KEY,
 ai_type TEXT NOT NULL CHECK(ai_type IN('Predictive','Generative','Optimization')),
 business_impact INTEGER NOT NULL CHECK(business_impact BETWEEN 1 AND 5),
 feasibility INTEGER NOT NULL CHECK(feasibility BETWEEN 1 AND 5),
 data_readiness INTEGER NOT NULL CHECK(data_readiness BETWEEN 1 AND 5),
 risk_rating INTEGER NOT NULL CHECK(risk_rating BETWEEN 1 AND 5)
);
INSERT INTO ai_use_case_portfolio VALUES
('Predictive churn prevention','Predictive',5,4,4,2),
('Demand forecasting','Predictive',4,4,5,2),
('GenAI service assistant','Generative',4,5,3,4),
('Automated pricing','Predictive',5,3,2,5);
WITH scored AS(
 SELECT *,
  .35*business_impact+.25*feasibility+.25*data_readiness-.15*risk_rating AS priority_score
 FROM ai_use_case_portfolio
)
SELECT use_case,ai_type,ROUND(priority_score,2) AS priority_score,
 CASE WHEN data_readiness<3 OR risk_rating>=4 THEN 'PILOT ONLY / CONTROL GAPS'
      WHEN priority_score>=3.5 THEN 'PRIORITIZE CONTROLLED PILOT'
      ELSE 'REASSESS VALUE CASE' END AS recommended_gate
FROM scored ORDER BY priority_score DESC;
COMMIT;