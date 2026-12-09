-- ============================================================
-- STRATEGIC DECISION-MAKING DATABASE
-- Frameworks for Complex Business Decisions
-- PostgreSQL 15+
--
-- Implements:
-- Multi-criteria decision analysis
-- Financial and risk evaluation
-- Scenario analysis
-- Stakeholder approvals
-- Governance policies
-- Controlled state transitions
-- Decision eligibility and audit history
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS strategic_decisions;

SET search_path TO strategic_decisions, public;

-- ------------------------------------------------------------
-- 1. DOMAIN TYPES
-- ------------------------------------------------------------

CREATE TYPE decision_status AS ENUM (
    'DRAFT',
    'EVALUATING',
    'REVIEW',
    'APPROVED',
    'REJECTED',
    'DEFERRED',
    'IMPLEMENTED'
);

CREATE TYPE risk_severity AS ENUM (
    'LOW',
    'MEDIUM',
    'HIGH',
    'CRITICAL'
);

CREATE TYPE criterion_direction AS ENUM (
    'MAXIMIZE',
    'MINIMIZE'
);

-- ------------------------------------------------------------
-- 2. ORGANIZATIONAL ENTITIES
-- ------------------------------------------------------------

CREATE TABLE organizations (
    organization_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_name VARCHAR(200) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stakeholders (
    stakeholder_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL,
    role_name VARCHAR(100) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (organization_id, email)
);

CREATE INDEX idx_stakeholders_role
    ON stakeholders(organization_id, role_name, active);

-- ------------------------------------------------------------
-- 3. DECISION REGISTER
-- ------------------------------------------------------------

CREATE TABLE decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    owner_id BIGINT NOT NULL
        REFERENCES stakeholders(stakeholder_id),
    decision_title VARCHAR(250) NOT NULL,
    objective TEXT NOT NULL,
    decision_scope TEXT NOT NULL,
    available_budget NUMERIC(16,2) NOT NULL,
    minimum_score NUMERIC(6,2) NOT NULL DEFAULT 0,
    minimum_net_value NUMERIC(16,2) NOT NULL DEFAULT 0,
    status decision_status NOT NULL DEFAULT 'DRAFT',
    selected_alternative_id BIGINT,
    selection_rationale TEXT,
    version INTEGER NOT NULL DEFAULT 1,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_decision_budget
        CHECK (available_budget >= 0),

    CONSTRAINT ck_decision_minimum_score
        CHECK (minimum_score BETWEEN 0 AND 100),

    CONSTRAINT ck_decision_version
        CHECK (version > 0)
);

CREATE INDEX idx_decisions_status
    ON decisions(organization_id, status, created_at DESC);

CREATE INDEX idx_decisions_owner
    ON decisions(owner_id, created_at DESC);

-- ------------------------------------------------------------
-- 4. DECISION CRITERIA
-- ------------------------------------------------------------

CREATE TABLE decision_criteria (
    criterion_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    criterion_name VARCHAR(150) NOT NULL,
    description TEXT,
    weight NUMERIC(8,5) NOT NULL,
    direction criterion_direction NOT NULL DEFAULT 'MAXIMIZE',
    UNIQUE(decision_id, criterion_name),

    CONSTRAINT ck_criterion_weight
        CHECK (weight >= 0)
);

CREATE INDEX idx_criteria_decision
    ON decision_criteria(decision_id);

-- ------------------------------------------------------------
-- 5. ALTERNATIVES
-- ------------------------------------------------------------

CREATE TABLE alternatives (
    alternative_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    alternative_code VARCHAR(30) NOT NULL,
    alternative_name VARCHAR(200) NOT NULL,
    description TEXT,
    estimated_cost NUMERIC(16,2) NOT NULL,
    estimated_benefit NUMERIC(16,2) NOT NULL,
    mandatory_requirements_satisfied BOOLEAN NOT NULL DEFAULT TRUE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE(decision_id, alternative_code),
    UNIQUE(decision_id, alternative_id),

    CONSTRAINT ck_alternative_cost
        CHECK (estimated_cost >= 0),

    CONSTRAINT ck_alternative_benefit
        CHECK (estimated_benefit >= 0)
);

ALTER TABLE decisions
ADD CONSTRAINT fk_selected_alternative
FOREIGN KEY (decision_id, selected_alternative_id)
REFERENCES alternatives(decision_id, alternative_id)
DEFERRABLE INITIALLY DEFERRED;

CREATE INDEX idx_alternatives_decision
    ON alternatives(decision_id, active);

-- ------------------------------------------------------------
-- 6. CRITERION SCORES
-- ------------------------------------------------------------

CREATE TABLE alternative_scores (
    score_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alternative_id BIGINT NOT NULL
        REFERENCES alternatives(alternative_id) ON DELETE CASCADE,
    criterion_id BIGINT NOT NULL
        REFERENCES decision_criteria(criterion_id) ON DELETE CASCADE,
    score NUMERIC(6,2) NOT NULL,
    evidence_reference TEXT,
    evaluated_by BIGINT REFERENCES stakeholders(stakeholder_id),
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE(alternative_id, criterion_id),

    CONSTRAINT ck_score_range
        CHECK (score BETWEEN 0 AND 100)
);

CREATE INDEX idx_scores_alternative
    ON alternative_scores(alternative_id);

CREATE INDEX idx_scores_criterion
    ON alternative_scores(criterion_id);

-- ------------------------------------------------------------
-- 7. RISK REGISTER
-- ------------------------------------------------------------

CREATE TABLE decision_risks (
    risk_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alternative_id BIGINT NOT NULL
        REFERENCES alternatives(alternative_id) ON DELETE CASCADE,
    risk_description TEXT NOT NULL,
    probability NUMERIC(6,5) NOT NULL,
    financial_impact NUMERIC(16,2) NOT NULL,
    severity risk_severity NOT NULL,
    mitigation_plan TEXT,
    risk_owner BIGINT REFERENCES stakeholders(stakeholder_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_risk_probability
        CHECK (probability BETWEEN 0 AND 1),

    CONSTRAINT ck_risk_impact
        CHECK (financial_impact >= 0)
);

CREATE INDEX idx_risks_alternative
    ON decision_risks(alternative_id, severity);

-- ------------------------------------------------------------
-- 8. SCENARIO ANALYSIS
-- ------------------------------------------------------------

CREATE TABLE decision_scenarios (
    scenario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    scenario_name VARCHAR(100) NOT NULL,
    probability NUMERIC(6,5) NOT NULL,
    description TEXT,
    UNIQUE(decision_id, scenario_name),

    CHECK(probability BETWEEN 0 AND 1)
);

CREATE TABLE scenario_outcomes (
    outcome_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_id BIGINT NOT NULL
        REFERENCES decision_scenarios(scenario_id) ON DELETE CASCADE,
    alternative_id BIGINT NOT NULL
        REFERENCES alternatives(alternative_id) ON DELETE CASCADE,
    financial_outcome NUMERIC(16,2) NOT NULL,
    operational_outcome NUMERIC(16,2) NOT NULL,
    UNIQUE(scenario_id, alternative_id)
);

CREATE INDEX idx_scenarios_decision
    ON decision_scenarios(decision_id);

-- ------------------------------------------------------------
-- 9. GOVERNANCE POLICY
-- ------------------------------------------------------------

CREATE TABLE governance_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id),
    policy_name VARCHAR(150) NOT NULL,
    minimum_approvals INTEGER NOT NULL DEFAULT 1,
    prohibit_critical_risk BOOLEAN NOT NULL DEFAULT TRUE,
    require_positive_net_value BOOLEAN NOT NULL DEFAULT TRUE,
    require_all_scenarios BOOLEAN NOT NULL DEFAULT FALSE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE(organization_id, policy_name),

    CHECK(minimum_approvals >= 1)
);

CREATE TABLE required_approval_roles (
    policy_id BIGINT NOT NULL
        REFERENCES governance_policies(policy_id) ON DELETE CASCADE,
    role_name VARCHAR(100) NOT NULL,
    PRIMARY KEY(policy_id, role_name)
);

CREATE TABLE decision_policy_assignments (
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    policy_id BIGINT NOT NULL
        REFERENCES governance_policies(policy_id),
    PRIMARY KEY(decision_id, policy_id)
);

-- ------------------------------------------------------------
-- 10. APPROVAL REGISTER
-- ------------------------------------------------------------

CREATE TABLE decision_approvals (
    approval_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    stakeholder_id BIGINT NOT NULL
        REFERENCES stakeholders(stakeholder_id),
    role_name VARCHAR(100) NOT NULL,
    approved BOOLEAN NOT NULL,
    rationale TEXT NOT NULL,
    decision_version INTEGER NOT NULL,
    approved_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(decision_id, stakeholder_id, decision_version),

    CHECK(decision_version > 0)
);

CREATE INDEX idx_approvals_decision
    ON decision_approvals(decision_id, decision_version, approved);

-- ------------------------------------------------------------
-- 11. DECISION AUDIT HISTORY
-- ------------------------------------------------------------

CREATE TABLE decision_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    decision_id BIGINT NOT NULL
        REFERENCES decisions(decision_id) ON DELETE CASCADE,
    previous_status decision_status,
    new_status decision_status NOT NULL,
    actor_id BIGINT REFERENCES stakeholders(stakeholder_id),
    event_description TEXT NOT NULL,
    event_timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decision_version INTEGER NOT NULL
);

CREATE INDEX idx_audit_decision_time
    ON decision_audit(decision_id, event_timestamp DESC);

-- ------------------------------------------------------------
-- 12. AUTOMATIC UPDATED TIMESTAMP
-- ------------------------------------------------------------

CREATE FUNCTION update_decision_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    NEW.version := OLD.version + 1;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_decision_timestamp
BEFORE UPDATE ON decisions
FOR EACH ROW
EXECUTE FUNCTION update_decision_timestamp();

-- ------------------------------------------------------------
-- 13. CRITERION SCORE VALIDATION
-- Prevent scores from referencing a criterion belonging
-- to another decision.
-- ------------------------------------------------------------

CREATE FUNCTION validate_alternative_score()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    alternative_decision BIGINT;
    criterion_decision BIGINT;
BEGIN
    SELECT decision_id
    INTO alternative_decision
    FROM alternatives
    WHERE alternative_id = NEW.alternative_id;

    SELECT decision_id
    INTO criterion_decision
    FROM decision_criteria
    WHERE criterion_id = NEW.criterion_id;

    IF alternative_decision IS NULL
       OR criterion_decision IS NULL
       OR alternative_decision <> criterion_decision THEN
        RAISE EXCEPTION
            'Alternative and criterion must belong to the same decision';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_score
BEFORE INSERT OR UPDATE ON alternative_scores
FOR EACH ROW
EXECUTE FUNCTION validate_alternative_score();

-- ------------------------------------------------------------
-- 14. SCENARIO OUTCOME VALIDATION
-- ------------------------------------------------------------

CREATE FUNCTION validate_scenario_outcome()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    scenario_decision BIGINT;
    alternative_decision BIGINT;
BEGIN
    SELECT decision_id
    INTO scenario_decision
    FROM decision_scenarios
    WHERE scenario_id = NEW.scenario_id;

    SELECT decision_id
    INTO alternative_decision
    FROM alternatives
    WHERE alternative_id = NEW.alternative_id;

    IF scenario_decision IS NULL
       OR alternative_decision IS NULL
       OR scenario_decision <> alternative_decision THEN
        RAISE EXCEPTION
            'Scenario and alternative must belong to the same decision';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_scenario_outcome
BEFORE INSERT OR UPDATE ON scenario_outcomes
FOR EACH ROW
EXECUTE FUNCTION validate_scenario_outcome();

-- ------------------------------------------------------------
-- 15. WEIGHT VALIDATION FUNCTION
-- ------------------------------------------------------------

CREATE FUNCTION validate_decision_weights(p_decision_id BIGINT)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    total_weight NUMERIC;
    criterion_count INTEGER;
BEGIN
    SELECT COUNT(*), COALESCE(SUM(weight), 0)
    INTO criterion_count, total_weight
    FROM decision_criteria
    WHERE decision_id = p_decision_id;

    RETURN criterion_count > 0
       AND ABS(total_weight - 1.0) <= 0.00001;
END;
$$;

-- ------------------------------------------------------------
-- 16. NORMALIZED WEIGHTED DECISION EVALUATION
-- ------------------------------------------------------------

CREATE FUNCTION evaluate_decision(p_decision_id BIGINT)
RETURNS TABLE (
    alternative_id BIGINT,
    alternative_name VARCHAR,
    weighted_score NUMERIC,
    expected_loss NUMERIC,
    risk_adjusted_value NUMERIC,
    eligible BOOLEAN,
    violations TEXT[]
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM decisions
        WHERE decision_id = p_decision_id
    ) THEN
        RAISE EXCEPTION 'Decision % does not exist', p_decision_id;
    END IF;

    IF NOT validate_decision_weights(p_decision_id) THEN
        RAISE EXCEPTION
            'Decision criteria must have weights summing to 1';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM alternatives a
        JOIN decision_criteria c
            ON c.decision_id = a.decision_id
        LEFT JOIN alternative_scores s
            ON s.alternative_id = a.alternative_id
           AND s.criterion_id = c.criterion_id
        WHERE a.decision_id = p_decision_id
          AND a.active
          AND s.score_id IS NULL
    ) THEN
        RAISE EXCEPTION
            'One or more alternatives have incomplete criterion scores';
    END IF;

    RETURN QUERY
    WITH criterion_ranges AS (
        SELECT
            c.criterion_id,
            c.weight,
            c.direction,
            MIN(s.score) AS minimum_score,
            MAX(s.score) AS maximum_score
        FROM decision_criteria c
        JOIN alternatives a
            ON a.decision_id = c.decision_id
        JOIN alternative_scores s
            ON s.alternative_id = a.alternative_id
           AND s.criterion_id = c.criterion_id
        WHERE c.decision_id = p_decision_id
          AND a.active
        GROUP BY c.criterion_id, c.weight, c.direction
    ),
    normalized_scores AS (
        SELECT
            a.alternative_id,
            a.alternative_name,
            SUM(
                c.weight *
                CASE
                    WHEN r.maximum_score = r.minimum_score THEN 100
                    WHEN r.direction = 'MAXIMIZE'
                        THEN (
                            (s.score - r.minimum_score) /
                            (r.maximum_score - r.minimum_score)
                        ) * 100
                    ELSE (
                        (r.maximum_score - s.score) /
                        (r.maximum_score - r.minimum_score)
                    ) * 100
                END
            ) AS score
        FROM alternatives a
        JOIN alternative_scores s
            ON s.alternative_id = a.alternative_id
        JOIN decision_criteria c
            ON c.criterion_id = s.criterion_id
        JOIN criterion_ranges r
            ON r.criterion_id = c.criterion_id
        WHERE a.decision_id = p_decision_id
          AND a.active
        GROUP BY a.alternative_id, a.alternative_name
    ),
    risk_totals AS (
        SELECT
            a.alternative_id,
            COALESCE(
                SUM(r.probability * r.financial_impact), 0
            ) AS loss,
            BOOL_OR(r.severity = 'CRITICAL') AS critical_risk
        FROM alternatives a
        LEFT JOIN decision_risks r
            ON r.alternative_id = a.alternative_id
        WHERE a.decision_id = p_decision_id
          AND a.active
        GROUP BY a.alternative_id
    ),
    assigned_policy AS (
        SELECT
            p.prohibit_critical_risk,
            p.require_positive_net_value
        FROM decision_policy_assignments dpa
        JOIN governance_policies p
            ON p.policy_id = dpa.policy_id
        WHERE dpa.decision_id = p_decision_id
          AND p.active
        ORDER BY p.policy_id
        LIMIT 1
    ),
    raw_results AS (
        SELECT
            a.alternative_id,
            a.alternative_name,
            ROUND(n.score, 2) AS score,
            ROUND(r.loss, 2) AS loss,
            ROUND(
                a.estimated_benefit -
                a.estimated_cost -
                r.loss, 2
            ) AS net_value,
            a.estimated_cost,
            a.mandatory_requirements_satisfied,
            COALESCE(r.critical_risk, FALSE) AS critical_risk,
            d.available_budget,
            d.minimum_score,
            d.minimum_net_value,
            COALESCE(p.prohibit_critical_risk, TRUE)
                AS prohibit_critical_risk,
            COALESCE(p.require_positive_net_value, TRUE)
                AS require_positive_net_value
        FROM alternatives a
        JOIN normalized_scores n
            ON n.alternative_id = a.alternative_id
        JOIN risk_totals r
            ON r.alternative_id = a.alternative_id
        JOIN decisions d
            ON d.decision_id = a.decision_id
        LEFT JOIN assigned_policy p ON TRUE
        WHERE a.decision_id = p_decision_id
          AND a.active
    )
    SELECT
        x.alternative_id,
        x.alternative_name,
        x.score,
        x.loss,
        x.net_value,
        (
            x.estimated_cost <= x.available_budget
            AND x.score >= x.minimum_score
            AND x.net_value >= x.minimum_net_value
            AND x.mandatory_requirements_satisfied
            AND (
                NOT x.prohibit_critical_risk
                OR NOT x.critical_risk
            )
            AND (
                NOT x.require_positive_net_value
                OR x.net_value > 0
            )
        ),
        array_remove(ARRAY[
            CASE WHEN x.estimated_cost > x.available_budget
                THEN 'BUDGET_EXCEEDED' END,
            CASE WHEN x.score < x.minimum_score
                THEN 'SCORE_BELOW_THRESHOLD' END,
            CASE WHEN x.net_value < x.minimum_net_value
                THEN 'NET_VALUE_BELOW_THRESHOLD' END,
            CASE WHEN NOT x.mandatory_requirements_satisfied
                THEN 'MANDATORY_REQUIREMENTS_FAILED' END,
            CASE WHEN x.prohibit_critical_risk AND x.critical_risk
                THEN 'CRITICAL_RISK_PROHIBITED' END,
            CASE WHEN x.require_positive_net_value
                      AND x.net_value <= 0
                THEN 'NON_POSITIVE_NET_VALUE' END
        ]::TEXT[], NULL)
    FROM raw_results x;
END;
$$;

-- ------------------------------------------------------------
-- 17. SCENARIO EXPECTED VALUE
-- ------------------------------------------------------------

CREATE VIEW scenario_expected_values AS
SELECT
    ds.decision_id,
    a.alternative_id,
    a.alternative_name,
    SUM(
        ds.probability * so.financial_outcome
    ) AS expected_financial_outcome,
    SQRT(
        SUM(
            ds.probability *
            POWER(
                so.financial_outcome -
                SUM(ds.probability * so.financial_outcome)
                    OVER (PARTITION BY a.alternative_id),
                2
            )
        )
    ) AS scenario_variability
FROM decision_scenarios ds
JOIN scenario_outcomes so
    ON so.scenario_id = ds.scenario_id
JOIN alternatives a
    ON a.alternative_id = so.alternative_id
GROUP BY
    ds.decision_id,
    a.alternative_id,
    a.alternative_name;

-- ------------------------------------------------------------
-- 18. APPROVAL ELIGIBILITY
-- ------------------------------------------------------------

CREATE FUNCTION check_approval_eligibility(p_decision_id BIGINT)
RETURNS TABLE (
    required_role VARCHAR,
    approved BOOLEAN,
    approval_count BIGINT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        rar.role_name,
        COALESCE(
            BOOL_OR(
                da.approved
                AND da.decision_version = d.version
                AND s.active
            ), FALSE
        ) AS approved,
        COUNT(da.approval_id) FILTER (
            WHERE da.approved
              AND da.decision_version = d.version
              AND s.active
        ) AS approval_count
    FROM decisions d
    JOIN decision_policy_assignments dpa
        ON dpa.decision_id = d.decision_id
    JOIN required_approval_roles rar
        ON rar.policy_id = dpa.policy_id
    LEFT JOIN decision_approvals da
        ON da.decision_id = d.decision_id
       AND da.role_name = rar.role_name
    LEFT JOIN stakeholders s
        ON s.stakeholder_id = da.stakeholder_id
    WHERE d.decision_id = p_decision_id
    GROUP BY rar.role_name, d.version;
$$;

-- ------------------------------------------------------------
-- 19. CONTROLLED DECISION STATE TRANSITION
-- ------------------------------------------------------------

CREATE PROCEDURE transition_decision(
    p_decision_id BIGINT,
    p_new_status decision_status,
    p_actor_id BIGINT,
    p_rationale TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    current_status decision_status;
    selected_id BIGINT;
    required_count INTEGER;
    actual_count BIGINT;
    eligible BOOLEAN;
BEGIN
    SELECT status, selected_alternative_id
    INTO current_status, selected_id
    FROM decisions
    WHERE decision_id = p_decision_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Decision not found.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM stakeholders
        WHERE stakeholder_id = p_actor_id
          AND active
    ) THEN
        RAISE EXCEPTION 'Actor is not an active stakeholder.';
    END IF;

    IF p_rationale IS NULL OR LENGTH(TRIM(p_rationale)) = 0 THEN
        RAISE EXCEPTION 'Transition rationale is required.';
    END IF;

    IF NOT (
        (current_status = 'DRAFT'
            AND p_new_status IN ('EVALUATING', 'REJECTED'))
        OR
        (current_status = 'EVALUATING'
            AND p_new_status IN ('REVIEW', 'REJECTED', 'DEFERRED'))
        OR
        (current_status = 'REVIEW'
            AND p_new_status IN ('APPROVED', 'REJECTED', 'DEFERRED'))
        OR
        (current_status = 'APPROVED'
            AND p_new_status IN ('IMPLEMENTED', 'DEFERRED'))
        OR
        (current_status = 'REJECTED'
            AND p_new_status = 'DRAFT')
        OR
        (current_status = 'DEFERRED'
            AND p_new_status IN ('EVALUATING', 'REVIEW', 'REJECTED'))
    ) THEN
        RAISE EXCEPTION
            'Invalid status transition: % -> %',
            current_status, p_new_status;
    END IF;

    IF p_new_status = 'APPROVED' THEN
        IF selected_id IS NULL THEN
            RAISE EXCEPTION 'No alternative selected.';
        END IF;

        SELECT e.eligible
        INTO eligible
        FROM evaluate_decision(p_decision_id) e
        WHERE e.alternative_id = selected_id;

        IF eligible IS DISTINCT FROM TRUE THEN
            RAISE EXCEPTION 'Selected alternative is ineligible.';
        END IF;

        SELECT COALESCE(MAX(p.minimum_approvals), 1)
        INTO required_count
        FROM decision_policy_assignments dpa
        JOIN governance_policies p
            ON p.policy_id = dpa.policy_id
        WHERE dpa.decision_id = p_decision_id
          AND p.active;

        SELECT COUNT(DISTINCT da.role_name)
        INTO actual_count
        FROM decision_approvals da
        JOIN stakeholders s
            ON s.stakeholder_id = da.stakeholder_id
        JOIN decisions d
            ON d.decision_id = da.decision_id
        WHERE da.decision_id = p_decision_id
          AND da.approved
          AND da.decision_version = d.version
          AND s.active;

        IF actual_count < required_count THEN
            RAISE EXCEPTION
                'Insufficient approvals: required %, actual %',
                required_count, actual_count;
        END IF;

        IF EXISTS (
            SELECT 1
            FROM check_approval_eligibility(p_decision_id)
            WHERE NOT approved
        ) THEN
            RAISE EXCEPTION 'Required approval roles are missing.';
        END IF;
    END IF;

    INSERT INTO decision_audit (
        decision_id,
        previous_status,
        new_status,
        actor_id,
        event_description,
        decision_version
    )
    SELECT
        p_decision_id,
        current_status,
        p_new_status,
        p_actor_id,
        p_rationale,
        version
    FROM decisions
    WHERE decision_id = p_decision_id;

    UPDATE decisions
    SET status = p_new_status
    WHERE decision_id = p_decision_id;
END;
$$;

-- ------------------------------------------------------------
-- 20. REPORTING VIEW
-- ------------------------------------------------------------

CREATE VIEW decision_overview AS
SELECT
    d.decision_id,
    o.organization_name,
    d.decision_title,
    d.status,
    s.full_name AS decision_owner,
    d.available_budget,
    d.selected_alternative_id,
    COUNT(DISTINCT a.alternative_id) AS alternative_count,
    COUNT(DISTINCT c.criterion_id) AS criterion_count,
    COUNT(DISTINCT r.risk_id) AS risk_count,
    d.created_at,
    d.updated_at
FROM decisions d
JOIN organizations o
    ON o.organization_id = d.organization_id
JOIN stakeholders s
    ON s.stakeholder_id = d.owner_id
LEFT JOIN alternatives a
    ON a.decision_id = d.decision_id
LEFT JOIN decision_criteria c
    ON c.decision_id = d.decision_id
LEFT JOIN decision_risks r
    ON r.alternative_id = a.alternative_id
GROUP BY
    d.decision_id,
    o.organization_name,
    d.decision_title,
    d.status,
    s.full_name,
    d.available_budget,
    d.selected_alternative_id,
    d.created_at,
    d.updated_at;

-- ------------------------------------------------------------
-- 21. SAMPLE ORGANIZATION AND STAKEHOLDERS
-- ------------------------------------------------------------

INSERT INTO organizations(organization_name)
VALUES ('Enterprise Strategy Corporation');

INSERT INTO stakeholders(
    organization_id, full_name, email, role_name
)
VALUES
(
    1, 'Strategy Director',
    'strategy@example.org', 'STRATEGY'
),
(
    1, 'Finance Director',
    'finance@example.org', 'CFO'
),
(
    1, 'Technology Director',
    'technology@example.org', 'CTO'
),
(
    1, 'Security Director',
    'security@example.org', 'CISO'
),
(
    1, 'Operations Director',
    'operations@example.org', 'OPERATIONS'
);

-- ------------------------------------------------------------
-- 22. SAMPLE GOVERNANCE POLICY
-- ------------------------------------------------------------

INSERT INTO governance_policies(
    organization_id,
    policy_name,
    minimum_approvals,
    prohibit_critical_risk,
    require_positive_net_value
)
VALUES (
    1,
    'Enterprise Investment Governance',
    3,
    TRUE,
    TRUE
);

INSERT INTO required_approval_roles(policy_id, role_name)
VALUES
(1, 'CFO'),
(1, 'CTO'),
(1, 'CISO');

-- ------------------------------------------------------------
-- 23. SAMPLE DECISION
-- ------------------------------------------------------------

INSERT INTO decisions(
    organization_id,
    owner_id,
    decision_title,
    objective,
    decision_scope,
    available_budget,
    minimum_score,
    minimum_net_value
)
VALUES (
    1,
    1,
    'Enterprise Infrastructure Strategy',
    'Choose an infrastructure strategy for five-year operations.',
    'Cloud, hybrid and legacy infrastructure alternatives.',
    600000,
    50,
    0
);

INSERT INTO decision_policy_assignments(decision_id, policy_id)
VALUES (1, 1);

-- ------------------------------------------------------------
-- 24. CRITERIA WITH NORMALIZED WEIGHTS
-- ------------------------------------------------------------

INSERT INTO decision_criteria(
    decision_id,
    criterion_name,
    description,
    weight,
    direction
)
VALUES
(1, 'Strategic Alignment', 'Alignment with corporate strategy.', 0.30, 'MAXIMIZE'),
(1, 'Financial Return', 'Expected commercial return.', 0.25, 'MAXIMIZE'),
(1, 'Feasibility', 'Implementation feasibility.', 0.20, 'MAXIMIZE'),
(1, 'Resilience', 'Operational resilience.', 0.15, 'MAXIMIZE'),
(1, 'Compliance', 'Regulatory compliance readiness.', 0.10, 'MAXIMIZE');

-- ------------------------------------------------------------
-- 25. ALTERNATIVE REGISTER
-- ------------------------------------------------------------

INSERT INTO alternatives(
    decision_id,
    alternative_code,
    alternative_name,
    description,
    estimated_cost,
    estimated_benefit,
    mandatory_requirements_satisfied
)
VALUES
(
    1,
    'ALT-01',
    'Cloud Modernization',
    'Migration to managed cloud infrastructure.',
    500000,
    850000,
    TRUE
),
(
    1,
    'ALT-02',
    'Hybrid Infrastructure',
    'Combination of cloud and on-premise systems.',
    550000,
    900000,
    TRUE
),
(
    1,
    'ALT-03',
    'Legacy Expansion',
    'Expansion of existing infrastructure.',
    350000,
    500000,
    FALSE
);

-- ------------------------------------------------------------
-- 26. SCORE REGISTER
-- ------------------------------------------------------------

INSERT INTO alternative_scores(
    alternative_id,
    criterion_id,
    score,
    evidence_reference,
    evaluated_by
)
SELECT
    values_data.alternative_id,
    c.criterion_id,
    values_data.score,
    values_data.evidence,
    1
FROM (
    VALUES
    (1, 'Strategic Alignment', 95.0, 'Strategic assessment A1'),
    (1, 'Financial Return', 90.0, 'Financial assessment A1'),
    (1, 'Feasibility', 75.0, 'Technical assessment A1'),
    (1, 'Resilience', 85.0, 'Operational assessment A1'),
    (1, 'Compliance', 88.0, 'Compliance assessment A1'),

    (2, 'Strategic Alignment', 90.0, 'Strategic assessment A2'),
    (2, 'Financial Return', 85.0, 'Financial assessment A2'),
    (2, 'Feasibility', 85.0, 'Technical assessment A2'),
    (2, 'Resilience', 95.0, 'Operational assessment A2'),
    (2, 'Compliance', 96.0, 'Compliance assessment A2'),

    (3, 'Strategic Alignment', 65.0, 'Strategic assessment A3'),
    (3, 'Financial Return', 70.0, 'Financial assessment A3'),
    (3, 'Feasibility', 95.0, 'Technical assessment A3'),
    (3, 'Resilience', 65.0, 'Operational assessment A3'),
    (3, 'Compliance', 80.0, 'Compliance assessment A3')
) AS values_data(
    alternative_id, criterion_name, score, evidence
)
JOIN decision_criteria c
    ON c.decision_id = 1
   AND c.criterion_name = values_data.criterion_name;

-- ------------------------------------------------------------
-- 27. RISK REGISTER
-- ------------------------------------------------------------

INSERT INTO decision_risks(
    alternative_id,
    risk_description,
    probability,
    financial_impact,
    severity,
    mitigation_plan,
    risk_owner
)
VALUES
(
    1,
    'Cloud migration disruption',
    0.20,
    100000,
    'HIGH',
    'Phased migration and rollback testing.',
    3
),
(
    2,
    'Hybrid integration complexity',
    0.10,
    70000,
    'MEDIUM',
    'Integration testing and architecture governance.',
    3
),
(
    3,
    'Legacy security exposure',
    0.40,
    200000,
    'CRITICAL',
    'Security remediation required before consideration.',
    4
);

-- ------------------------------------------------------------
-- 28. SCENARIO REGISTER
-- ------------------------------------------------------------

INSERT INTO decision_scenarios(
    decision_id, scenario_name, probability, description
)
VALUES
(1, 'Optimistic', 0.25, 'Favorable implementation conditions.'),
(1, 'Expected', 0.50, 'Normal implementation conditions.'),
(1, 'Pessimistic', 0.25, 'Adverse market and implementation conditions.');

INSERT INTO scenario_outcomes(
    scenario_id,
    alternative_id,
    financial_outcome,
    operational_outcome
)
VALUES
(1, 1, 450000, 90),
(1, 2, 480000, 95),
(1, 3, 260000, 70),

(2, 1, 300000, 80),
(2, 2, 350000, 90),
(2, 3, 180000, 65),

(3, 1, -100000, 45),
(3, 2, 100000, 70),
(3, 3, 50000, 60);

-- ------------------------------------------------------------
-- 29. INITIAL STATE
-- ------------------------------------------------------------

CALL transition_decision(
    1,
    'EVALUATING',
    1,
    'Initial criteria, financial assumptions and risk register completed.'
);

CALL transition_decision(
    1,
    'REVIEW',
    1,
    'Alternatives submitted for executive governance review.'
);

-- ------------------------------------------------------------
-- 30. EVALUATION REPORT
-- ------------------------------------------------------------

SELECT
    alternative_name,
    weighted_score,
    expected_loss,
    risk_adjusted_value,
    eligible,
    violations
FROM evaluate_decision(1)
ORDER BY
    eligible DESC,
    weighted_score DESC,
    risk_adjusted_value DESC;

-- ------------------------------------------------------------
-- 31. SCENARIO ANALYSIS REPORT
-- ------------------------------------------------------------

SELECT
    scenario_name,
    alternative_name,
    probability,
    financial_outcome,
    operational_outcome
FROM decision_scenarios ds
JOIN scenario_outcomes so
    ON so.scenario_id = ds.scenario_id
JOIN alternatives a
    ON a.alternative_id = so.alternative_id
WHERE ds.decision_id = 1
ORDER BY ds.scenario_id, a.alternative_id;

SELECT
    alternative_name,
    expected_financial_outcome,
    scenario_variability
FROM scenario_expected_values
WHERE decision_id = 1
ORDER BY expected_financial_outcome DESC;

-- ------------------------------------------------------------
-- 32. SELECT THE BEST ELIGIBLE ALTERNATIVE
-- ------------------------------------------------------------

UPDATE decisions d
SET
    selected_alternative_id = evaluation.alternative_id,
    selection_rationale =
        'Highest eligible normalized weighted score with positive '
        || 'risk-adjusted value and satisfied governance constraints.'
FROM (
    SELECT alternative_id
    FROM evaluate_decision(1)
    WHERE eligible
    ORDER BY weighted_score DESC, risk_adjusted_value DESC
    LIMIT 1
) evaluation
WHERE d.decision_id = 1
  AND d.status = 'REVIEW';

-- ------------------------------------------------------------
-- 33. APPROVAL RECORDS
-- Approval version is set after the selection update.
-- ------------------------------------------------------------

INSERT INTO decision_approvals(
    decision_id,
    stakeholder_id,
    role_name,
    approved,
    rationale,
    decision_version
)
SELECT
    1,
    s.stakeholder_id,
    s.role_name,
    TRUE,
    'Independent approval following role-specific review.',
    d.version
FROM stakeholders s
CROSS JOIN decisions d
WHERE d.decision_id = 1
  AND s.role_name IN ('CFO', 'CTO', 'CISO')
  AND s.active;

-- ------------------------------------------------------------
-- 34. APPROVAL ELIGIBILITY REPORT
-- ------------------------------------------------------------

SELECT *
FROM check_approval_eligibility(1)
ORDER BY required_role;

-- ------------------------------------------------------------
-- 35. FINAL GOVERNANCE TRANSITION
-- The procedure re-evaluates eligibility and approvals.
-- ------------------------------------------------------------

CALL transition_decision(
    1,
    'APPROVED',
    1,
    'Executive approval granted after financial, strategic, '
    || 'operational and security reviews.'
);

-- ------------------------------------------------------------
-- 36. DECISION REGISTER REPORT
-- ------------------------------------------------------------

SELECT *
FROM decision_overview
ORDER BY decision_id;

-- ------------------------------------------------------------
-- 37. AUDIT REPORT
-- ------------------------------------------------------------

SELECT
    d.decision_title,
    a.previous_status,
    a.new_status,
    s.full_name AS actor,
    a.event_description,
    a.event_timestamp,
    a.decision_version
FROM decision_audit a
JOIN decisions d
    ON d.decision_id = a.decision_id
LEFT JOIN stakeholders s
    ON s.stakeholder_id = a.actor_id
WHERE a.decision_id = 1
ORDER BY a.audit_id;

-- ------------------------------------------------------------
-- 38. FAILURE CASE: INVALID SCORE
-- Execute separately to observe the CHECK constraint.
-- ------------------------------------------------------------

-- INSERT INTO alternative_scores(
--     alternative_id, criterion_id, score
-- ) VALUES (1, 1, 120);

-- ------------------------------------------------------------
-- 39. FAILURE CASE: INVALID STATE TRANSITION
-- Execute separately to observe transition enforcement.
-- ------------------------------------------------------------

-- CALL transition_decision(
--     1, 'DRAFT', 1, 'Invalid backward transition.'
-- );

-- ------------------------------------------------------------
-- 40. FAILURE CASE: INVALID WEIGHT TOTAL
-- A decision with weights not summing to 1 cannot be evaluated.
-- ------------------------------------------------------------

-- INSERT INTO decision_criteria(
--     decision_id, criterion_name, weight
-- ) VALUES (1, 'Invalid Criterion', 0.50);

-- SELECT * FROM evaluate_decision(1);

-- ------------------------------------------------------------
-- 41. AGGREGATED RISK REPORT
-- ------------------------------------------------------------

SELECT
    a.alternative_name,
    COUNT(r.risk_id) AS risk_count,
    COALESCE(SUM(r.probability * r.financial_impact), 0)
        AS expected_loss,
    COUNT(*) FILTER (
        WHERE r.severity = 'CRITICAL'
    ) AS critical_risk_count
FROM alternatives a
LEFT JOIN decision_risks r
    ON r.alternative_id = a.alternative_id
WHERE a.decision_id = 1
GROUP BY a.alternative_id, a.alternative_name
ORDER BY expected_loss;

-- ------------------------------------------------------------
-- 42. TRANSACTIONAL COMPLETION
-- ------------------------------------------------------------

COMMIT;

-- ============================================================
-- END OF STRATEGIC DECISION-MAKING DATABASE
-- ============================================================
