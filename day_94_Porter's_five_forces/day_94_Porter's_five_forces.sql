/*
===============================================================================
PORTER'S FIVE FORCES
Industry Structure and Competitive Pressure Analysis
PostgreSQL 15+

DATABASE DESIGN

Industry
    |
    +---- Market observations
    |
    +---- Competitive forces
    |          |
    |          +---- Force assessments
    |          |
    |          +---- Assessment indicators
    |          |
    |          +---- Evidence records
    |
    +---- Strategic responses
    |
    +---- Scenario analyses
    |
    +---- Scenario adjustments
    |
    +---- Analysis history

The schema distinguishes:
- Structural industry conditions
- Evidence supporting assessments
- Analyst evaluations
- Weighted competitive pressure
- Strategic scenarios
- Historical assessment changes
===============================================================================
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS five_forces;

SET search_path TO five_forces, public;

-- ============================================================================
-- 1. DOMAIN TYPES
-- ============================================================================

CREATE TYPE evidence_quality AS ENUM (
    'LOW',
    'MEDIUM',
    'HIGH'
);

CREATE TYPE pressure_level AS ENUM (
    'LOW',
    'MODERATE',
    'HIGH',
    'VERY_HIGH'
);

CREATE TYPE force_category AS ENUM (
    'COMPETITIVE_RIVALRY',
    'NEW_ENTRANTS',
    'SUPPLIER_POWER',
    'BUYER_POWER',
    'SUBSTITUTES'
);

CREATE TYPE scenario_status AS ENUM (
    'DRAFT',
    'COMPLETED',
    'REJECTED'
);

-- ============================================================================
-- 2. INDUSTRY MASTER
-- ============================================================================

CREATE TABLE industry (
    industry_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    industry_code VARCHAR(40) NOT NULL UNIQUE,

    industry_name VARCHAR(200) NOT NULL,

    industry_definition TEXT NOT NULL,

    geographic_scope VARCHAR(150) NOT NULL,

    analysis_period VARCHAR(30) NOT NULL,

    market_size_usd NUMERIC(20, 2) NOT NULL
        CHECK (market_size_usd >= 0),

    growth_rate_percent NUMERIC(8, 2) NOT NULL
        CHECK (growth_rate_percent BETWEEN -100 AND 1000),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (BTRIM(industry_name) <> ''),
    CHECK (BTRIM(geographic_scope) <> '')
);

-- ============================================================================
-- 3. FIVE COMPETITIVE FORCES
-- ============================================================================

CREATE TABLE competitive_force (
    force_id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    force_code force_category NOT NULL UNIQUE,

    force_name VARCHAR(150) NOT NULL UNIQUE,

    description TEXT NOT NULL
);

INSERT INTO competitive_force (
    force_code,
    force_name,
    description
)
VALUES
(
    'COMPETITIVE_RIVALRY',
    'Competitive Rivalry',
    'Competition among existing firms in the industry.'
),
(
    'NEW_ENTRANTS',
    'Threat of New Entrants',
    'Potential competition from firms entering the industry.'
),
(
    'SUPPLIER_POWER',
    'Bargaining Power of Suppliers',
    'Suppliers ability to influence input prices, quality and availability.'
),
(
    'BUYER_POWER',
    'Bargaining Power of Buyers',
    'Customers ability to negotiate prices and commercial conditions.'
),
(
    'SUBSTITUTES',
    'Threat of Substitutes',
    'Availability of alternative products, technologies or solutions.'
);

-- ============================================================================
-- 4. ANALYSTS
-- ============================================================================

CREATE TABLE analyst (
    analyst_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    analyst_name VARCHAR(150) NOT NULL,

    organization VARCHAR(150) NOT NULL,

    role_name VARCHAR(100) NOT NULL,

    active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (BTRIM(analyst_name) <> '')
);

-- ============================================================================
-- 5. INDUSTRY FORCE ASSESSMENTS
-- ============================================================================

CREATE TABLE force_assessment (
    assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    industry_id BIGINT NOT NULL
        REFERENCES industry(industry_id)
        ON DELETE RESTRICT,

    force_id SMALLINT NOT NULL
        REFERENCES competitive_force(force_id)
        ON DELETE RESTRICT,

    analyst_id BIGINT NOT NULL
        REFERENCES analyst(analyst_id)
        ON DELETE RESTRICT,

    assessment_score NUMERIC(4, 2) NOT NULL
        CHECK (assessment_score BETWEEN 0 AND 10),

    force_weight NUMERIC(5, 4) NOT NULL
        CHECK (force_weight > 0 AND force_weight <= 1),

    assessment_period VARCHAR(30) NOT NULL,

    strategic_response TEXT NOT NULL,

    assessed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (
        industry_id,
        force_id,
        assessment_period
    )
);

CREATE INDEX idx_force_assessment_industry
ON force_assessment(industry_id, assessment_period);

CREATE INDEX idx_force_assessment_score
ON force_assessment(assessment_score DESC);

-- ============================================================================
-- 6. ASSESSMENT INDICATORS
-- ============================================================================

CREATE TABLE assessment_indicator (
    indicator_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    assessment_id BIGINT NOT NULL
        REFERENCES force_assessment(assessment_id)
        ON DELETE CASCADE,

    indicator_name VARCHAR(200) NOT NULL,

    observation TEXT NOT NULL,

    direction VARCHAR(20) NOT NULL
        CHECK (
            direction IN (
                'INCREASES_PRESSURE',
                'REDUCES_PRESSURE',
                'NEUTRAL'
            )
        ),

    UNIQUE (assessment_id, indicator_name)
);

-- ============================================================================
-- 7. EVIDENCE MANAGEMENT
-- ============================================================================

CREATE TABLE evidence_record (
    evidence_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    evidence_code VARCHAR(60) NOT NULL UNIQUE,

    assessment_id BIGINT NOT NULL
        REFERENCES force_assessment(assessment_id)
        ON DELETE CASCADE,

    source_name VARCHAR(250) NOT NULL,

    source_reference TEXT NOT NULL,

    observation TEXT NOT NULL,

    quality evidence_quality NOT NULL,

    observation_date DATE NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (BTRIM(source_name) <> ''),
    CHECK (BTRIM(observation) <> '')
);

CREATE INDEX idx_evidence_assessment
ON evidence_record(assessment_id);

CREATE INDEX idx_evidence_observation_date
ON evidence_record(observation_date DESC);

-- ============================================================================
-- 8. INDUSTRY OBSERVATIONS
-- ============================================================================

CREATE TABLE market_observation (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    industry_id BIGINT NOT NULL
        REFERENCES industry(industry_id)
        ON DELETE CASCADE,

    observation_type VARCHAR(100) NOT NULL,

    observation_value NUMERIC(20, 4),

    unit VARCHAR(50),

    description TEXT NOT NULL,

    observed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (
        observation_value IS NULL
        OR observation_value >= 0
    )
);

-- ============================================================================
-- 9. STRATEGIC SCENARIOS
-- ============================================================================

CREATE TABLE strategic_scenario (
    scenario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    industry_id BIGINT NOT NULL
        REFERENCES industry(industry_id)
        ON DELETE RESTRICT,

    scenario_name VARCHAR(200) NOT NULL,

    description TEXT NOT NULL,

    status scenario_status NOT NULL DEFAULT 'DRAFT',

    baseline_pressure NUMERIC(5, 2)
        CHECK (baseline_pressure BETWEEN 0 AND 10),

    scenario_pressure NUMERIC(5, 2)
        CHECK (scenario_pressure BETWEEN 0 AND 10),

    attractiveness_score NUMERIC(5, 2)
        CHECK (attractiveness_score BETWEEN 0 AND 10),

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE(industry_id, scenario_name)
);

CREATE TABLE scenario_adjustment (
    adjustment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    scenario_id BIGINT NOT NULL
        REFERENCES strategic_scenario(scenario_id)
        ON DELETE CASCADE,

    force_id SMALLINT NOT NULL
        REFERENCES competitive_force(force_id),

    score_adjustment NUMERIC(5, 2) NOT NULL
        CHECK (score_adjustment BETWEEN -10 AND 10),

    UNIQUE(scenario_id, force_id)
);

-- ============================================================================
-- 10. ASSESSMENT AUDIT HISTORY
-- ============================================================================

CREATE TABLE assessment_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    assessment_id BIGINT NOT NULL
        REFERENCES force_assessment(assessment_id)
        ON DELETE RESTRICT,

    old_score NUMERIC(4, 2),

    new_score NUMERIC(4, 2) NOT NULL,

    change_reason TEXT NOT NULL,

    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (new_score BETWEEN 0 AND 10)
);

-- ============================================================================
-- 11. FORCE ASSESSMENT VALIDATION
-- ============================================================================

CREATE OR REPLACE FUNCTION validate_force_weight_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_industry_id BIGINT;
    v_period VARCHAR(30);
    v_total NUMERIC;
    v_count INTEGER;
BEGIN
    v_industry_id := COALESCE(NEW.industry_id, OLD.industry_id);
    v_period := COALESCE(
        NEW.assessment_period,
        OLD.assessment_period
    );

    SELECT
        COALESCE(SUM(force_weight), 0),
        COUNT(*)
    INTO v_total, v_count
    FROM force_assessment
    WHERE industry_id = v_industry_id
      AND assessment_period = v_period;

    IF v_count > 5 THEN
        RAISE EXCEPTION
            'An industry period cannot contain more than five forces.';
    END IF;

    IF v_count = 5 AND ABS(v_total - 1.0) > 0.000001 THEN
        RAISE EXCEPTION
            'Force weights must total 1. Current total: %',
            v_total;
    END IF;

    RETURN NULL;
END;
$$;

CREATE CONSTRAINT TRIGGER trg_validate_force_weights
AFTER INSERT OR UPDATE OR DELETE
ON force_assessment
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION validate_force_weight_total();

-- ============================================================================
-- 12. ASSESSMENT AUDIT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION record_assessment_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.assessment_score IS DISTINCT FROM OLD.assessment_score THEN

        INSERT INTO assessment_audit (
            assessment_id,
            old_score,
            new_score,
            change_reason
        )
        VALUES (
            NEW.assessment_id,
            OLD.assessment_score,
            NEW.assessment_score,
            'Assessment score updated.'
        );

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_assessment_audit
AFTER UPDATE OF assessment_score
ON force_assessment
FOR EACH ROW
EXECUTE FUNCTION record_assessment_change();

-- ============================================================================
-- 13. FORCE PRESSURE CLASSIFICATION
-- ============================================================================

CREATE OR REPLACE FUNCTION classify_pressure(
    p_score NUMERIC
)
RETURNS pressure_level
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF p_score < 2.5 THEN
        RETURN 'LOW';
    ELSIF p_score < 5 THEN
        RETURN 'MODERATE';
    ELSIF p_score < 7.5 THEN
        RETURN 'HIGH';
    ELSE
        RETURN 'VERY_HIGH';
    END IF;
END;
$$;

-- ============================================================================
-- 14. INDUSTRY COMPETITIVE PRESSURE FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_competitive_pressure(
    p_industry_id BIGINT,
    p_period VARCHAR(30)
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pressure NUMERIC;
    v_count INTEGER;
    v_weight NUMERIC;
BEGIN
    SELECT
        COUNT(*),
        COALESCE(SUM(force_weight), 0),
        COALESCE(
            SUM(assessment_score * force_weight),
            0
        )
    INTO
        v_count,
        v_weight,
        v_pressure
    FROM force_assessment
    WHERE industry_id = p_industry_id
      AND assessment_period = p_period;

    IF v_count <> 5 THEN
        RAISE EXCEPTION
            'Five assessments required. Found %',
            v_count;
    END IF;

    IF ABS(v_weight - 1.0) > 0.000001 THEN
        RAISE EXCEPTION 'Force weights are invalid.';
    END IF;

    RETURN ROUND(v_pressure, 2);
END;
$$;

-- ============================================================================
-- 15. INDUSTRY ATTRACTIVENESS FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_industry_attractiveness(
    p_industry_id BIGINT,
    p_period VARCHAR(30)
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN 10.0 - calculate_competitive_pressure(
        p_industry_id,
        p_period
    );
END;
$$;

-- ============================================================================
-- 16. MERGE-LIKE SCENARIO PROCESSING FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION evaluate_scenario(
    p_scenario_id BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_industry_id BIGINT;
    v_period VARCHAR(30);
    v_baseline NUMERIC;
    v_pressure NUMERIC := 0;
    v_count INTEGER := 0;
    v_weight NUMERIC := 0;
    v_adjustment NUMERIC;
    v_score NUMERIC;
BEGIN
    SELECT industry_id
    INTO v_industry_id
    FROM strategic_scenario
    WHERE scenario_id = p_scenario_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Scenario does not exist.';
    END IF;

    SELECT analysis_period
    INTO v_period
    FROM industry
    WHERE industry_id = v_industry_id;

    v_baseline := calculate_competitive_pressure(
        v_industry_id,
        v_period
    );

    FOR v_score, v_adjustment IN
        SELECT
            fa.assessment_score,
            COALESCE(sa.score_adjustment, 0)
        FROM force_assessment fa
        LEFT JOIN scenario_adjustment sa
            ON sa.force_id = fa.force_id
           AND sa.scenario_id = p_scenario_id
        WHERE fa.industry_id = v_industry_id
          AND fa.assessment_period = v_period
    LOOP
        v_count := v_count + 1;

        v_score := GREATEST(
            0,
            LEAST(10, v_score + v_adjustment)
        );

        SELECT SUM(force_weight)
        INTO v_weight
        FROM force_assessment fa
        WHERE fa.industry_id = v_industry_id
          AND fa.assessment_period = v_period;

        v_pressure := v_pressure +
            v_score * (
                SELECT force_weight
                FROM force_assessment fa
                WHERE fa.industry_id = v_industry_id
                  AND fa.assessment_period = v_period
                  AND fa.assessment_score = v_score - v_adjustment
                LIMIT 1
            );
    END LOOP;

    /*
       Recalculate using force IDs to avoid ambiguity where two forces
       happen to have identical scores.
    */
    SELECT SUM(
        GREATEST(
            0,
            LEAST(
                10,
                fa.assessment_score +
                COALESCE(sa.score_adjustment, 0)
            )
        ) * fa.force_weight
    )
    INTO v_pressure
    FROM force_assessment fa
    LEFT JOIN scenario_adjustment sa
        ON sa.force_id = fa.force_id
       AND sa.scenario_id = p_scenario_id
    WHERE fa.industry_id = v_industry_id
      AND fa.assessment_period = v_period;

    IF v_count <> 5 OR ABS(v_weight - 1.0) > 0.000001 THEN
        RAISE EXCEPTION 'Scenario requires five valid assessments.';
    END IF;

    UPDATE strategic_scenario
    SET
        baseline_pressure = v_baseline,
        scenario_pressure = ROUND(v_pressure, 2),
        attractiveness_score = ROUND(10 - v_pressure, 2),
        status = 'COMPLETED'
    WHERE scenario_id = p_scenario_id;
END;
$$;

-- ============================================================================
-- 17. REPORTING VIEW
-- ============================================================================

CREATE OR REPLACE VIEW industry_force_report AS
SELECT
    i.industry_id,
    i.industry_name,
    i.geographic_scope,
    i.analysis_period,
    cf.force_code,
    cf.force_name,
    fa.assessment_score,
    fa.force_weight,
    ROUND(
        fa.assessment_score * fa.force_weight,
        2
    ) AS weighted_contribution,
    classify_pressure(fa.assessment_score) AS pressure,
    fa.strategic_response,
    a.analyst_name
FROM industry i
JOIN force_assessment fa
    ON fa.industry_id = i.industry_id
JOIN competitive_force cf
    ON cf.force_id = fa.force_id
JOIN analyst a
    ON a.analyst_id = fa.analyst_id;

-- ============================================================================
-- 18. INDUSTRY ATTRACTIVENESS REPORT
-- ============================================================================

CREATE OR REPLACE VIEW industry_attractiveness_report AS
SELECT
    i.industry_id,
    i.industry_name,
    i.geographic_scope,
    i.analysis_period,
    ROUND(
        SUM(fa.assessment_score * fa.force_weight),
        2
    ) AS competitive_pressure,
    ROUND(
        10 - SUM(fa.assessment_score * fa.force_weight),
        2
    ) AS attractiveness_score,
    CASE
        WHEN 10 - SUM(fa.assessment_score * fa.force_weight) >= 7.5
            THEN 'HIGHLY ATTRACTIVE'
        WHEN 10 - SUM(fa.assessment_score * fa.force_weight) >= 5
            THEN 'MODERATELY ATTRACTIVE'
        WHEN 10 - SUM(fa.assessment_score * fa.force_weight) >= 2.5
            THEN 'CHALLENGING'
        ELSE 'HIGHLY CHALLENGING'
    END AS attractiveness_classification
FROM industry i
JOIN force_assessment fa
    ON fa.industry_id = i.industry_id
GROUP BY
    i.industry_id,
    i.industry_name,
    i.geographic_scope,
    i.analysis_period
HAVING COUNT(*) = 5
   AND ABS(SUM(fa.force_weight) - 1.0) <= 0.000001;

-- ============================================================================
-- 19. SAMPLE INDUSTRY DATA
-- ============================================================================

INSERT INTO industry (
    industry_code,
    industry_name,
    industry_definition,
    geographic_scope,
    analysis_period,
    market_size_usd,
    growth_rate_percent
)
VALUES (
    'CLOUD-GLOBAL-2026',
    'Cloud Computing Services',
    'Commercial infrastructure, platform and software services delivered over network infrastructure.',
    'Global',
    '2026',
    750000000000,
    15.00
);

INSERT INTO analyst (
    analyst_name,
    organization,
    role_name
)
VALUES
(
    'Industry Strategy Analyst',
    'Enterprise Strategy Division',
    'Senior Industry Analyst'
),
(
    'Technology Research Analyst',
    'Market Intelligence Division',
    'Technology Analyst'
);

-- ============================================================================
-- 20. SAMPLE FIVE-FORCE ASSESSMENTS
-- ============================================================================

DO $$
DECLARE
    v_industry BIGINT;
    v_analyst BIGINT;
    v_force SMALLINT;
    v_score NUMERIC;
    v_weight NUMERIC;
    v_code force_category;
    v_name TEXT;
    v_response TEXT;
    v_assessment BIGINT;
    item RECORD;
BEGIN
    SELECT industry_id
    INTO v_industry
    FROM industry
    WHERE industry_code = 'CLOUD-GLOBAL-2026';

    SELECT analyst_id
    INTO v_analyst
    FROM analyst
    WHERE analyst_name = 'Industry Strategy Analyst';

    FOR item IN
        SELECT *
        FROM (
            VALUES
            (
                'COMPETITIVE_RIVALRY'::force_category,
                8.5::NUMERIC,
                0.25::NUMERIC,
                'Differentiate services and improve customer retention.'
            ),
            (
                'NEW_ENTRANTS'::force_category,
                6.0::NUMERIC,
                0.15::NUMERIC,
                'Strengthen infrastructure scale and technical advantages.'
            ),
            (
                'SUPPLIER_POWER'::force_category,
                7.0::NUMERIC,
                0.20::NUMERIC,
                'Diversify sourcing and negotiate long-term agreements.'
            ),
            (
                'BUYER_POWER'::force_category,
                6.5::NUMERIC,
                0.20::NUMERIC,
                'Increase service integration and customer value.'
            ),
            (
                'SUBSTITUTES'::force_category,
                5.0::NUMERIC,
                0.20::NUMERIC,
                'Support hybrid infrastructure deployments.'
            )
        ) AS values_table(
            force_code,
            score,
            weight,
            response
        )
    LOOP
        SELECT force_id, force_name
        INTO v_force, v_name
        FROM competitive_force
        WHERE force_code = item.force_code;

        INSERT INTO force_assessment (
            industry_id,
            force_id,
            analyst_id,
            assessment_score,
            force_weight,
            assessment_period,
            strategic_response
        )
        VALUES (
            v_industry,
            v_force,
            v_analyst,
            item.score,
            item.weight,
            '2026',
            item.response
        )
        RETURNING assessment_id INTO v_assessment;

        INSERT INTO assessment_indicator (
            assessment_id,
            indicator_name,
            observation,
            direction
        )
        VALUES (
            v_assessment,
            v_name || ' market conditions',
            'Observed market condition relevant to ' || v_name,
            'INCREASES_PRESSURE'
        );

        INSERT INTO evidence_record (
            evidence_code,
            assessment_id,
            source_name,
            source_reference,
            observation,
            quality,
            observation_date
        )
        VALUES (
            'EV-' || LPAD(v_assessment::TEXT, 3, '0'),
            v_assessment,
            'Industry research',
            'Internal illustrative evidence record',
            'Supporting observation for ' || v_name,
            CASE
                WHEN item.force_code IN (
                    'COMPETITIVE_RIVALRY',
                    'NEW_ENTRANTS'
                ) THEN 'HIGH'::evidence_quality
                ELSE 'MEDIUM'::evidence_quality
            END,
            CURRENT_DATE
        );
    END LOOP;
END;
$$;

-- ============================================================================
-- 21. MARKET OBSERVATIONS
-- ============================================================================

INSERT INTO market_observation (
    industry_id,
    observation_type,
    observation_value,
    unit,
    description
)
SELECT
    industry_id,
    'MARKET_GROWTH',
    15,
    'PERCENT',
    'Illustrative annual industry growth rate.'
FROM industry
WHERE industry_code = 'CLOUD-GLOBAL-2026';

-- ============================================================================
-- 22. STRATEGIC SCENARIO SAMPLE
-- ============================================================================

INSERT INTO strategic_scenario (
    industry_id,
    scenario_name,
    description
)
SELECT
    industry_id,
    'Supply Chain Disruption',
    'Scenario evaluating increased supplier concentration and rivalry changes.'
FROM industry
WHERE industry_code = 'CLOUD-GLOBAL-2026';

INSERT INTO scenario_adjustment (
    scenario_id,
    force_id,
    score_adjustment
)
SELECT
    s.scenario_id,
    cf.force_id,
    adjustments.score_change
FROM strategic_scenario s
CROSS JOIN (
    VALUES
        ('SUPPLIER_POWER'::force_category, 1.0::NUMERIC),
        ('COMPETITIVE_RIVALRY'::force_category, -1.0::NUMERIC),
        ('BUYER_POWER'::force_category, -0.5::NUMERIC)
) AS adjustments(force_code, score_change)
JOIN competitive_force cf
    ON cf.force_code = adjustments.force_code
WHERE s.scenario_name = 'Supply Chain Disruption';

-- ============================================================================
-- 23. RETRIEVAL QUERIES
-- ============================================================================

-- Retrieve all five forces and their scores.

SELECT
    industry_name,
    force_name,
    assessment_score,
    force_weight,
    weighted_contribution,
    pressure
FROM industry_force_report
WHERE industry_name = 'Cloud Computing Services'
ORDER BY assessment_score DESC;

-- ============================================================================
-- 24. VALIDATION QUERIES
-- ============================================================================

-- Check force count and weight total.

SELECT
    i.industry_name,
    fa.assessment_period,
    COUNT(*) AS force_count,
    SUM(fa.force_weight) AS total_weight,
    CASE
        WHEN COUNT(*) = 5
         AND ABS(SUM(fa.force_weight) - 1.0) <= 0.000001
        THEN 'VALID'
        ELSE 'INVALID'
    END AS validation_status
FROM industry i
JOIN force_assessment fa
    ON fa.industry_id = i.industry_id
GROUP BY i.industry_name, fa.assessment_period;

-- Identify evidence gaps.

SELECT
    fa.assessment_id,
    cf.force_name,
    COUNT(er.evidence_id) AS evidence_count
FROM force_assessment fa
JOIN competitive_force cf
    ON cf.force_id = fa.force_id
LEFT JOIN evidence_record er
    ON er.assessment_id = fa.assessment_id
GROUP BY fa.assessment_id, cf.force_name
HAVING COUNT(er.evidence_id) = 0;

-- ============================================================================
-- 25. AGGREGATION AND EVALUATION
-- ============================================================================

SELECT
    industry_name,
    force_name,
    ROUND(AVG(assessment_score), 2) AS average_pressure,
    ROUND(MAX(assessment_score), 2) AS maximum_pressure,
    ROUND(MIN(assessment_score), 2) AS minimum_pressure
FROM industry_force_report
GROUP BY industry_name, force_name
ORDER BY average_pressure DESC;

SELECT *
FROM industry_attractiveness_report;

-- ============================================================================
-- 26. CTE: STRATEGIC PRIORITY RANKING
-- ============================================================================

WITH force_ranking AS (
    SELECT
        industry_name,
        force_name,
        assessment_score,
        force_weight,
        weighted_contribution,
        DENSE_RANK() OVER (
            PARTITION BY industry_id
            ORDER BY assessment_score DESC
        ) AS priority_rank
    FROM industry_force_report
)
SELECT *
FROM force_ranking
ORDER BY priority_rank;

-- ============================================================================
-- 27. CTE: EVIDENCE QUALITY DISTRIBUTION
-- ============================================================================

WITH evidence_summary AS (
    SELECT
        cf.force_name,
        er.quality,
        COUNT(*) AS evidence_count
    FROM evidence_record er
    JOIN force_assessment fa
        ON fa.assessment_id = er.assessment_id
    JOIN competitive_force cf
        ON cf.force_id = fa.force_id
    GROUP BY cf.force_name, er.quality
)
SELECT *
FROM evidence_summary
ORDER BY force_name, quality;

-- ============================================================================
-- 28. WORKFLOW PROCESSING
-- ============================================================================

-- Evaluate the sample scenario within a transaction.

DO $$
DECLARE
    v_scenario BIGINT;
BEGIN
    SELECT scenario_id
    INTO v_scenario
    FROM strategic_scenario
    WHERE scenario_name = 'Supply Chain Disruption';

    PERFORM evaluate_scenario(v_scenario);
END;
$$;

SELECT
    scenario_name,
    baseline_pressure,
    scenario_pressure,
    attractiveness_score,
    status
FROM strategic_scenario;

-- ============================================================================
-- 29. ELIGIBILITY DETERMINATION
-- ============================================================================

-- Industry analysis is eligible for reporting only when:
-- 1. Exactly five assessments exist.
-- 2. Force weights total 1.
-- 3. Every force has evidence.
-- 4. Assessment scores satisfy database constraints.

SELECT
    i.industry_name,
    CASE
        WHEN COUNT(DISTINCT fa.force_id) = 5
         AND ABS(SUM(fa.force_weight) - 1.0) <= 0.000001
         AND COUNT(DISTINCT fa.assessment_id) FILTER (
             WHERE EXISTS (
                 SELECT 1
                 FROM evidence_record er
                 WHERE er.assessment_id = fa.assessment_id
             )
         ) = 5
        THEN 'ELIGIBLE'
        ELSE 'NOT ELIGIBLE'
    END AS reporting_eligibility
FROM industry i
JOIN force_assessment fa
    ON fa.industry_id = i.industry_id
GROUP BY i.industry_id, i.industry_name;

-- ============================================================================
-- 30. AUDIT AND CHANGE MANAGEMENT
-- ============================================================================

-- Demonstrate transactional assessment modification.

DO $$
DECLARE
    v_assessment BIGINT;
BEGIN
    SELECT fa.assessment_id
    INTO v_assessment
    FROM force_assessment fa
    JOIN competitive_force cf
        ON cf.force_id = fa.force_id
    JOIN industry i
        ON i.industry_id = fa.industry_id
    WHERE i.industry_code = 'CLOUD-GLOBAL-2026'
      AND cf.force_code = 'SUPPLIER_POWER';

    UPDATE force_assessment
    SET assessment_score = 7.5
    WHERE assessment_id = v_assessment;

    -- The trigger records the original and revised scores.
END;
$$;

SELECT
    audit_id,
    assessment_id,
    old_score,
    new_score,
    change_reason,
    changed_at
FROM assessment_audit
ORDER BY changed_at DESC;

-- ============================================================================
-- 31. FAILURE CASE: INVALID SCORE
-- ============================================================================

-- The following statement demonstrates a database constraint.
-- Run separately when testing the failure condition.

-- INSERT INTO force_assessment (
--     industry_id, force_id, analyst_id,
--     assessment_score, force_weight,
--     assessment_period, strategic_response
-- )
-- VALUES (1, 1, 1, 15, 0.20, '2026', 'Invalid score');

-- ============================================================================
-- 32. PERFORMANCE AND REPORTING INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_force_assessment_period_score
ON force_assessment(
    assessment_period,
    assessment_score DESC
);

CREATE INDEX IF NOT EXISTS idx_scenario_industry_status
ON strategic_scenario(
    industry_id,
    status
);

CREATE INDEX IF NOT EXISTS idx_market_observation_industry_date
ON market_observation(
    industry_id,
    observed_at DESC
);

-- ============================================================================
-- 33. TRANSACTION COMPLETION
-- ============================================================================

COMMIT;

-- ============================================================================
-- 34. FINAL INDUSTRY REPORT
-- ============================================================================

SELECT
    industry_name,
    geographic_scope,
    analysis_period,
    competitive_pressure,
    attractiveness_score,
    attractiveness_classification
FROM industry_attractiveness_report;

SELECT
    force_name,
    assessment_score,
    force_weight,
    weighted_contribution,
    pressure
FROM industry_force_report
ORDER BY assessment_score DESC;

SELECT
    scenario_name,
    baseline_pressure,
    scenario_pressure,
    attractiveness_score,
    status
FROM strategic_scenario;

-- ============================================================================
-- END OF PORTER'S FIVE FORCES DATABASE IMPLEMENTATION
-- ============================================================================
