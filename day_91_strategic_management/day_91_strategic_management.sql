-- ============================================================
-- STRATEGIC MANAGEMENT AND COMPETITIVE ADVANTAGE
-- PostgreSQL 15+
--
-- Relational enterprise strategic management system.
--
-- Includes:
-- 1. Organizational strategy and objectives
-- 2. PESTEL environmental scanning
-- 3. SWOT analysis
-- 4. Porter's Five Forces
-- 5. VRIO resource evaluation
-- 6. Strategic alternatives and evaluation
-- 7. Strategic decision policies
-- 8. Strategic initiative portfolios
-- 9. Budget and expenditure controls
-- 10. KPI monitoring
-- 11. Strategic risk management
-- 12. Executive reporting
-- 13. Transaction-controlled strategy selection
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS strategic_management;

SET search_path TO strategic_management, public;

-- ============================================================
-- ENUMERATED DOMAIN TYPES
-- ============================================================

CREATE TYPE swot_category AS ENUM (
    'STRENGTH',
    'WEAKNESS',
    'OPPORTUNITY',
    'THREAT'
);

CREATE TYPE pestel_category AS ENUM (
    'POLITICAL',
    'ECONOMIC',
    'SOCIAL',
    'TECHNOLOGICAL',
    'ENVIRONMENTAL',
    'LEGAL'
);

CREATE TYPE competitive_position AS ENUM (
    'COST_LEADERSHIP',
    'DIFFERENTIATION',
    'FOCUS',
    'HYBRID'
);

CREATE TYPE strategic_status AS ENUM (
    'PROPOSED',
    'APPROVED',
    'IMPLEMENTING',
    'COMPLETED',
    'SUSPENDED'
);

CREATE TYPE risk_severity AS ENUM (
    'LOW',
    'MEDIUM',
    'HIGH',
    'CRITICAL'
);

CREATE TYPE strategic_decision_status AS ENUM (
    'PENDING',
    'SELECTED',
    'REJECTED',
    'SUPERSEDED'
);

-- ============================================================
-- ORGANIZATIONS
-- ============================================================

CREATE TABLE organizations (
    organization_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_name VARCHAR(200) NOT NULL UNIQUE,

    industry VARCHAR(150) NOT NULL,

    vision TEXT NOT NULL,

    mission TEXT NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT organization_name_not_empty
        CHECK (LENGTH(TRIM(organization_name)) > 0)
);

-- ============================================================
-- STRATEGIC OBJECTIVES
-- ============================================================

CREATE TABLE strategic_objectives (
    objective_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id)
        ON DELETE RESTRICT,

    objective_code VARCHAR(30) NOT NULL,

    objective_name VARCHAR(200) NOT NULL,

    description TEXT NOT NULL,

    target_date DATE NOT NULL,

    priority SMALLINT NOT NULL DEFAULT 3,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT objective_priority_check
        CHECK (priority BETWEEN 1 AND 5),

    CONSTRAINT unique_organization_objective
        UNIQUE (organization_id, objective_code)
);

CREATE INDEX idx_objectives_organization_date
ON strategic_objectives(organization_id, target_date);

-- ============================================================
-- ORGANIZATIONAL RESOURCES
-- ============================================================

CREATE TABLE organizational_resources (
    resource_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    resource_name VARCHAR(200) NOT NULL,

    resource_type VARCHAR(100) NOT NULL,

    description TEXT NOT NULL,

    valuable BOOLEAN NOT NULL,

    rare BOOLEAN NOT NULL,

    inimitable BOOLEAN NOT NULL,

    organized BOOLEAN NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_resource_name
        UNIQUE (organization_id, resource_name)
);

-- ============================================================
-- VRIO EVALUATION FUNCTION
-- ============================================================

CREATE OR REPLACE FUNCTION evaluate_vrio(
    p_valuable BOOLEAN,
    p_rare BOOLEAN,
    p_inimitable BOOLEAN,
    p_organized BOOLEAN
)
RETURNS TEXT
LANGUAGE SQL
IMMUTABLE
PARALLEL SAFE
AS $$
    SELECT CASE
        WHEN NOT p_valuable
            THEN 'COMPETITIVE_DISADVANTAGE'
        WHEN NOT p_rare
            THEN 'COMPETITIVE_PARITY'
        WHEN NOT p_inimitable
            THEN 'TEMPORARY_ADVANTAGE'
        WHEN NOT p_organized
            THEN 'UNREALIZED_POTENTIAL'
        ELSE 'SUSTAINED_ADVANTAGE'
    END;
$$;

CREATE VIEW vrio_assessment AS
SELECT
    resource_id,
    organization_id,
    resource_name,
    valuable,
    rare,
    inimitable,
    organized,
    evaluate_vrio(
        valuable,
        rare,
        inimitable,
        organized
    ) AS competitive_implication
FROM organizational_resources;

-- ============================================================
-- PESTEL ENVIRONMENTAL ANALYSIS
-- ============================================================

CREATE TABLE environmental_factors (
    factor_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    category pestel_category NOT NULL,

    factor_name VARCHAR(200) NOT NULL,

    description TEXT NOT NULL,

    impact NUMERIC(5,2) NOT NULL,

    probability NUMERIC(5,2) NOT NULL,

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT impact_range
        CHECK (impact BETWEEN 0 AND 10),

    CONSTRAINT probability_range
        CHECK (probability BETWEEN 0 AND 10),

    CONSTRAINT unique_environmental_factor
        UNIQUE (organization_id, category, factor_name)
);

CREATE INDEX idx_environmental_category
ON environmental_factors(organization_id, category);

CREATE INDEX idx_environmental_impact
ON environmental_factors(impact DESC, probability DESC);

CREATE VIEW pestel_assessment AS
SELECT
    organization_id,
    category,
    COUNT(*) AS factor_count,
    ROUND(AVG(impact), 2) AS average_impact,
    ROUND(AVG(probability), 2) AS average_probability,
    ROUND(AVG(impact * probability / 10), 2)
        AS average_exposure
FROM environmental_factors
GROUP BY organization_id, category;

-- ============================================================
-- SWOT ANALYSIS
-- ============================================================

CREATE TABLE swot_factors (
    swot_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    category swot_category NOT NULL,

    description TEXT NOT NULL,

    importance NUMERIC(5,2) NOT NULL,

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT swot_importance_range
        CHECK (importance BETWEEN 0 AND 10)
);

CREATE INDEX idx_swot_organization_category
ON swot_factors(organization_id, category);

CREATE VIEW swot_matrix AS
SELECT
    organization_id,

    COUNT(*) FILTER (
        WHERE category = 'STRENGTH'
    ) AS strengths,

    COUNT(*) FILTER (
        WHERE category = 'WEAKNESS'
    ) AS weaknesses,

    COUNT(*) FILTER (
        WHERE category = 'OPPORTUNITY'
    ) AS opportunities,

    COUNT(*) FILTER (
        WHERE category = 'THREAT'
    ) AS threats,

    COALESCE(SUM(importance) FILTER (
        WHERE category = 'STRENGTH'
    ), 0) AS strength_score,

    COALESCE(SUM(importance) FILTER (
        WHERE category = 'WEAKNESS'
    ), 0) AS weakness_score,

    COALESCE(SUM(importance) FILTER (
        WHERE category = 'OPPORTUNITY'
    ), 0) AS opportunity_score,

    COALESCE(SUM(importance) FILTER (
        WHERE category = 'THREAT'
    ), 0) AS threat_score

FROM swot_factors
GROUP BY organization_id;

-- ============================================================
-- PORTER'S FIVE FORCES
-- ============================================================

CREATE TABLE competitive_forces (
    force_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    force_name VARCHAR(60) NOT NULL,

    intensity NUMERIC(5,2) NOT NULL,

    explanation TEXT NOT NULL,

    assessed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT force_name_valid CHECK (
        force_name IN (
            'COMPETITIVE_RIVALRY',
            'NEW_ENTRANTS',
            'SUBSTITUTES',
            'BUYER_POWER',
            'SUPPLIER_POWER'
        )
    ),

    CONSTRAINT force_intensity_range
        CHECK (intensity BETWEEN 0 AND 10),

    CONSTRAINT unique_organization_force
        UNIQUE (organization_id, force_name)
);

CREATE VIEW five_forces_assessment AS
SELECT
    organization_id,

    COUNT(*) AS assessed_forces,

    ROUND(AVG(intensity), 2) AS average_competitive_pressure,

    ROUND(10 - AVG(intensity), 2)
        AS industry_attractiveness

FROM competitive_forces
GROUP BY organization_id;

-- ============================================================
-- STRATEGIC ALTERNATIVES
-- ============================================================

CREATE TABLE strategic_alternatives (
    alternative_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    alternative_name VARCHAR(200) NOT NULL,

    position competitive_position NOT NULL,

    description TEXT NOT NULL,

    market_fit NUMERIC(5,2) NOT NULL,

    financial_return NUMERIC(5,2) NOT NULL,

    implementation_feasibility NUMERIC(5,2) NOT NULL,

    competitive_strength NUMERIC(5,2) NOT NULL,

    risk_score NUMERIC(5,2) NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT alternative_score_range CHECK (
        market_fit BETWEEN 0 AND 10
        AND financial_return BETWEEN 0 AND 10
        AND implementation_feasibility BETWEEN 0 AND 10
        AND competitive_strength BETWEEN 0 AND 10
        AND risk_score BETWEEN 0 AND 10
    ),

    CONSTRAINT unique_alternative
        UNIQUE (organization_id, alternative_name)
);

CREATE INDEX idx_alternative_organization
ON strategic_alternatives(organization_id);

-- ============================================================
-- STRATEGIC EVALUATION FUNCTION
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_strategy_score(
    p_market_fit NUMERIC,
    p_financial_return NUMERIC,
    p_feasibility NUMERIC,
    p_competitive_strength NUMERIC,
    p_risk NUMERIC
)
RETURNS NUMERIC
LANGUAGE SQL
IMMUTABLE
PARALLEL SAFE
AS $$
    SELECT ROUND(
        p_market_fit * 0.25
        + p_financial_return * 0.25
        + p_feasibility * 0.20
        + p_competitive_strength * 0.30
        - p_risk * 0.15,
        2
    );
$$;

CREATE VIEW strategic_alternative_ranking AS
SELECT
    alternative_id,
    organization_id,
    alternative_name,
    position,

    calculate_strategy_score(
        market_fit,
        financial_return,
        implementation_feasibility,
        competitive_strength,
        risk_score
    ) AS weighted_score,

    risk_score,

    implementation_feasibility

FROM strategic_alternatives;

-- ============================================================
-- STRATEGIC DECISION POLICIES
-- ============================================================

CREATE TABLE strategy_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    policy_name VARCHAR(150) NOT NULL,

    minimum_score NUMERIC(5,2) NOT NULL DEFAULT 3,

    maximum_risk NUMERIC(5,2) NOT NULL DEFAULT 8,

    minimum_feasibility NUMERIC(5,2) NOT NULL DEFAULT 4,

    active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT policy_score_range CHECK (
        minimum_score BETWEEN 0 AND 10
        AND maximum_risk BETWEEN 0 AND 10
        AND minimum_feasibility BETWEEN 0 AND 10
    ),

    CONSTRAINT unique_policy_name
        UNIQUE (organization_id, policy_name)
);

-- ============================================================
-- STRATEGIC DECISIONS
-- ============================================================

CREATE TABLE strategic_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    alternative_id BIGINT NOT NULL
        REFERENCES strategic_alternatives(alternative_id),

    policy_id BIGINT NOT NULL
        REFERENCES strategy_policies(policy_id),

    decision_status strategic_decision_status NOT NULL DEFAULT 'PENDING',

    evaluated_score NUMERIC(7,2) NOT NULL,

    decision_reason TEXT NOT NULL,

    decided_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT decision_score_range
        CHECK (evaluated_score BETWEEN -2 AND 10),

    CONSTRAINT unique_policy_alternative
        UNIQUE (policy_id, alternative_id)
);

CREATE UNIQUE INDEX idx_one_selected_strategy
ON strategic_decisions(organization_id)
WHERE decision_status = 'SELECTED';

-- ============================================================
-- STRATEGIC INITIATIVE PORTFOLIO
-- ============================================================

CREATE TABLE strategic_initiatives (
    initiative_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    objective_id BIGINT
        REFERENCES strategic_objectives(objective_id),

    initiative_code VARCHAR(40) NOT NULL,

    initiative_name VARCHAR(200) NOT NULL,

    owner VARCHAR(150) NOT NULL,

    approved_budget NUMERIC(15,2) NOT NULL,

    actual_spending NUMERIC(15,2) NOT NULL DEFAULT 0,

    status strategic_status NOT NULL DEFAULT 'PROPOSED',

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_initiative_budget
        CHECK (approved_budget > 0),

    CONSTRAINT valid_actual_spending
        CHECK (
            actual_spending >= 0
            AND actual_spending <= approved_budget
        ),

    CONSTRAINT unique_initiative_code
        UNIQUE (organization_id, initiative_code)
);

CREATE INDEX idx_initiative_status
ON strategic_initiatives(organization_id, status);

-- ============================================================
-- INITIATIVE STATUS TRANSITION VALIDATION
-- ============================================================

CREATE OR REPLACE FUNCTION validate_initiative_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.status = OLD.status THEN
        RETURN NEW;
    END IF;

    IF NOT (
        (OLD.status = 'PROPOSED'
            AND NEW.status IN ('APPROVED', 'SUSPENDED'))

        OR

        (OLD.status = 'APPROVED'
            AND NEW.status IN ('IMPLEMENTING', 'SUSPENDED'))

        OR

        (OLD.status = 'IMPLEMENTING'
            AND NEW.status IN ('COMPLETED', 'SUSPENDED'))

        OR

        (OLD.status = 'SUSPENDED'
            AND NEW.status IN ('APPROVED', 'IMPLEMENTING'))
    ) THEN

        RAISE EXCEPTION
            'Invalid initiative transition: % to %',
            OLD.status,
            NEW.status;

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_initiative_transition
BEFORE UPDATE OF status
ON strategic_initiatives
FOR EACH ROW
EXECUTE FUNCTION validate_initiative_transition();

-- ============================================================
-- INITIATIVE BUDGET INTEGRITY
-- ============================================================

CREATE OR REPLACE FUNCTION enforce_initiative_budget()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.actual_spending > NEW.approved_budget THEN
        RAISE EXCEPTION
            'Actual spending cannot exceed approved budget.';
    END IF;

    IF NEW.actual_spending < OLD.actual_spending THEN
        RAISE EXCEPTION
            'Actual spending cannot be reduced through an update.';
    END IF;

    IF NEW.actual_spending > OLD.actual_spending
       AND NEW.status <> 'IMPLEMENTING' THEN

        RAISE EXCEPTION
            'Expenses can only be recorded for implementing initiatives.';

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_initiative_budget
BEFORE UPDATE OF actual_spending
ON strategic_initiatives
FOR EACH ROW
EXECUTE FUNCTION enforce_initiative_budget();

-- ============================================================
-- INITIATIVE EXPENDITURE TRANSACTIONS
-- ============================================================

CREATE TABLE initiative_expenses (
    expense_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    initiative_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(initiative_id),

    expense_reference VARCHAR(80) NOT NULL UNIQUE,

    amount NUMERIC(15,2) NOT NULL,

    description TEXT NOT NULL,

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_expense
        CHECK (amount > 0)
);

CREATE INDEX idx_expenses_initiative
ON initiative_expenses(initiative_id, recorded_at DESC);

-- ============================================================
-- EXPENSE RECORDING FUNCTION
-- ============================================================

CREATE OR REPLACE FUNCTION record_initiative_expense(
    p_initiative_id BIGINT,
    p_reference VARCHAR(80),
    p_amount NUMERIC(15,2),
    p_description TEXT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_initiative strategic_initiatives%ROWTYPE;
    v_expense_id BIGINT;
BEGIN
    IF p_amount IS NULL OR p_amount <= 0 THEN
        RAISE EXCEPTION 'Expense amount must be positive.';
    END IF;

    IF LENGTH(TRIM(p_reference)) = 0
       OR LENGTH(TRIM(p_description)) = 0 THEN
        RAISE EXCEPTION
            'Expense reference and description are required.';
    END IF;

    SELECT *
    INTO v_initiative
    FROM strategic_initiatives
    WHERE initiative_id = p_initiative_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Initiative not found.';
    END IF;

    IF v_initiative.status <> 'IMPLEMENTING' THEN
        RAISE EXCEPTION
            'Initiative must be implementing before recording expenses.';
    END IF;

    IF v_initiative.actual_spending + p_amount
       > v_initiative.approved_budget THEN

        RAISE EXCEPTION 'Initiative budget exceeded.';
    END IF;

    INSERT INTO initiative_expenses (
        initiative_id,
        expense_reference,
        amount,
        description
    )
    VALUES (
        p_initiative_id,
        p_reference,
        p_amount,
        p_description
    )
    RETURNING expense_id INTO v_expense_id;

    UPDATE strategic_initiatives
    SET actual_spending = actual_spending + p_amount
    WHERE initiative_id = p_initiative_id;

    RETURN v_expense_id;
END;
$$;

-- ============================================================
-- STRATEGIC KPIs
-- ============================================================

CREATE TABLE strategic_kpis (
    kpi_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    objective_id BIGINT
        REFERENCES strategic_objectives(objective_id),

    kpi_name VARCHAR(200) NOT NULL,

    measurement_unit VARCHAR(60) NOT NULL,

    target_value NUMERIC(15,4) NOT NULL,

    actual_value NUMERIC(15,4) NOT NULL,

    higher_is_better BOOLEAN NOT NULL DEFAULT TRUE,

    reporting_period DATE NOT NULL,

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_kpi_target
        CHECK (target_value > 0),

    CONSTRAINT nonnegative_kpi_actual
        CHECK (actual_value >= 0),

    CONSTRAINT unique_kpi_period
        UNIQUE (organization_id, kpi_name, reporting_period)
);

CREATE INDEX idx_kpi_period
ON strategic_kpis(organization_id, reporting_period DESC);

CREATE VIEW strategic_kpi_performance AS
SELECT
    kpi_id,
    organization_id,
    kpi_name,
    measurement_unit,
    target_value,
    actual_value,
    higher_is_better,
    reporting_period,

    ROUND(
        actual_value / NULLIF(target_value, 0) * 100,
        2
    ) AS achievement_percentage,

    CASE
        WHEN higher_is_better AND actual_value >= target_value
            THEN 'ON_TARGET'

        WHEN NOT higher_is_better AND actual_value <= target_value
            THEN 'ON_TARGET'

        ELSE 'BELOW_TARGET'
    END AS performance_status

FROM strategic_kpis;

-- ============================================================
-- STRATEGIC RISK MANAGEMENT
-- ============================================================

CREATE TABLE strategic_risks (
    risk_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),

    risk_name VARCHAR(200) NOT NULL,

    risk_category VARCHAR(100) NOT NULL,

    probability NUMERIC(5,2) NOT NULL,

    impact NUMERIC(5,2) NOT NULL,

    mitigation TEXT NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT risk_probability_range
        CHECK (probability BETWEEN 0 AND 10),

    CONSTRAINT risk_impact_range
        CHECK (impact BETWEEN 0 AND 10)
);

CREATE INDEX idx_strategic_risk_exposure
ON strategic_risks(organization_id, probability DESC, impact DESC);

CREATE VIEW strategic_risk_register AS
SELECT
    risk_id,
    organization_id,
    risk_name,
    risk_category,
    probability,
    impact,
    ROUND(probability * impact / 10, 2) AS exposure,

    CASE
        WHEN probability * impact / 10 >= 8
            THEN 'CRITICAL'

        WHEN probability * impact / 10 >= 6
            THEN 'HIGH'

        WHEN probability * impact / 10 >= 3
            THEN 'MEDIUM'

        ELSE 'LOW'
    END AS severity,

    mitigation

FROM strategic_risks;

-- ============================================================
-- STRATEGIC DECISION EVALUATION PROCEDURE
-- ============================================================

CREATE OR REPLACE PROCEDURE evaluate_strategic_alternatives(
    p_organization_id BIGINT,
    p_policy_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_policy strategy_policies%ROWTYPE;
    v_alternative RECORD;
    v_selected_id BIGINT;
    v_selected_score NUMERIC(7,2);
BEGIN
    SELECT *
    INTO v_policy
    FROM strategy_policies
    WHERE policy_id = p_policy_id
      AND organization_id = p_organization_id
      AND active = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active strategic policy not found.';
    END IF;

    -- Replace prior decisions made under this policy.
    UPDATE strategic_decisions
    SET decision_status = 'SUPERSEDED'
    WHERE organization_id = p_organization_id
      AND policy_id = p_policy_id
      AND decision_status IN ('SELECTED', 'PENDING');

    FOR v_alternative IN
        SELECT
            a.alternative_id,
            a.alternative_name,
            a.market_fit,
            a.financial_return,
            a.implementation_feasibility,
            a.competitive_strength,
            a.risk_score,

            calculate_strategy_score(
                a.market_fit,
                a.financial_return,
                a.implementation_feasibility,
                a.competitive_strength,
                a.risk_score
            ) AS score

        FROM strategic_alternatives a

        WHERE a.organization_id = p_organization_id

        ORDER BY score DESC, a.alternative_id
    LOOP

        INSERT INTO strategic_decisions (
            organization_id,
            alternative_id,
            policy_id,
            decision_status,
            evaluated_score,
            decision_reason
        )
        VALUES (
            p_organization_id,
            v_alternative.alternative_id,
            p_policy_id,

            CASE
                WHEN v_alternative.score >= v_policy.minimum_score
                 AND v_alternative.risk_score <= v_policy.maximum_risk
                 AND v_alternative.implementation_feasibility
                     >= v_policy.minimum_feasibility
                    THEN 'PENDING'::strategic_decision_status
                ELSE 'REJECTED'::strategic_decision_status
            END,

            v_alternative.score,

            CASE
                WHEN v_alternative.score < v_policy.minimum_score
                    THEN 'Score below policy minimum.'

                WHEN v_alternative.risk_score > v_policy.maximum_risk
                    THEN 'Risk exceeds policy maximum.'

                WHEN v_alternative.implementation_feasibility
                     < v_policy.minimum_feasibility
                    THEN 'Insufficient implementation feasibility.'

                ELSE 'Meets strategic decision policy.'
            END
        );

        IF v_alternative.score >= v_policy.minimum_score
           AND v_alternative.risk_score <= v_policy.maximum_risk
           AND v_alternative.implementation_feasibility
               >= v_policy.minimum_feasibility THEN

            IF v_selected_id IS NULL THEN
                v_selected_id := v_alternative.alternative_id;
                v_selected_score := v_alternative.score;
            END IF;
        END IF;

    END LOOP;

    IF v_selected_id IS NULL THEN
        RAISE EXCEPTION
            'No strategic alternative satisfies the active policy.';
    END IF;

    UPDATE strategic_decisions
    SET
        decision_status = 'SELECTED',
        decision_reason = 'Highest-ranked eligible strategic alternative.'
    WHERE organization_id = p_organization_id
      AND policy_id = p_policy_id
      AND alternative_id = v_selected_id;

END;
$$;

-- ============================================================
-- EXECUTIVE STRATEGIC REPORT
-- ============================================================

CREATE OR REPLACE VIEW executive_strategy_report AS
SELECT
    o.organization_id,
    o.organization_name,
    o.industry,

    o.vision,
    o.mission,

    (
        SELECT COUNT(*)
        FROM strategic_objectives so
        WHERE so.organization_id = o.organization_id
    ) AS objective_count,

    (
        SELECT COUNT(*)
        FROM organizational_resources r
        WHERE r.organization_id = o.organization_id
    ) AS resource_count,

    (
        SELECT COUNT(*)
        FROM strategic_initiatives i
        WHERE i.organization_id = o.organization_id
    ) AS initiative_count,

    (
        SELECT COUNT(*)
        FROM strategic_risks r
        WHERE r.organization_id = o.organization_id
    ) AS risk_count,

    (
        SELECT COUNT(*)
        FROM strategic_kpi_performance k
        WHERE k.organization_id = o.organization_id
          AND k.performance_status = 'ON_TARGET'
    ) AS achieved_kpi_count,

    (
        SELECT alternative_name
        FROM strategic_decisions d
        JOIN strategic_alternatives a
            ON a.alternative_id = d.alternative_id
        WHERE d.organization_id = o.organization_id
          AND d.decision_status = 'SELECTED'
        ORDER BY d.decided_at DESC
        LIMIT 1
    ) AS selected_strategy

FROM organizations o;

-- ============================================================
-- SAMPLE ORGANIZATION
-- ============================================================

INSERT INTO organizations (
    organization_name,
    industry,
    vision,
    mission
)
VALUES (
    'Apex Digital Systems',
    'Enterprise Technology',
    'Become a trusted global enterprise technology provider.',
    'Deliver secure, innovative and scalable digital services.'
);

-- ============================================================
-- STRATEGIC OBJECTIVES
-- ============================================================

INSERT INTO strategic_objectives (
    organization_id,
    objective_code,
    objective_name,
    description,
    target_date,
    priority
)
VALUES
(
    1,
    'OBJ-001',
    'Market Expansion',
    'Increase enterprise market share.',
    '2027-12-31',
    5
),
(
    1,
    'OBJ-002',
    'Profitability Improvement',
    'Improve operating profitability.',
    '2027-12-31',
    5
),
(
    1,
    'OBJ-003',
    'Technology Differentiation',
    'Develop proprietary technology capabilities.',
    '2027-12-31',
    4
),
(
    1,
    'OBJ-004',
    'Customer Retention',
    'Improve enterprise customer retention.',
    '2027-12-31',
    4
);

-- ============================================================
-- ENVIRONMENTAL ANALYSIS DATA
-- ============================================================

INSERT INTO environmental_factors (
    organization_id,
    category,
    factor_name,
    description,
    impact,
    probability
)
VALUES
(
    1,
    'TECHNOLOGICAL',
    'Cloud Adoption',
    'Increasing enterprise cloud infrastructure adoption.',
    9,
    8
),
(
    1,
    'LEGAL',
    'Data Protection Regulation',
    'Increasing data protection and compliance obligations.',
    8,
    9
),
(
    1,
    'ECONOMIC',
    'Economic Uncertainty',
    'Potential reduction in enterprise technology expenditure.',
    7,
    6
),
(
    1,
    'SOCIAL',
    'Digital Skills Demand',
    'Increasing demand for specialized digital skills.',
    7,
    8
),
(
    1,
    'POLITICAL',
    'Technology Policy',
    'Government policies influencing technology investments.',
    6,
    7
),
(
    1,
    'ENVIRONMENTAL',
    'Data Centre Energy Consumption',
    'Environmental pressure on infrastructure energy consumption.',
    6,
    6
);

-- ============================================================
-- SWOT FACTORS
-- ============================================================

INSERT INTO swot_factors (
    organization_id,
    category,
    description,
    importance
)
VALUES
(
    1,
    'STRENGTH',
    'Experienced engineering workforce.',
    9
),
(
    1,
    'STRENGTH',
    'Proprietary cybersecurity capabilities.',
    9
),
(
    1,
    'WEAKNESS',
    'Limited international distribution.',
    6
),
(
    1,
    'WEAKNESS',
    'High dependence on specialized personnel.',
    5
),
(
    1,
    'OPPORTUNITY',
    'Growing demand for enterprise cloud security.',
    9
),
(
    1,
    'OPPORTUNITY',
    'Increasing digital transformation expenditure.',
    8
),
(
    1,
    'THREAT',
    'Aggressive global competitors.',
    8
),
(
    1,
    'THREAT',
    'Rapid technology substitution.',
    7
);

-- ============================================================
-- VRIO RESOURCES
-- ============================================================

INSERT INTO organizational_resources (
    organization_id,
    resource_name,
    resource_type,
    description,
    valuable,
    rare,
    inimitable,
    organized
)
VALUES
(
    1,
    'Proprietary Security Platform',
    'TECHNOLOGY',
    'Internally developed enterprise cybersecurity platform.',
    TRUE,
    TRUE,
    TRUE,
    TRUE
),
(
    1,
    'Specialized Engineering Knowledge',
    'HUMAN_CAPITAL',
    'Specialized technical knowledge and organizational expertise.',
    TRUE,
    TRUE,
    TRUE,
    FALSE
),
(
    1,
    'Standard Office Infrastructure',
    'PHYSICAL',
    'Ordinary office facilities and equipment.',
    TRUE,
    FALSE,
    FALSE,
    TRUE
),
(
    1,
    'Enterprise Customer Relationships',
    'INTANGIBLE',
    'Established enterprise customer relationships.',
    TRUE,
    TRUE,
    FALSE,
    TRUE
);

-- ============================================================
-- FIVE FORCES
-- ============================================================

INSERT INTO competitive_forces (
    organization_id,
    force_name,
    intensity,
    explanation
)
VALUES
(
    1,
    'COMPETITIVE_RIVALRY',
    8,
    'High rivalry among enterprise technology providers.'
),
(
    1,
    'NEW_ENTRANTS',
    5,
    'Moderate entry barriers due to technology and expertise.'
),
(
    1,
    'SUBSTITUTES',
    6,
    'Alternative technology solutions create substitution pressure.'
),
(
    1,
    'BUYER_POWER',
    7,
    'Large enterprise buyers have substantial negotiating power.'
),
(
    1,
    'SUPPLIER_POWER',
    5,
    'Moderate bargaining power among infrastructure suppliers.'
);

-- ============================================================
-- STRATEGIC ALTERNATIVES
-- ============================================================

INSERT INTO strategic_alternatives (
    organization_id,
    alternative_name,
    position,
    description,
    market_fit,
    financial_return,
    implementation_feasibility,
    competitive_strength,
    risk_score
)
VALUES
(
    1,
    'Enterprise Differentiation',
    'DIFFERENTIATION',
    'Compete through security innovation and differentiated services.',
    9, 8, 8, 9, 3
),
(
    1,
    'Low-Cost Market Expansion',
    'COST_LEADERSHIP',
    'Compete through lower operating and service delivery costs.',
    7, 9, 7, 6, 5
),
(
    1,
    'Specialized Cybersecurity Focus',
    'FOCUS',
    'Concentrate on specialized enterprise cybersecurity markets.',
    9, 8, 9, 9, 2
),
(
    1,
    'Hybrid Digital Strategy',
    'HYBRID',
    'Combine selected cost efficiencies with differentiated services.',
    8, 8, 7, 8, 4
);

-- ============================================================
-- STRATEGIC POLICY
-- ============================================================

INSERT INTO strategy_policies (
    organization_id,
    policy_name,
    minimum_score,
    maximum_risk,
    minimum_feasibility,
    active
)
VALUES (
    1,
    'Enterprise Strategy Selection Policy',
    3,
    8,
    4,
    TRUE
);

-- ============================================================
-- STRATEGIC INITIATIVES
-- ============================================================

INSERT INTO strategic_initiatives (
    organization_id,
    objective_id,
    initiative_code,
    initiative_name,
    owner,
    approved_budget,
    actual_spending,
    status
)
VALUES
(
    1,
    1,
    'STR-001',
    'Cybersecurity Market Expansion',
    'Chief Strategy Officer',
    300000,
    0,
    'PROPOSED'
),
(
    1,
    2,
    'STR-002',
    'Operational Cost Optimization',
    'Chief Operating Officer',
    200000,
    0,
    'PROPOSED'
),
(
    1,
    3,
    'STR-003',
    'Proprietary Technology Development',
    'Chief Technology Officer',
    250000,
    0,
    'PROPOSED'
);

-- ============================================================
-- STRATEGIC KPI RECORDS
-- ============================================================

INSERT INTO strategic_kpis (
    organization_id,
    objective_id,
    kpi_name,
    measurement_unit,
    target_value,
    actual_value,
    higher_is_better,
    reporting_period
)
VALUES
(
    1,
    1,
    'Market Share Growth',
    'Percentage',
    15,
    11,
    TRUE,
    '2026-11-30'
),
(
    1,
    4,
    'Customer Retention',
    'Percentage',
    95,
    97,
    TRUE,
    '2026-11-30'
),
(
    1,
    2,
    'Operating Cost Index',
    'Index',
    90,
    95,
    FALSE,
    '2026-11-30'
),
(
    1,
    3,
    'Technology Delivery',
    'Percentage',
    80,
    82,
    TRUE,
    '2026-11-30'
);

-- ============================================================
-- STRATEGIC RISK RECORDS
-- ============================================================

INSERT INTO strategic_risks (
    organization_id,
    risk_name,
    risk_category,
    probability,
    impact,
    mitigation
)
VALUES
(
    1,
    'Regulatory Compliance Exposure',
    'LEGAL',
    8,
    9,
    'Strengthen compliance governance and monitoring.'
),
(
    1,
    'Competitive Price Pressure',
    'MARKET',
    7,
    6,
    'Develop differentiated enterprise services.'
),
(
    1,
    'Technology Obsolescence',
    'TECHNOLOGICAL',
    6,
    8,
    'Maintain structured technology investment and review.'
),
(
    1,
    'Specialized Talent Shortage',
    'OPERATIONAL',
    7,
    7,
    'Strengthen knowledge retention and workforce development.'
);

COMMIT;

-- ============================================================
-- TRANSACTIONAL STRATEGY SELECTION
-- ============================================================

BEGIN;

CALL evaluate_strategic_alternatives(1, 1);

COMMIT;

-- ============================================================
-- INITIATIVE LIFECYCLE EXECUTION
-- ============================================================

BEGIN;

UPDATE strategic_initiatives
SET status = 'APPROVED'
WHERE initiative_id = 1
  AND status = 'PROPOSED';

UPDATE strategic_initiatives
SET status = 'IMPLEMENTING'
WHERE initiative_id = 1
  AND status = 'APPROVED';

SELECT record_initiative_expense(
    1,
    'EXP-STR-001',
    75000,
    'Initial cybersecurity market expansion expenditure.'
);

COMMIT;

-- ============================================================
-- RETRIEVAL QUERIES
-- ============================================================

-- Organizational strategy.
SELECT
    organization_name,
    industry,
    vision,
    mission
FROM organizations;

-- Strategic objectives.
SELECT
    objective_code,
    objective_name,
    target_date,
    priority
FROM strategic_objectives
WHERE organization_id = 1
ORDER BY priority DESC, target_date;

-- Environmental factors and exposure.
SELECT
    factor_name,
    category,
    impact,
    probability,
    ROUND(impact * probability / 10, 2) AS exposure
FROM environmental_factors
WHERE organization_id = 1
ORDER BY exposure DESC;

-- ============================================================
-- SWOT REPORTING
-- ============================================================

SELECT
    organization_id,
    category,
    COUNT(*) AS factor_count,
    SUM(importance) AS total_importance,
    ROUND(AVG(importance), 2) AS average_importance
FROM swot_factors
WHERE organization_id = 1
GROUP BY organization_id, category
ORDER BY category;

SELECT *
FROM swot_matrix
WHERE organization_id = 1;

-- ============================================================
-- PESTEL REPORTING
-- ============================================================

SELECT *
FROM pestel_assessment
WHERE organization_id = 1
ORDER BY average_exposure DESC;

-- ============================================================
-- FIVE FORCES REPORTING
-- ============================================================

SELECT *
FROM five_forces_assessment
WHERE organization_id = 1;

SELECT
    force_name,
    intensity,
    explanation
FROM competitive_forces
WHERE organization_id = 1
ORDER BY intensity DESC;

-- ============================================================
-- VRIO REPORTING
-- ============================================================

SELECT
    resource_name,
    valuable,
    rare,
    inimitable,
    organized,
    competitive_implication
FROM vrio_assessment
WHERE organization_id = 1
ORDER BY resource_name;

SELECT
    resource_name
FROM vrio_assessment
WHERE organization_id = 1
  AND competitive_implication = 'SUSTAINED_ADVANTAGE';

-- ============================================================
-- STRATEGIC ALTERNATIVE RANKING
-- ============================================================

SELECT
    alternative_name,
    position,
    weighted_score
FROM strategic_alternative_ranking
WHERE organization_id = 1
ORDER BY weighted_score DESC;

-- ============================================================
-- STRATEGIC DECISION REPORT
-- ============================================================

SELECT
    a.alternative_name,
    a.position,
    d.evaluated_score,
    d.decision_status,
    d.decision_reason
FROM strategic_decisions d
JOIN strategic_alternatives a
    ON a.alternative_id = d.alternative_id
WHERE d.organization_id = 1
ORDER BY d.evaluated_score DESC;

-- ============================================================
-- INITIATIVE PORTFOLIO REPORT
-- ============================================================

SELECT
    initiative_code,
    initiative_name,
    owner,
    status,
    approved_budget,
    actual_spending,
    approved_budget - actual_spending AS remaining_budget,
    ROUND(
        actual_spending / approved_budget * 100,
        2
    ) AS budget_utilization_percentage
FROM strategic_initiatives
WHERE organization_id = 1
ORDER BY approved_budget DESC;

-- ============================================================
-- EXPENDITURE AGGREGATION
-- ============================================================

SELECT
    i.initiative_name,
    COUNT(e.expense_id) AS expense_count,
    COALESCE(SUM(e.amount), 0) AS total_expenses
FROM strategic_initiatives i
LEFT JOIN initiative_expenses e
    ON e.initiative_id = i.initiative_id
WHERE i.organization_id = 1
GROUP BY i.initiative_id, i.initiative_name;

-- ============================================================
-- KPI PERFORMANCE REPORT
-- ============================================================

SELECT
    kpi_name,
    target_value,
    actual_value,
    achievement_percentage,
    performance_status
FROM strategic_kpi_performance
WHERE organization_id = 1
ORDER BY achievement_percentage DESC;

-- ============================================================
-- RISK PRIORITIZATION
-- ============================================================

SELECT
    risk_name,
    risk_category,
    probability,
    impact,
    exposure,
    severity,
    mitigation
FROM strategic_risk_register
WHERE organization_id = 1
ORDER BY exposure DESC;

-- ============================================================
-- CTE: INTEGRATED STRATEGIC POSITION
-- ============================================================

WITH environmental_position AS (
    SELECT
        organization_id,
        ROUND(AVG(impact * probability / 10), 2)
            AS environmental_exposure
    FROM environmental_factors
    GROUP BY organization_id
),

resource_position AS (
    SELECT
        organization_id,
        COUNT(*) FILTER (
            WHERE evaluate_vrio(
                valuable, rare, inimitable, organized
            ) = 'SUSTAINED_ADVANTAGE'
        ) AS sustained_advantage_count
    FROM organizational_resources
    GROUP BY organization_id
),

competitive_position AS (
    SELECT
        organization_id,
        ROUND(AVG(intensity), 2)
            AS competitive_pressure
    FROM competitive_forces
    GROUP BY organization_id
)

SELECT
    o.organization_name,
    e.environmental_exposure,
    r.sustained_advantage_count,
    c.competitive_pressure
FROM organizations o
LEFT JOIN environmental_position e
    ON e.organization_id = o.organization_id
LEFT JOIN resource_position r
    ON r.organization_id = o.organization_id
LEFT JOIN competitive_position c
    ON c.organization_id = o.organization_id
WHERE o.organization_id = 1;

-- ============================================================
-- ELIGIBILITY DETERMINATION
-- ============================================================

SELECT
    a.alternative_name,

    calculate_strategy_score(
        a.market_fit,
        a.financial_return,
        a.implementation_feasibility,
        a.competitive_strength,
        a.risk_score
    ) AS score,

    CASE
        WHEN calculate_strategy_score(
            a.market_fit,
            a.financial_return,
            a.implementation_feasibility,
            a.competitive_strength,
            a.risk_score
        ) >= p.minimum_score

        AND a.risk_score <= p.maximum_risk

        AND a.implementation_feasibility
            >= p.minimum_feasibility

        THEN 'ELIGIBLE'

        ELSE 'INELIGIBLE'
    END AS eligibility

FROM strategic_alternatives a
JOIN strategy_policies p
    ON p.organization_id = a.organization_id
WHERE a.organization_id = 1
  AND p.active = TRUE;

-- ============================================================
-- EXECUTIVE REPORT
-- ============================================================

SELECT *
FROM executive_strategy_report
WHERE organization_id = 1;

-- ============================================================
-- VALIDATION: DETECT INCOMPLETE FIVE FORCES ASSESSMENTS
-- ============================================================

SELECT
    o.organization_name,
    COUNT(cf.force_id) AS assessed_force_count,

    CASE
        WHEN COUNT(cf.force_id) = 5
            THEN 'COMPLETE'
        ELSE 'INCOMPLETE'
    END AS assessment_status

FROM organizations o
LEFT JOIN competitive_forces cf
    ON cf.organization_id = o.organization_id
GROUP BY o.organization_id, o.organization_name;

-- ============================================================
-- VALIDATION: INITIATIVE BUDGET CONSUMPTION
-- ============================================================

SELECT
    initiative_code,
    approved_budget,
    actual_spending,

    CASE
        WHEN actual_spending > approved_budget
            THEN 'BUDGET BREACH'
        WHEN actual_spending = approved_budget
            THEN 'FULLY UTILIZED'
        ELSE 'WITHIN BUDGET'
    END AS budget_status

FROM strategic_initiatives
WHERE organization_id = 1;

-- ============================================================
-- VALIDATION: STRATEGIC OBJECTIVES WITHOUT INITIATIVES
-- ============================================================

SELECT
    so.objective_code,
    so.objective_name
FROM strategic_objectives so
LEFT JOIN strategic_initiatives si
    ON si.objective_id = so.objective_id
WHERE so.organization_id = 1
  AND si.initiative_id IS NULL;

-- ============================================================
-- DATABASE PERFORMANCE MAINTENANCE
-- ============================================================

ANALYZE organizations;
ANALYZE strategic_objectives;
ANALYZE environmental_factors;
ANALYZE swot_factors;
ANALYZE strategic_alternatives;
ANALYZE strategic_initiatives;
ANALYZE strategic_kpis;
ANALYZE strategic_risks;
