-- Day 119: Executive Decision-Making
BEGIN;
DROP TABLE IF EXISTS strategic_initiatives;
CREATE TABLE strategic_initiatives(
 initiative TEXT PRIMARY KEY,
 strategic_fit INTEGER NOT NULL CHECK(strategic_fit BETWEEN 1 AND 5),
 financial_impact INTEGER NOT NULL CHECK(financial_impact BETWEEN 1 AND 5),
 evidence_confidence INTEGER NOT NULL CHECK(evidence_confidence BETWEEN 1 AND 5),
 execution_readiness INTEGER NOT NULL CHECK(execution_readiness BETWEEN 1 AND 5),
 urgency INTEGER NOT NULL CHECK(urgency BETWEEN 1 AND 5),
 budget_inr_lakh NUMERIC(12,2) NOT NULL CHECK(budget_inr_lakh>=0),
 accountable_owner TEXT NOT NULL
);
INSERT INTO strategic_initiatives VALUES
('Regional distribution expansion',5,5,3,3,4,70,'COO'),
('Procurement workflow automation',4,4,4,5,4,35,'CPO'),
('New product tier',4,5,3,2,3,55,'Chief Product Officer'),
('Customer retention program',5,4,4,4,5,25,'Chief Commercial Officer');
WITH scored AS(
 SELECT *,0.30*strategic_fit+0.25*financial_impact+0.20*evidence_confidence+
        0.15*execution_readiness+0.10*urgency AS priority_score
 FROM strategic_initiatives
)
SELECT initiative,accountable_owner,ROUND(priority_score,2) AS priority_score,budget_inr_lakh,
 CASE WHEN execution_readiness<3 OR budget_inr_lakh>50 THEN 'GATED: resolve readiness or funding'
      WHEN priority_score>=4 THEN 'APPROVE FOR EXECUTION PLAN'
      WHEN priority_score>=3.5 THEN 'PILOT / VALIDATE'
      ELSE 'DEFER / REWORK' END AS executive_action
FROM scored ORDER BY priority_score DESC;
COMMIT;