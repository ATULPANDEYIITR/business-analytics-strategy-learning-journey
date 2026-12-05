-- ============================================================
-- BUSINESS STRATEGY MANAGEMENT AND EVALUATION SYSTEM
-- PostgreSQL 14+
--
-- Strategic alternatives:
-- 1. Cost Leadership
-- 2. Differentiation
-- 3. Focus
--
-- Supports:
-- Market analysis, capabilities, strategic initiatives,
-- investment evaluation, approval governance, KPIs,
-- scenario analysis, and portfolio reporting.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS business_strategy;

SET search_path TO business_strategy, public;

-- ------------------------------------------------------------
-- 1. Domain types
-- ------------------------------------------------------------

CREATE TYPE strategy_type AS ENUM (
    'COST_LEADERSHIP',
    'DIFFERENTIATION',
    'FOCUS'
);

CREATE TYPE strategy_status AS ENUM (
    'PROPOSED',
    'EVALUATED',
    'APPROVED',
    'REJECTED',
    'IMPLEMENTED',
    'SUSPENDED'
);

CREATE TYPE approval_decision AS ENUM (
    'APPROVE',
    'REJECT',
    'HOLD'
);

CREATE TYPE risk_level AS ENUM (
    'LOW',
    'MEDIUM',
    'HIGH'
);

-- ------------------------------------------------------------
-- 2. Organizational structure
-- ------------------------------------------------------------

CREATE TABLE organizations (
    organization_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_name VARCHAR(150) NOT NULL UNIQUE,
    industry VARCHAR(100) NOT NULL,
    annual_revenue NUMERIC(18,2) NOT NULL
        CHECK (annual_revenue >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE market_segments (
    segment_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    segment_name VARCHAR(120) NOT NULL UNIQUE,
    estimated_size BIGINT NOT NULL
        CHECK (estimated_size > 0),
    growth_rate NUMERIC(5,2) NOT NULL
        CHECK (growth_rate BETWEEN 0 AND 100),
    price_sensitivity NUMERIC(5,2) NOT NULL
        CHECK (price_sensitivity BETWEEN 0 AND 100),
    differentiation_demand NUMERIC(5,2) NOT NULL
        CHECK (differentiation_demand BETWEEN 0 AND 100),
    competitive_intensity NUMERIC(5,2) NOT NULL
        CHECK (competitive_intensity BETWEEN 0 AND 100),
    profitability NUMERIC(5,2) NOT NULL
        CHECK (profitability BETWEEN 0 AND 100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE organizational_capabilities (
    capability_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id)
        ON DELETE CASCADE,
    operational_efficiency NUMERIC(5,2) NOT NULL
        CHECK (operational_efficiency BETWEEN 0 AND 100),
    innovation NUMERIC(5,2) NOT NULL
        CHECK (innovation BETWEEN 0 AND 100),
    brand_strength NUMERIC(5,2) NOT NULL
        CHECK (brand_strength BETWEEN 0 AND 100),
    customer_relationships NUMERIC(5,2) NOT NULL
        CHECK (customer_relationships BETWEEN 0 AND 100),
    financial_capacity NUMERIC(5,2) NOT NULL
        CHECK (financial_capacity BETWEEN 0 AND 100),
    specialization NUMERIC(5,2) NOT NULL
        CHECK (specialization BETWEEN 0 AND 100),
    assessed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (organization_id)
);

-- ------------------------------------------------------------
-- 3. Strategic initiatives
-- ------------------------------------------------------------

CREATE TABLE strategic_initiatives (
    strategy_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    segment_id BIGINT NOT NULL
        REFERENCES market_segments(segment_id),
    strategy_name VARCHAR(150) NOT NULL,
    strategy_category strategy_type NOT NULL,
    description TEXT NOT NULL,
    investment_required NUMERIC(18,2) NOT NULL
        CHECK (investment_required >= 0),
    expected_margin NUMERIC(5,2) NOT NULL
        CHECK (expected_margin BETWEEN 0 AND 100),
    execution_risk NUMERIC(5,2) NOT NULL
        CHECK (execution_risk BETWEEN 0 AND 100),
    market_coverage NUMERIC(5,2) NOT NULL
        CHECK (market_coverage BETWEEN 0 AND 100),
    competitive_advantage NUMERIC(5,2) NOT NULL
        CHECK (competitive_advantage BETWEEN 0 AND 100),
    status strategy_status NOT NULL DEFAULT 'PROPOSED',
    proposed_by VARCHAR(120) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (organization_id, strategy_name)
);

CREATE TABLE strategy_dependencies (
    strategy_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(strategy_id)
        ON DELETE CASCADE,
    dependency_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(strategy_id),
    PRIMARY KEY (strategy_id, dependency_id),
    CHECK (strategy_id <> dependency_id)
);

-- ------------------------------------------------------------
-- 4. Evaluation policies
-- ------------------------------------------------------------

CREATE TABLE evaluation_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    policy_name VARCHAR(120) NOT NULL,
    investment_budget NUMERIC(18,2) NOT NULL
        CHECK (investment_budget > 0),
    minimum_score NUMERIC(5,2) NOT NULL
        CHECK (minimum_score BETWEEN 0 AND 100),
    minimum_capability_fit NUMERIC(5,2) NOT NULL
        CHECK (minimum_capability_fit BETWEEN 0 AND 100),
    requires_financial_approval BOOLEAN NOT NULL DEFAULT TRUE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (organization_id, policy_name)
);

CREATE TABLE evaluation_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    policy_id BIGINT NOT NULL
        REFERENCES evaluation_policies(policy_id),
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    evaluation_name VARCHAR(150) NOT NULL,
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    evaluated_by VARCHAR(120) NOT NULL,
    scenario_growth_adjustment NUMERIC(5,2) NOT NULL DEFAULT 0
        CHECK (scenario_growth_adjustment BETWEEN -100 AND 100)
);

CREATE TABLE strategy_evaluations (
    evaluation_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    run_id BIGINT NOT NULL
        REFERENCES evaluation_runs(run_id)
        ON DELETE CASCADE,
    strategy_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(strategy_id),
    capability_fit NUMERIC(7,2) NOT NULL
        CHECK (capability_fit BETWEEN 0 AND 100),
    market_fit NUMERIC(7,2) NOT NULL
        CHECK (market_fit BETWEEN 0 AND 100),
    advantage_score NUMERIC(7,2) NOT NULL
        CHECK (advantage_score BETWEEN 0 AND 100),
    risk_adjustment NUMERIC(7,2) NOT NULL
        CHECK (risk_adjustment BETWEEN 0 AND 100),
    final_score NUMERIC(7,2) NOT NULL
        CHECK (final_score BETWEEN 0 AND 100),
    financially_feasible BOOLEAN NOT NULL,
    eligible BOOLEAN NOT NULL,
    risk risk_level NOT NULL,
    UNIQUE (run_id, strategy_id)
);

-- ------------------------------------------------------------
-- 5. Approval governance
-- ------------------------------------------------------------

CREATE TABLE decision_makers (
    decision_maker_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    organizational_role VARCHAR(100) NOT NULL,
    can_approve_investment BOOLEAN NOT NULL DEFAULT FALSE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE strategy_approvals (
    approval_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    strategy_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(strategy_id),
    decision_maker_id BIGINT NOT NULL
        REFERENCES decision_makers(decision_maker_id),
    decision approval_decision NOT NULL,
    justification TEXT NOT NULL,
    decided_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (strategy_id)
);

CREATE TABLE strategy_audit_log (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    strategy_id BIGINT
        REFERENCES strategic_initiatives(strategy_id),
    action VARCHAR(100) NOT NULL,
    previous_status strategy_status,
    new_status strategy_status,
    performed_by VARCHAR(120) NOT NULL,
    details TEXT,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- 6. Performance measurement
-- ------------------------------------------------------------

CREATE TABLE strategic_kpis (
    kpi_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    strategy_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(strategy_id)
        ON DELETE CASCADE,
    kpi_name VARCHAR(120) NOT NULL,
    baseline NUMERIC(18,4) NOT NULL,
    target NUMERIC(18,4) NOT NULL,
    actual NUMERIC(18,4),
    measurement_unit VARCHAR(40) NOT NULL,
    measurement_date DATE NOT NULL,
    UNIQUE (strategy_id, kpi_name, measurement_date)
);

-- ------------------------------------------------------------
-- 7. Indexes
-- ------------------------------------------------------------

CREATE INDEX idx_strategies_organization
    ON strategic_initiatives(organization_id);

CREATE INDEX idx_strategies_category
    ON strategic_initiatives(strategy_category);

CREATE INDEX idx_strategies_status
    ON strategic_initiatives(status);

CREATE INDEX idx_strategies_segment
    ON strategic_initiatives(segment_id);

CREATE INDEX idx_evaluations_run_score
    ON strategy_evaluations(run_id, final_score DESC);

CREATE INDEX idx_approvals_decision
    ON strategy_approvals(decision);

CREATE INDEX idx_kpis_measurement
    ON strategic_kpis(strategy_id, measurement_date DESC);

CREATE INDEX idx_audit_strategy_time
    ON strategy_audit_log(strategy_id, recorded_at DESC);

-- ------------------------------------------------------------
-- 8. Audit trigger
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION record_strategy_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;

    IF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO strategy_audit_log (
            strategy_id,
            action,
            previous_status,
            new_status,
            performed_by,
            details
        )
        VALUES (
            NEW.strategy_id,
            'STATUS_CHANGE',
            OLD.status,
            NEW.status,
            current_user,
            'Strategic initiative state transition'
        );
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_strategy_changes
BEFORE UPDATE ON strategic_initiatives
FOR EACH ROW
EXECUTE FUNCTION record_strategy_changes();

-- ------------------------------------------------------------
-- 9. Prevent unauthorized strategy approval
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_strategy_approval()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status strategy_status;
    v_authorized BOOLEAN;
    v_eligible BOOLEAN;
BEGIN
    SELECT status
    INTO v_status
    FROM strategic_initiatives
    WHERE strategy_id = NEW.strategy_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Strategic initiative does not exist';
    END IF;

    IF v_status <> 'EVALUATED' THEN
        RAISE EXCEPTION
            'Only evaluated initiatives can receive a decision';
    END IF;

    SELECT can_approve_investment AND active
    INTO v_authorized
    FROM decision_makers
    WHERE decision_maker_id = NEW.decision_maker_id;

    IF NOT FOUND OR NOT v_authorized THEN
        RAISE EXCEPTION
            'Decision maker lacks investment approval authority';
    END IF;

    IF NEW.decision = 'APPROVE' THEN
        SELECT EXISTS (
            SELECT 1
            FROM strategy_evaluations e
            JOIN evaluation_runs r
                ON r.run_id = e.run_id
            JOIN evaluation_policies p
                ON p.policy_id = r.policy_id
            WHERE e.strategy_id = NEW.strategy_id
              AND e.eligible = TRUE
              AND p.active = TRUE
              AND e.final_score >= p.minimum_score
              AND e.capability_fit >= p.minimum_capability_fit
        )
        INTO v_eligible;

        IF NOT v_eligible THEN
            RAISE EXCEPTION
                'Strategy does not satisfy approval policy';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_strategy_approval
BEFORE INSERT ON strategy_approvals
FOR EACH ROW
EXECUTE FUNCTION validate_strategy_approval();

-- ------------------------------------------------------------
-- 10. Calculate strategic capability fit
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_capability_fit(
    p_strategy_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_type strategy_type;
    v_organization BIGINT;
    v_fit NUMERIC;
BEGIN
    SELECT strategy_category, organization_id
    INTO v_type, v_organization
    FROM strategic_initiatives
    WHERE strategy_id = p_strategy_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Strategy not found';
    END IF;

    SELECT
        CASE v_type
            WHEN 'COST_LEADERSHIP' THEN
                (operational_efficiency + financial_capacity) / 2

            WHEN 'DIFFERENTIATION' THEN
                (innovation + brand_strength
                    + customer_relationships) / 3

            WHEN 'FOCUS' THEN
                (specialization + customer_relationships) / 2
        END
    INTO v_fit
    FROM organizational_capabilities
    WHERE organization_id = v_organization;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Organizational capability assessment is missing';
    END IF;

    RETURN ROUND(v_fit, 2);
END;
$$;

-- ------------------------------------------------------------
-- 11. Calculate market fit
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_market_fit(
    p_strategy_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_type strategy_type;
    v_coverage NUMERIC;
    v_advantage NUMERIC;
    v_result NUMERIC;
BEGIN
    SELECT
        s.strategy_category,
        s.market_coverage,
        s.competitive_advantage,
        CASE s.strategy_category
            WHEN 'COST_LEADERSHIP' THEN
                m.price_sensitivity * 0.40
                + m.profitability * 0.20
                + s.market_coverage * 0.20
                + 20

            WHEN 'DIFFERENTIATION' THEN
                m.differentiation_demand * 0.45
                + m.profitability * 0.25
                + m.growth_rate * 0.15
                + s.market_coverage * 0.15

            WHEN 'FOCUS' THEN
                m.differentiation_demand * 0.25
                + m.price_sensitivity * 0.15
                + m.profitability * 0.30
                + s.competitive_advantage * 0.30
        END
    INTO v_type, v_coverage, v_advantage, v_result
    FROM strategic_initiatives s
    JOIN market_segments m
        ON m.segment_id = s.segment_id
    WHERE s.strategy_id = p_strategy_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Strategy or associated market segment not found';
    END IF;

    RETURN ROUND(
        GREATEST(0, LEAST(100, v_result)),
        2
    );
END;
$$;

-- ------------------------------------------------------------
-- 12. Evaluate one strategy
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION evaluate_strategy(
    p_run_id BIGINT,
    p_strategy_id BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_strategy strategic_initiatives%ROWTYPE;
    v_policy evaluation_policies%ROWTYPE;
    v_fit NUMERIC;
    v_market NUMERIC;
    v_advantage NUMERIC;
    v_risk_adjustment NUMERIC;
    v_score NUMERIC;
    v_feasible BOOLEAN;
    v_eligible BOOLEAN;
    v_risk risk_level;
    v_run_organization BIGINT;
    v_policy_id BIGINT;
    v_result_id BIGINT;
BEGIN
    SELECT organization_id, policy_id
    INTO v_run_organization, v_policy_id
    FROM evaluation_runs
    WHERE run_id = p_run_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Evaluation run not found';
    END IF;

    SELECT *
    INTO v_strategy
    FROM strategic_initiatives
    WHERE strategy_id = p_strategy_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Strategy not found';
    END IF;

    IF v_strategy.organization_id <> v_run_organization THEN
        RAISE EXCEPTION
            'Strategy and evaluation organization do not match';
    END IF;

    IF v_strategy.status NOT IN ('PROPOSED', 'EVALUATED') THEN
        RAISE EXCEPTION
            'Strategy is not available for evaluation';
    END IF;

    SELECT *
    INTO v_policy
    FROM evaluation_policies
    WHERE policy_id = v_policy_id
      AND organization_id = v_run_organization
      AND active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active evaluation policy not found';
    END IF;

    v_fit := calculate_capability_fit(p_strategy_id);
    v_market := calculate_market_fit(p_strategy_id);

    v_advantage :=
        v_strategy.competitive_advantage * 0.60
        + v_market * 0.40;

    SELECT
        v_strategy.execution_risk * 0.35
        + m.competitive_intensity * 0.20
    INTO v_risk_adjustment
    FROM market_segments m
    WHERE m.segment_id = v_strategy.segment_id;

    v_score := GREATEST(
        0,
        LEAST(
            100,
            v_fit * 0.30
            + v_market * 0.30
            + v_advantage * 0.40
            - v_risk_adjustment * 0.25
        )
    );

    v_feasible :=
        v_strategy.investment_required
        <= v_policy.investment_budget;

    v_eligible :=
        v_feasible
        AND v_fit >= v_policy.minimum_capability_fit
        AND v_score >= v_policy.minimum_score;

    v_risk := CASE
        WHEN v_strategy.execution_risk >= 70
            THEN 'HIGH'::risk_level
        WHEN v_strategy.execution_risk >= 35
            THEN 'MEDIUM'::risk_level
        ELSE 'LOW'::risk_level
    END;

    INSERT INTO strategy_evaluations (
        run_id,
        strategy_id,
        capability_fit,
        market_fit,
        advantage_score,
        risk_adjustment,
        final_score,
        financially_feasible,
        eligible,
        risk
    )
    VALUES (
        p_run_id,
        p_strategy_id,
        v_fit,
        v_market,
        v_advantage,
        v_risk_adjustment,
        ROUND(v_score, 2),
        v_feasible,
        v_eligible,
        v_risk
    )
    RETURNING evaluation_id INTO v_result_id;

    UPDATE strategic_initiatives
    SET status = 'EVALUATED'
    WHERE strategy_id = p_strategy_id;

    RETURN v_result_id;
END;
$$;

-- ------------------------------------------------------------
-- 13. Portfolio eligibility view
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW strategy_eligibility_report AS
SELECT
    e.evaluation_id,
    e.run_id,
    s.strategy_id,
    s.strategy_name,
    s.strategy_category,
    m.segment_name,
    e.capability_fit,
    e.market_fit,
    e.advantage_score,
    e.risk_adjustment,
    e.final_score,
    e.financially_feasible,
    e.eligible,
    e.risk,
    s.investment_required,
    s.status
FROM strategy_evaluations e
JOIN strategic_initiatives s
    ON s.strategy_id = e.strategy_id
JOIN market_segments m
    ON m.segment_id = s.segment_id;

-- ------------------------------------------------------------
-- 14. Approval and implementation procedure
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE approve_strategy(
    p_strategy_id BIGINT,
    p_decision_maker_id BIGINT,
    p_decision approval_decision,
    p_justification TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_justification IS NULL
       OR LENGTH(TRIM(p_justification)) < 10 THEN
        RAISE EXCEPTION
            'A meaningful decision justification is required';
    END IF;

    INSERT INTO strategy_approvals (
        strategy_id,
        decision_maker_id,
        decision,
        justification
    )
    VALUES (
        p_strategy_id,
        p_decision_maker_id,
        p_decision,
        p_justification
    );

    UPDATE strategic_initiatives
    SET status = CASE p_decision
        WHEN 'APPROVE' THEN 'APPROVED'::strategy_status
        WHEN 'REJECT' THEN 'REJECTED'::strategy_status
        WHEN 'HOLD' THEN 'EVALUATED'::strategy_status
    END
    WHERE strategy_id = p_strategy_id;
END;
$$;

CREATE OR REPLACE PROCEDURE implement_strategy(
    p_strategy_id BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE strategic_initiatives
    SET status = 'IMPLEMENTED'
    WHERE strategy_id = p_strategy_id
      AND status = 'APPROVED';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Only approved strategies can be implemented';
    END IF;
END;
$$;

COMMIT;

-- ============================================================
-- 15. SAMPLE DATA
-- ============================================================

BEGIN;

INSERT INTO organizations (
    organization_name,
    industry,
    annual_revenue
)
VALUES (
    'Apex Technology Systems',
    'Enterprise Technology',
    50000000
);

INSERT INTO market_segments (
    segment_name,
    estimated_size,
    growth_rate,
    price_sensitivity,
    differentiation_demand,
    competitive_intensity,
    profitability
)
VALUES
(
    'Mass Market',
    1000000,
    12,
    85,
    35,
    75,
    55
),
(
    'Premium Technology',
    250000,
    22,
    30,
    90,
    55,
    85
),
(
    'Specialized Enterprise',
    100000,
    18,
    45,
    80,
    40,
    90
);

INSERT INTO organizational_capabilities (
    organization_id,
    operational_efficiency,
    innovation,
    brand_strength,
    customer_relationships,
    financial_capacity,
    specialization
)
VALUES (
    1,
    85,
    90,
    75,
    80,
    85,
    95
);

INSERT INTO strategic_initiatives (
    organization_id,
    segment_id,
    strategy_name,
    strategy_category,
    description,
    investment_required,
    expected_margin,
    execution_risk,
    market_coverage,
    competitive_advantage,
    proposed_by
)
VALUES
(
    1,
    1,
    'Operational Cost Optimization',
    'COST_LEADERSHIP',
    'Improve process efficiency, procurement, scale, and unit economics.',
    400000,
    15,
    35,
    95,
    85,
    'Operations Director'
),
(
    1,
    2,
    'Premium Product Innovation',
    'DIFFERENTIATION',
    'Develop differentiated products using innovation and premium services.',
    600000,
    35,
    45,
    75,
    90,
    'Product Director'
),
(
    1,
    3,
    'Enterprise Niche Specialization',
    'FOCUS',
    'Serve a specialized enterprise segment through tailored solutions.',
    250000,
    30,
    25,
    35,
    88,
    'Strategy Director'
),
(
    1,
    2,
    'Capital Intensive Expansion',
    'DIFFERENTIATION',
    'Expand premium infrastructure beyond available investment capacity.',
    2000000,
    40,
    70,
    85,
    90,
    'Expansion Director'
);

INSERT INTO evaluation_policies (
    organization_id,
    policy_name,
    investment_budget,
    minimum_score,
    minimum_capability_fit,
    requires_financial_approval
)
VALUES (
    1,
    'Annual Strategy Investment Policy',
    1000000,
    40,
    30,
    TRUE
);

INSERT INTO decision_makers (
    full_name,
    organizational_role,
    can_approve_investment
)
VALUES
(
    'Chief Strategy Officer',
    'Chief Strategy Officer',
    TRUE
),
(
    'Finance Director',
    'Finance Director',
    TRUE
),
(
    'Business Analyst',
    'Business Analyst',
    FALSE
);

INSERT INTO evaluation_runs (
    policy_id,
    organization_id,
    evaluation_name,
    evaluated_by,
    scenario_growth_adjustment
)
VALUES (
    1,
    1,
    'Annual Competitive Strategy Assessment',
    'Strategy Planning Department',
    0
);

-- ------------------------------------------------------------
-- 16. Run strategic evaluations
-- ------------------------------------------------------------

DO $$
DECLARE
    v_strategy RECORD;
BEGIN
    FOR v_strategy IN
        SELECT strategy_id
        FROM strategic_initiatives
        WHERE organization_id = 1
        ORDER BY strategy_id
    LOOP
        PERFORM evaluate_strategy(1, v_strategy.strategy_id);
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 17. Retrieval and comparison
-- ------------------------------------------------------------

SELECT
    strategy_name,
    strategy_category,
    segment_name,
    investment_required,
    final_score,
    risk,
    financially_feasible,
    eligible
FROM strategy_eligibility_report
WHERE run_id = 1
ORDER BY eligible DESC, final_score DESC;

-- ------------------------------------------------------------
-- 18. Strategic category aggregation
-- ------------------------------------------------------------

SELECT
    strategy_category,
    COUNT(*) AS strategy_count,
    ROUND(AVG(final_score), 2) AS average_score,
    ROUND(MAX(final_score), 2) AS maximum_score,
    COUNT(*) FILTER (
        WHERE eligible = TRUE
    ) AS eligible_count,
    SUM(investment_required) AS total_proposed_investment
FROM strategy_eligibility_report
WHERE run_id = 1
GROUP BY strategy_category
ORDER BY average_score DESC;

-- ------------------------------------------------------------
-- 19. Investment feasibility analysis
-- ------------------------------------------------------------

SELECT
    strategy_name,
    investment_required,
    financially_feasible,
    eligible,
    CASE
        WHEN NOT financially_feasible
            THEN 'Budget exceeded'
        WHEN NOT eligible
            THEN 'Capability or score requirement failed'
        ELSE 'Eligible for governance approval'
    END AS eligibility_reason
FROM strategy_eligibility_report
WHERE run_id = 1;

-- ------------------------------------------------------------
-- 20. Approval workflow
-- ------------------------------------------------------------

-- Only an eligible initiative can receive an approval decision.
CALL approve_strategy(
    1,
    1,
    'APPROVE',
    'Operational efficiency and investment requirements are satisfied.'
);

-- Implementation requires prior approval.
CALL implement_strategy(1);

-- ------------------------------------------------------------
-- 21. Record strategic KPIs
-- ------------------------------------------------------------

INSERT INTO strategic_kpis (
    strategy_id,
    kpi_name,
    baseline,
    target,
    actual,
    measurement_unit,
    measurement_date
)
VALUES
(
    1,
    'Unit Operating Cost',
    100,
    80,
    90,
    'Index',
    CURRENT_DATE
),
(
    2,
    'Customer Retention',
    75,
    90,
    84,
    'Percentage',
    CURRENT_DATE
),
(
    3,
    'Target Segment Market Share',
    10,
    25,
    18,
    'Percentage',
    CURRENT_DATE
);

-- ------------------------------------------------------------
-- 22. KPI performance reporting
-- ------------------------------------------------------------

SELECT
    s.strategy_name,
    k.kpi_name,
    k.baseline,
    k.target,
    k.actual,
    k.measurement_unit,
    CASE
        WHEN k.actual IS NULL THEN 'NOT MEASURED'
        WHEN k.kpi_name = 'Unit Operating Cost'
             AND k.actual <= k.target
            THEN 'TARGET ACHIEVED'
        WHEN k.kpi_name <> 'Unit Operating Cost'
             AND k.actual >= k.target
            THEN 'TARGET ACHIEVED'
        ELSE 'TARGET NOT ACHIEVED'
    END AS performance_status
FROM strategic_kpis k
JOIN strategic_initiatives s
    ON s.strategy_id = k.strategy_id
ORDER BY s.strategy_id;

-- ------------------------------------------------------------
-- 23. CTE: rank strategies within the evaluation run
-- ------------------------------------------------------------

WITH ranked_strategies AS (
    SELECT
        strategy_name,
        strategy_category,
        final_score,
        eligible,
        ROW_NUMBER() OVER (
            PARTITION BY strategy_category
            ORDER BY final_score DESC
        ) AS category_rank
    FROM strategy_eligibility_report
    WHERE run_id = 1
)
SELECT *
FROM ranked_strategies
ORDER BY category_rank, final_score DESC;

-- ------------------------------------------------------------
-- 24. Approval audit report
-- ------------------------------------------------------------

SELECT
    s.strategy_name,
    d.full_name,
    d.organizational_role,
    a.decision,
    a.justification,
    a.decided_at
FROM strategy_approvals a
JOIN strategic_initiatives s
    ON s.strategy_id = a.strategy_id
JOIN decision_makers d
    ON d.decision_maker_id = a.decision_maker_id;

SELECT
    strategy_id,
    action,
    previous_status,
    new_status,
    performed_by,
    recorded_at
FROM strategy_audit_log
ORDER BY recorded_at DESC;

-- ------------------------------------------------------------
-- 25. Dependency integrity reporting
-- ------------------------------------------------------------

SELECT
    s.strategy_name,
    dependency.strategy_name AS required_strategy
FROM strategy_dependencies d
JOIN strategic_initiatives s
    ON s.strategy_id = d.strategy_id
JOIN strategic_initiatives dependency
    ON dependency.strategy_id = d.dependency_id;

-- ------------------------------------------------------------
-- 26. Negative validation test
-- ------------------------------------------------------------

DO $$
BEGIN
    BEGIN
        INSERT INTO strategic_initiatives (
            organization_id,
            segment_id,
            strategy_name,
            strategy_category,
            description,
            investment_required,
            expected_margin,
            execution_risk,
            market_coverage,
            competitive_advantage,
            proposed_by
        )
        VALUES (
            1,
            1,
            'Invalid Negative Investment',
            'FOCUS',
            'This record must fail validation.',
            -100,
            30,
            20,
            30,
            80,
            'Test'
        );

        RAISE EXCEPTION
            'Negative investment validation failed';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE
                'Negative investment correctly rejected';
    END;
END;
$$;

-- ------------------------------------------------------------
-- 27. Final organizational dashboard
-- ------------------------------------------------------------

SELECT
    o.organization_name,
    COUNT(DISTINCT s.strategy_id) AS total_strategies,
    COUNT(DISTINCT s.strategy_id) FILTER (
        WHERE s.status = 'APPROVED'
    ) AS approved_strategies,
    COUNT(DISTINCT s.strategy_id) FILTER (
        WHERE s.status = 'IMPLEMENTED'
    ) AS implemented_strategies,
    COUNT(DISTINCT e.strategy_id) FILTER (
        WHERE e.eligible = TRUE
    ) AS eligible_strategies,
    ROUND(AVG(e.final_score), 2) AS average_strategy_score,
    SUM(s.investment_required) AS total_proposed_investment
FROM organizations o
LEFT JOIN strategic_initiatives s
    ON s.organization_id = o.organization_id
LEFT JOIN strategy_evaluations e
    ON e.strategy_id = s.strategy_id
GROUP BY o.organization_id, o.organization_name;
