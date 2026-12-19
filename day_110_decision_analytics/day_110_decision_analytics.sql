-- Day 110: Decision Analytics
-- PostgreSQL 14+. Expected monetary value is probability weighted; SD exposes dispersion.
BEGIN;
DROP TABLE IF EXISTS decision_payoffs;
DROP TABLE IF EXISTS decision_states;
CREATE TABLE decision_states (
    state_code TEXT PRIMARY KEY,
    probability NUMERIC(8,6) NOT NULL CHECK (probability BETWEEN 0 AND 1)
);
CREATE TABLE decision_payoffs (
    alternative TEXT NOT NULL,
    state_code TEXT NOT NULL REFERENCES decision_states(state_code),
    payoff NUMERIC(14,2) NOT NULL,
    PRIMARY KEY (alternative,state_code)
);
INSERT INTO decision_states VALUES ('Recession',0.25),('Stable',0.50),('Growth',0.25);
INSERT INTO decision_payoffs VALUES
('Conservative','Recession',80),('Conservative','Stable',100),('Conservative','Growth',110),
('Balanced','Recession',20),('Balanced','Stable',110),('Balanced','Growth',170),
('Aggressive','Recession',-80),('Aggressive','Stable',120),('Aggressive','Growth',260);
DO $$ BEGIN
    IF ABS((SELECT SUM(probability) FROM decision_states)-1.0)>0.000001 THEN
        RAISE EXCEPTION 'Scenario probabilities must sum to one.';
    END IF;
END $$;
WITH expected AS (
    SELECT p.alternative,SUM(s.probability*p.payoff) AS emv
    FROM decision_payoffs p JOIN decision_states s USING(state_code)
    GROUP BY p.alternative
), risk AS (
    SELECT e.alternative,e.emv,
           SQRT(SUM(s.probability*POWER(p.payoff-e.emv,2))) AS payoff_sd
    FROM expected e JOIN decision_payoffs p USING(alternative)
    JOIN decision_states s USING(state_code)
    GROUP BY e.alternative,e.emv
)
SELECT alternative,ROUND(emv,2) AS expected_value,
       ROUND(payoff_sd,2) AS payoff_standard_deviation,
       ROUND(emv-0.25*payoff_sd,2) AS risk_adjusted_score
FROM risk ORDER BY risk_adjusted_score DESC;
COMMIT;