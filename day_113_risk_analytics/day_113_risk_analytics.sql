-- Day 113: Risk Analytics
BEGIN;
DROP TABLE IF EXISTS business_risk_register;
CREATE TABLE business_risk_register(
 risk_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 risk_name TEXT NOT NULL,
 likelihood_score INTEGER NOT NULL CHECK(likelihood_score BETWEEN 1 AND 5),
 financial_impact NUMERIC(16,2) NOT NULL CHECK(financial_impact>=0),
 control_effectiveness NUMERIC(5,4) NOT NULL CHECK(control_effectiveness BETWEEN 0 AND 1),
 risk_owner TEXT NOT NULL
);
INSERT INTO business_risk_register(risk_name,likelihood_score,financial_impact,control_effectiveness,risk_owner) VALUES
('Cyber incident',4,500000,.40,'Technology'),
('Supplier disruption',3,300000,.50,'Procurement'),
('Demand shock',2,250000,.20,'Commercial'),
('Compliance failure',2,600000,.30,'Compliance');
SELECT risk_name,risk_owner,likelihood_score,financial_impact,control_effectiveness,
 ROUND(likelihood_score/5.0*financial_impact,2) AS inherent_expected_loss,
 ROUND(likelihood_score/5.0*financial_impact*(1-control_effectiveness),2) AS residual_expected_loss,
 RANK() OVER(ORDER BY likelihood_score/5.0*financial_impact*(1-control_effectiveness) DESC) AS priority_rank
FROM business_risk_register ORDER BY priority_rank;
COMMIT;