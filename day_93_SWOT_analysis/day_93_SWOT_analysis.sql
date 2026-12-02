/*
 * SWOT ANALYSIS: ENTERPRISE STRATEGIC MANAGEMENT DATABASE
 *
 * PostgreSQL 14+
 *
 * Domain model:
 * Organizations
 *   -> SWOT assessments
 *       -> SWOT factors
 *       -> Evidence records
 *       -> TOWS strategies
 *       -> Strategy decisions
 *       -> Implementation tracking
 *
 * Implements:
 * - Relational integrity
 * - Internal/external factor classification
 * - Impact and confidence validation
 * - Evidence traceability
 * - TOWS strategy generation
 * - Reviewer authorization
 * - Strategy state transitions
 * - Budget eligibility
 * - Aggregated reporting
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS swot;

SET search_path TO swot, public;

CREATE TABLE organizations (
    organization_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_name VARCHAR(200) NOT NULL UNIQUE,
    industry VARCHAR(120) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE assessments (
    assessment_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    assessment_name VARCHAR(200) NOT NULL,
    assessment_scope TEXT NOT NULL,
    assessment_period_start DATE NOT NULL,
    assessment_period_end DATE NOT NULL,
    assessment_status VARCHAR(20) NOT NULL DEFAULT 'DRAFT',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_assessment_period
        CHECK (assessment_period_end >= assessment_period_start),

    CONSTRAINT valid_assessment_status
        CHECK (
            assessment_status IN (
                'DRAFT',
                'ACTIVE',
                'COMPLETED',
                'ARCHIVED'
            )
        ),

    UNIQUE (organization_id, assessment_name)
);

CREATE TABLE reviewers (
    reviewer_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    reviewer_name VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    department VARCHAR(120) NOT NULL,
    reviewer_role VARCHAR(30) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT valid_reviewer_role
        CHECK (
            reviewer_role IN (
                'ANALYST',
                'MANAGER',
                'DIRECTOR',
                'ADMIN'
            )
        )
);

CREATE TABLE factors (
    factor_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    assessment_id BIGINT NOT NULL
        REFERENCES assessments(assessment_id),
    factor_code VARCHAR(30) NOT NULL,
    category VARCHAR(20) NOT NULL,
    origin VARCHAR(10) NOT NULL,
    description TEXT NOT NULL,
    impact SMALLINT NOT NULL,
    confidence NUMERIC(4,3) NOT NULL,
    evidence_reference TEXT NOT NULL,
    owner_department VARCHAR(120) NOT NULL,
    identified_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    active BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT valid_factor_category
        CHECK (
            category IN (
                'STRENGTH',
                'WEAKNESS',
                'OPPORTUNITY',
                'THREAT'
            )
        ),

    CONSTRAINT valid_factor_origin
        CHECK (origin IN ('INTERNAL', 'EXTERNAL')),

    CONSTRAINT correct_factor_origin
        CHECK (
            (category IN ('STRENGTH', 'WEAKNESS')
                AND origin = 'INTERNAL')
            OR
            (category IN ('OPPORTUNITY', 'THREAT')
                AND origin = 'EXTERNAL')
        ),

    CONSTRAINT valid_impact
        CHECK (impact BETWEEN 1 AND 5),

    CONSTRAINT valid_confidence
        CHECK (confidence BETWEEN 0 AND 1),

    CONSTRAINT nonempty_factor_description
        CHECK (LENGTH(TRIM(description)) > 0),

    CONSTRAINT nonempty_evidence
        CHECK (LENGTH(TRIM(evidence_reference)) > 0),

    UNIQUE (assessment_id, factor_code)
);

CREATE TABLE strategies (
    strategy_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    assessment_id BIGINT NOT NULL
        REFERENCES assessments(assessment_id),
    strategy_code VARCHAR(80) NOT NULL,
    strategy_type VARCHAR(2) NOT NULL,
    strategy_title VARCHAR(200) NOT NULL,
    strategy_description TEXT NOT NULL,
    expected_benefit SMALLINT NOT NULL,
    implementation_cost NUMERIC(14,2) NOT NULL,
    feasibility NUMERIC(4,3) NOT NULL,
    strategy_status VARCHAR(20) NOT NULL DEFAULT 'PROPOSED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_strategy_type
        CHECK (strategy_type IN ('SO', 'WO', 'ST', 'WT')),

    CONSTRAINT valid_strategy_benefit
        CHECK (expected_benefit BETWEEN 1 AND 10),

    CONSTRAINT valid_implementation_cost
        CHECK (implementation_cost > 0),

    CONSTRAINT valid_feasibility
        CHECK (feasibility BETWEEN 0 AND 1),

    CONSTRAINT valid_strategy_status
        CHECK (
            strategy_status IN (
                'PROPOSED',
                'UNDER_REVIEW',
                'APPROVED',
                'REJECTED',
                'IMPLEMENTED'
            )
        ),

    UNIQUE (assessment_id, strategy_code)
);

CREATE TABLE strategy_factors (
    strategy_id BIGINT NOT NULL
        REFERENCES strategies(strategy_id) ON DELETE CASCADE,
    factor_id BIGINT NOT NULL
        REFERENCES factors(factor_id),
    factor_position SMALLINT NOT NULL,

    PRIMARY KEY (strategy_id, factor_id),

    CONSTRAINT valid_factor_position
        CHECK (factor_position IN (1, 2)),

    UNIQUE (strategy_id, factor_position)
);

CREATE TABLE strategy_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    strategy_id BIGINT NOT NULL
        REFERENCES strategies(strategy_id),
    reviewer_id BIGINT NOT NULL
        REFERENCES reviewers(reviewer_id),
    decision VARCHAR(20) NOT NULL,
    justification TEXT NOT NULL,
    decided_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_decision
        CHECK (
            decision IN (
                'APPROVE',
                'REJECT'
            )
        ),

    CONSTRAINT nonempty_justification
        CHECK (LENGTH(TRIM(justification)) > 0),

    UNIQUE (strategy_id, reviewer_id)
);

CREATE TABLE strategy_implementation (
    implementation_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    strategy_id BIGINT NOT NULL UNIQUE
        REFERENCES strategies(strategy_id),
    allocated_budget NUMERIC(14,2) NOT NULL,
    actual_expenditure NUMERIC(14,2) NOT NULL DEFAULT 0,
    start_date DATE NOT NULL,
    target_date DATE NOT NULL,
    completion_date DATE,
    progress NUMERIC(5,2) NOT NULL DEFAULT 0,

    CONSTRAINT valid_allocated_budget
        CHECK (allocated_budget > 0),

    CONSTRAINT valid_actual_expenditure
        CHECK (actual_expenditure >= 0),

    CONSTRAINT valid_implementation_dates
        CHECK (target_date >= start_date),

    CONSTRAINT valid_progress
        CHECK (progress BETWEEN 0 AND 100),

    CONSTRAINT valid_completion_date
        CHECK (
            completion_date IS NULL
            OR completion_date >= start_date
        )
);

-- Indexes support assessment filtering and category reporting.

CREATE INDEX idx_factors_assessment_category
    ON factors(assessment_id, category)
    WHERE active = TRUE;

CREATE INDEX idx_factors_priority
    ON factors(
        assessment_id,
        ((impact * confidence))
    )
    WHERE active = TRUE;

CREATE INDEX idx_strategies_assessment_status
    ON strategies(assessment_id, strategy_status);

CREATE INDEX idx_strategy_decisions_strategy
    ON strategy_decisions(strategy_id, decision);

CREATE INDEX idx_assessments_organization
    ON assessments(organization_id, assessment_period_start DESC);


-- Automatically validate the assessment associated with each
-- strategy factor. Both factors must belong to the same assessment.

CREATE OR REPLACE FUNCTION validate_strategy_factor()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    strategy_assessment BIGINT;
    factor_assessment BIGINT;
    strategy_type_value VARCHAR(2);
    factor_category_value VARCHAR(20);
BEGIN
    SELECT assessment_id, strategy_type
    INTO strategy_assessment, strategy_type_value
    FROM strategies
    WHERE strategy_id = NEW.strategy_id;

    SELECT assessment_id, category
    INTO factor_assessment, factor_category_value
    FROM factors
    WHERE factor_id = NEW.factor_id;

    IF strategy_assessment IS DISTINCT FROM factor_assessment THEN
        RAISE EXCEPTION
            'Strategy and factor must belong to the same assessment';
    END IF;

    IF NEW.factor_position = 1 AND
       factor_category_value <>
       CASE strategy_type_value
           WHEN 'SO' THEN 'STRENGTH'
           WHEN 'WO' THEN 'WEAKNESS'
           WHEN 'ST' THEN 'STRENGTH'
           WHEN 'WT' THEN 'WEAKNESS'
       END THEN

        RAISE EXCEPTION
            'Invalid first factor for strategy type %',
            strategy_type_value;
    END IF;

    IF NEW.factor_position = 2 AND
       factor_category_value <>
       CASE strategy_type_value
           WHEN 'SO' THEN 'OPPORTUNITY'
           WHEN 'WO' THEN 'OPPORTUNITY'
           WHEN 'ST' THEN 'THREAT'
           WHEN 'WT' THEN 'THREAT'
       END THEN

        RAISE EXCEPTION
            'Invalid second factor for strategy type %',
            strategy_type_value;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_strategy_factor
BEFORE INSERT OR UPDATE ON strategy_factors
FOR EACH ROW
EXECUTE FUNCTION validate_strategy_factor();


-- Restrict invalid strategy state transitions.

CREATE OR REPLACE FUNCTION validate_strategy_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.strategy_status = NEW.strategy_status THEN
        RETURN NEW;
    END IF;

    IF NOT (
        (OLD.strategy_status = 'PROPOSED'
            AND NEW.strategy_status = 'UNDER_REVIEW')
        OR
        (OLD.strategy_status = 'UNDER_REVIEW'
            AND NEW.strategy_status IN ('APPROVED', 'REJECTED'))
        OR
        (OLD.strategy_status = 'APPROVED'
            AND NEW.strategy_status = 'IMPLEMENTED')
    ) THEN
        RAISE EXCEPTION
            'Invalid strategy transition: % -> %',
            OLD.strategy_status,
            NEW.strategy_status;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_strategy_transition
BEFORE UPDATE OF strategy_status ON strategies
FOR EACH ROW
EXECUTE FUNCTION validate_strategy_transition();


-- Ensure only active authorized reviewers can submit decisions.
-- Decisions are accepted only during the review state.

CREATE OR REPLACE FUNCTION validate_strategy_decision()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    current_status VARCHAR(20);
    reviewer_active BOOLEAN;
BEGIN
    SELECT strategy_status
    INTO current_status
    FROM strategies
    WHERE strategy_id = NEW.strategy_id
    FOR UPDATE;

    SELECT active
    INTO reviewer_active
    FROM reviewers
    WHERE reviewer_id = NEW.reviewer_id;

    IF current_status <> 'UNDER_REVIEW' THEN
        RAISE EXCEPTION
            'Strategy must be under review before a decision';
    END IF;

    IF reviewer_active IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION
            'Reviewer is inactive or unavailable';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_strategy_decision
BEFORE INSERT ON strategy_decisions
FOR EACH ROW
EXECUTE FUNCTION validate_strategy_decision();


-- Strategy score uses benefit, feasibility and implementation cost.

CREATE OR REPLACE VIEW strategy_rankings AS
SELECT
    strategy_id,
    assessment_id,
    strategy_code,
    strategy_type,
    strategy_title,
    expected_benefit,
    implementation_cost,
    feasibility,
    ROUND(
        (
            expected_benefit * feasibility
            / implementation_cost
        )::NUMERIC,
        3
    ) AS priority_score,
    strategy_status
FROM strategies;


-- Aggregated SWOT factor report.

CREATE OR REPLACE VIEW swot_factor_report AS
SELECT
    a.assessment_id,
    a.assessment_name,
    f.category,
    COUNT(*) AS factor_count,
    ROUND(AVG(f.impact), 2) AS average_impact,
    ROUND(AVG(f.confidence), 3) AS average_confidence,
    ROUND(SUM(f.impact * f.confidence), 2)
        AS combined_priority
FROM assessments a
JOIN factors f
    ON f.assessment_id = a.assessment_id
WHERE f.active = TRUE
GROUP BY
    a.assessment_id,
    a.assessment_name,
    f.category;


-- Function determines whether a strategy satisfies the
-- resource and feasibility conditions.

CREATE OR REPLACE FUNCTION check_strategy_eligibility(
    p_strategy_id BIGINT,
    p_available_budget NUMERIC,
    p_minimum_feasibility NUMERIC DEFAULT 0.50
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    selected_strategy strategies%ROWTYPE;
BEGIN
    IF p_available_budget < 0 THEN
        RAISE EXCEPTION 'Budget cannot be negative';
    END IF;

    IF p_minimum_feasibility NOT BETWEEN 0 AND 1 THEN
        RAISE EXCEPTION 'Invalid feasibility threshold';
    END IF;

    SELECT *
    INTO selected_strategy
    FROM strategies
    WHERE strategy_id = p_strategy_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown strategy ID: %', p_strategy_id;
    END IF;

    RETURN
        selected_strategy.strategy_status = 'APPROVED'
        AND selected_strategy.implementation_cost
            <= p_available_budget
        AND selected_strategy.feasibility
            >= p_minimum_feasibility;
END;
$$;


-- Transactional decision-processing procedure.

CREATE OR REPLACE PROCEDURE process_strategy_decision(
    p_strategy_id BIGINT,
    p_reviewer_id BIGINT,
    p_decision VARCHAR(20),
    p_justification TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_decision NOT IN ('APPROVE', 'REJECT') THEN
        RAISE EXCEPTION 'Invalid decision';
    END IF;

    UPDATE strategies
    SET strategy_status = 'UNDER_REVIEW'
    WHERE strategy_id = p_strategy_id
      AND strategy_status = 'PROPOSED';

    INSERT INTO strategy_decisions (
        strategy_id,
        reviewer_id,
        decision,
        justification
    )
    VALUES (
        p_strategy_id,
        p_reviewer_id,
        p_decision,
        p_justification
    );

    UPDATE strategies
    SET strategy_status =
        CASE p_decision
            WHEN 'APPROVE' THEN 'APPROVED'
            WHEN 'REJECT' THEN 'REJECTED'
        END
    WHERE strategy_id = p_strategy_id
      AND strategy_status = 'UNDER_REVIEW';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Strategy decision processing failed';
    END IF;
END;
$$;


-- Sample organization and assessment.

INSERT INTO organizations (
    organization_name,
    industry
)
VALUES (
    'Enterprise Technology Services',
    'Information Technology'
);

INSERT INTO assessments (
    organization_id,
    assessment_name,
    assessment_scope,
    assessment_period_start,
    assessment_period_end,
    assessment_status
)
VALUES (
    1,
    'Enterprise Strategic Assessment 2026',
    'Technology operations and market positioning',
    '2026-01-01',
    '2026-12-31',
    'ACTIVE'
);

INSERT INTO reviewers (
    reviewer_name,
    email,
    department,
    reviewer_role
)
VALUES
(
    'Strategy Director',
    'strategy.director@example.org',
    'Strategy',
    'DIRECTOR'
),
(
    'Security Manager',
    'security.manager@example.org',
    'Security',
    'MANAGER'
),
(
    'Technology Analyst',
    'technology.analyst@example.org',
    'Technology',
    'ANALYST'
);

INSERT INTO factors (
    assessment_id,
    factor_code,
    category,
    origin,
    description,
    impact,
    confidence,
    evidence_reference,
    owner_department
)
VALUES
(
    1, 'S1', 'STRENGTH', 'INTERNAL',
    'Experienced technical workforce',
    5, 0.950, 'Workforce assessment',
    'Human Resources'
),
(
    1, 'S2', 'STRENGTH', 'INTERNAL',
    'Established enterprise customers',
    4, 0.900, 'Customer retention report',
    'Business Development'
),
(
    1, 'W1', 'WEAKNESS', 'INTERNAL',
    'Legacy infrastructure',
    5, 0.950, 'Infrastructure audit',
    'IT Operations'
),
(
    1, 'W2', 'WEAKNESS', 'INTERNAL',
    'Limited research funding',
    4, 0.850, 'Financial assessment',
    'Finance'
),
(
    1, 'O1', 'OPPORTUNITY', 'EXTERNAL',
    'Enterprise cloud adoption',
    5, 0.900, 'Market demand assessment',
    'Strategy'
),
(
    1, 'O2', 'OPPORTUNITY', 'EXTERNAL',
    'Cybersecurity market growth',
    4, 0.950, 'Industry market analysis',
    'Sales'
),
(
    1, 'T1', 'THREAT', 'EXTERNAL',
    'Increasing cyberattack frequency',
    5, 0.950, 'Threat intelligence assessment',
    'Security'
),
(
    1, 'T2', 'THREAT', 'EXTERNAL',
    'Aggressive market competition',
    4, 0.900, 'Competitor analysis',
    'Strategy'
);


-- Generate all valid TOWS combinations.
-- The two factor positions are validated by the trigger.

WITH combinations AS (
    SELECT
        s.assessment_id,
        'SO-' || s.factor_code || '-' || o.factor_code
            AS strategy_code,
        'SO'::VARCHAR(2) AS strategy_type,
        s.factor_id AS first_factor,
        o.factor_id AS second_factor,
        s.impact,
        s.confidence,
        o.impact AS second_impact,
        o.confidence AS second_confidence
    FROM factors s
    CROSS JOIN factors o
    WHERE s.assessment_id = 1
      AND o.assessment_id = 1
      AND s.category = 'STRENGTH'
      AND o.category = 'OPPORTUNITY'
      AND s.active AND o.active

    UNION ALL

    SELECT
        w.assessment_id,
        'WO-' || w.factor_code || '-' || o.factor_code,
        'WO',
        w.factor_id,
        o.factor_id,
        w.impact,
        w.confidence,
        o.impact,
        o.confidence
    FROM factors w
    CROSS JOIN factors o
    WHERE w.assessment_id = 1
      AND o.assessment_id = 1
      AND w.category = 'WEAKNESS'
      AND o.category = 'OPPORTUNITY'
      AND w.active AND o.active

    UNION ALL

    SELECT
        s.assessment_id,
        'ST-' || s.factor_code || '-' || t.factor_code,
        'ST',
        s.factor_id,
        t.factor_id,
        s.impact,
        s.confidence,
        t.impact,
        t.confidence
    FROM factors s
    CROSS JOIN factors t
    WHERE s.assessment_id = 1
      AND t.assessment_id = 1
      AND s.category = 'STRENGTH'
      AND t.category = 'THREAT'
      AND s.active AND t.active

    UNION ALL

    SELECT
        w.assessment_id,
        'WT-' || w.factor_code || '-' || t.factor_code,
        'WT',
        w.factor_id,
        t.factor_id,
        w.impact,
        w.confidence,
        t.impact,
        t.confidence
    FROM factors w
    CROSS JOIN factors t
    WHERE w.assessment_id = 1
      AND t.assessment_id = 1
      AND w.category = 'WEAKNESS'
      AND t.category = 'THREAT'
      AND w.active AND t.active
),
scored AS (
    SELECT
        *,
        GREATEST(
            1,
            LEAST(
                10,
                ROUND(
                    (
                        impact * confidence
                        + second_impact * second_confidence
                    ) * 2
                )::INTEGER
            )
        ) AS benefit,
        (
            confidence + second_confidence
        ) / 2 AS feasibility
    FROM combinations
)
INSERT INTO strategies (
    assessment_id,
    strategy_code,
    strategy_type,
    strategy_title,
    strategy_description,
    expected_benefit,
    implementation_cost,
    feasibility
)
SELECT
    assessment_id,
    strategy_code,
    strategy_type,
    strategy_code,
    'Strategic response derived from evidence-based SWOT factors',
    benefit,
    GREATEST(1, 11 - benefit),
    feasibility
FROM scored;


-- Associate the exact factors with each generated strategy.

INSERT INTO strategy_factors (
    strategy_id,
    factor_id,
    factor_position
)
SELECT
    s.strategy_id,
    f.factor_id,
    1
FROM strategies s
JOIN factors f
    ON f.assessment_id = s.assessment_id
   AND SPLIT_PART(s.strategy_code, '-', 2) = f.factor_code
WHERE s.assessment_id = 1;

INSERT INTO strategy_factors (
    strategy_id,
    factor_id,
    factor_position
)
SELECT
    s.strategy_id,
    f.factor_id,
    2
FROM strategies s
JOIN factors f
    ON f.assessment_id = s.assessment_id
   AND SPLIT_PART(s.strategy_code, '-', 3) = f.factor_code
WHERE s.assessment_id = 1;


-- Retrieve factors with calculated priorities.

SELECT
    factor_code,
    category,
    origin,
    description,
    impact,
    confidence,
    ROUND(impact * confidence, 2) AS priority
FROM factors
WHERE assessment_id = 1
  AND active = TRUE
ORDER BY category, priority DESC;


-- Category-level aggregation.

SELECT *
FROM swot_factor_report
WHERE assessment_id = 1
ORDER BY category;


-- Ranked TOWS strategies.

SELECT *
FROM strategy_rankings
WHERE assessment_id = 1
ORDER BY priority_score DESC;


-- Retrieve strategies and their contributing factors.

SELECT
    s.strategy_code,
    s.strategy_type,
    s.strategy_title,
    f.factor_code,
    f.category,
    sf.factor_position
FROM strategies s
JOIN strategy_factors sf
    ON sf.strategy_id = s.strategy_id
JOIN factors f
    ON f.factor_id = sf.factor_id
WHERE s.assessment_id = 1
ORDER BY s.strategy_code, sf.factor_position;


-- Transactional approval demonstration.

CALL process_strategy_decision(
    (
        SELECT strategy_id
        FROM strategies
        WHERE assessment_id = 1
        ORDER BY strategy_code
        LIMIT 1
    ),
    1,
    'APPROVE',
    'Strategic value and resource feasibility verified.'
);


-- Determine implementation eligibility.

SELECT
    strategy_code,
    strategy_status,
    check_strategy_eligibility(
        strategy_id,
        100000,
        0.50
    ) AS eligible_for_implementation
FROM strategies
WHERE assessment_id = 1
ORDER BY strategy_code;


-- Strategy implementation and budget reporting.

SELECT
    s.strategy_type,
    COUNT(*) AS strategy_count,
    SUM(s.implementation_cost) AS total_estimated_cost,
    ROUND(AVG(s.feasibility), 3) AS average_feasibility,
    ROUND(AVG(r.priority_score), 3) AS average_priority
FROM strategies s
JOIN strategy_rankings r
    ON r.strategy_id = s.strategy_id
GROUP BY s.strategy_type
ORDER BY s.strategy_type;


-- Demonstrate invalid factor rejection.
-- The nested block catches the expected constraint violation.

DO $$
BEGIN
    BEGIN
        INSERT INTO factors (
            assessment_id,
            factor_code,
            category,
            origin,
            description,
            impact,
            confidence,
            evidence_reference,
            owner_department
        )
        VALUES (
            1,
            'INVALID',
            'STRENGTH',
            'EXTERNAL',
            'Incorrect internal/external classification',
            5,
            0.90,
            'Validation test',
            'Testing'
        );

        RAISE EXCEPTION
            'Invalid factor was unexpectedly accepted';

    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'Invalid factor correctly rejected';
    END;
END;
$$;


COMMIT;
