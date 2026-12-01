-- ============================================================
-- PESTLE STRATEGIC ANALYSIS DATABASE
-- PostgreSQL 15+
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS pestle;

SET search_path TO pestle, public;

-- ============================================================
-- ENUMERATIONS
-- ============================================================

CREATE TYPE factor_category AS ENUM (
    'Political',
    'Economic',
    'Social',
    'Technological',
    'Legal',
    'Environmental'
);

CREATE TYPE factor_type AS ENUM (
    'Threat',
    'Opportunity'
);

CREATE TYPE factor_status AS ENUM (
    'Identified',
    'Assessed',
    'Approved',
    'Under Mitigation',
    'Closed'
);

CREATE TYPE assessment_status AS ENUM (
    'Draft',
    'Active',
    'Completed',
    'Archived'
);

CREATE TYPE priority_level AS ENUM (
    'Low',
    'Medium',
    'High',
    'Critical'
);

-- ============================================================
-- ORGANISATIONS AND USERS
-- ============================================================

CREATE TABLE organisations (
    organisation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organisation_name VARCHAR(200) NOT NULL,
    industry VARCHAR(150) NOT NULL,
    country VARCHAR(100) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT organisation_name_unique
        UNIQUE (organisation_name, country)
);

CREATE TABLE analysts (
    analyst_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organisation_id BIGINT NOT NULL
        REFERENCES organisations(organisation_id),
    username VARCHAR(100) NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    role_name VARCHAR(80) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,

    UNIQUE (organisation_id, username)
);

-- ============================================================
-- ASSESSMENTS
-- ============================================================

CREATE TABLE assessments (
    assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organisation_id BIGINT NOT NULL
        REFERENCES organisations(organisation_id),
    assessment_name VARCHAR(200) NOT NULL,
    scope_description TEXT NOT NULL,
    geographic_scope VARCHAR(150) NOT NULL,
    start_date DATE NOT NULL,
    review_date DATE NOT NULL,
    status assessment_status NOT NULL DEFAULT 'Draft',
    created_by BIGINT NOT NULL REFERENCES analysts(analyst_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    version INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT valid_assessment_dates
        CHECK (review_date >= start_date),

    CONSTRAINT valid_assessment_version
        CHECK (version > 0)
);

CREATE INDEX idx_assessments_org_status
    ON assessments(organisation_id, status);

-- ============================================================
-- CATEGORY WEIGHTS
-- ============================================================

CREATE TABLE category_weights (
    assessment_id BIGINT NOT NULL
        REFERENCES assessments(assessment_id) ON DELETE CASCADE,
    category factor_category NOT NULL,
    weight NUMERIC(5,2) NOT NULL DEFAULT 1.00,

    PRIMARY KEY (assessment_id, category),

    CHECK (weight > 0 AND weight <= 10)
);

-- ============================================================
-- PESTLE FACTORS
-- ============================================================

CREATE TABLE factors (
    factor_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    assessment_id BIGINT NOT NULL
        REFERENCES assessments(assessment_id) ON DELETE CASCADE,
    factor_code VARCHAR(30) NOT NULL,
    category factor_category NOT NULL,
    factor_title VARCHAR(250) NOT NULL,
    description TEXT NOT NULL,
    likelihood SMALLINT NOT NULL,
    impact SMALLINT NOT NULL,
    factor_type factor_type NOT NULL,
    status factor_status NOT NULL DEFAULT 'Identified',
    owner_id BIGINT NOT NULL REFERENCES analysts(analyst_id),
    evidence TEXT NOT NULL,
    mitigation TEXT,
    timeframe VARCHAR(50) NOT NULL DEFAULT 'Medium-term',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    version INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT unique_factor_code
        UNIQUE (assessment_id, factor_code),

    CONSTRAINT valid_likelihood
        CHECK (likelihood BETWEEN 1 AND 5),

    CONSTRAINT valid_impact
        CHECK (impact BETWEEN 1 AND 5),

    CONSTRAINT valid_factor_title
        CHECK (LENGTH(TRIM(factor_title)) > 0),

    CONSTRAINT valid_factor_description
        CHECK (LENGTH(TRIM(description)) > 0),

    CONSTRAINT valid_factor_version
        CHECK (version > 0)
);

CREATE INDEX idx_factors_assessment_category
    ON factors(assessment_id, category);

CREATE INDEX idx_factors_priority_input
    ON factors(assessment_id, likelihood DESC, impact DESC);

CREATE INDEX idx_factors_owner_status
    ON factors(owner_id, status);

CREATE INDEX idx_factors_threats
    ON factors(assessment_id, factor_type)
    WHERE factor_type = 'Threat';

-- ============================================================
-- EVIDENCE REGISTER
-- ============================================================

CREATE TABLE evidence_records (
    evidence_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    factor_id BIGINT NOT NULL
        REFERENCES factors(factor_id) ON DELETE CASCADE,
    evidence_type VARCHAR(80) NOT NULL,
    source_name VARCHAR(200) NOT NULL,
    source_reference TEXT,
    observation_date DATE,
    reliability SMALLINT NOT NULL,
    notes TEXT NOT NULL,
    recorded_by BIGINT NOT NULL REFERENCES analysts(analyst_id),
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CHECK (reliability BETWEEN 1 AND 5)
);

CREATE INDEX idx_evidence_factor
    ON evidence_records(factor_id, recorded_at DESC);

-- ============================================================
-- ACTION REGISTER
-- ============================================================

CREATE TABLE mitigation_actions (
    action_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    factor_id BIGINT NOT NULL
        REFERENCES factors(factor_id) ON DELETE CASCADE,
    action_description TEXT NOT NULL,
    responsible_analyst BIGINT NOT NULL
        REFERENCES analysts(analyst_id),
    target_date DATE NOT NULL,
    completed_at TIMESTAMPTZ,
    completed BOOLEAN NOT NULL DEFAULT FALSE,

    CHECK (
        (completed = FALSE AND completed_at IS NULL)
        OR
        (completed = TRUE AND completed_at IS NOT NULL)
    )
);

-- ============================================================
-- FACTOR CHANGE AUDIT
-- ============================================================

CREATE TABLE factor_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    factor_id BIGINT NOT NULL,
    operation VARCHAR(20) NOT NULL,
    previous_version INTEGER,
    new_version INTEGER,
    changed_by BIGINT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    previous_values JSONB,
    new_values JSONB
);

CREATE INDEX idx_factor_audit_history
    ON factor_audit(factor_id, changed_at DESC);

-- ============================================================
-- FACTOR SCORING
-- ============================================================

CREATE FUNCTION calculate_factor_score(
    p_likelihood INTEGER,
    p_impact INTEGER
)
RETURNS INTEGER
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT p_likelihood * p_impact;
$$;

CREATE FUNCTION classify_priority(p_score INTEGER)
RETURNS priority_level
LANGUAGE SQL
IMMUTABLE
STRICT
AS $$
    SELECT CASE
        WHEN p_score >= 20 THEN 'Critical'::priority_level
        WHEN p_score >= 15 THEN 'High'::priority_level
        WHEN p_score >= 8 THEN 'Medium'::priority_level
        ELSE 'Low'::priority_level
    END;
$$;

-- ============================================================
-- AUTOMATIC FACTOR AUDITING
-- ============================================================

CREATE FUNCTION audit_factor_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN

        INSERT INTO factor_audit (
            factor_id,
            operation,
            new_version,
            changed_by,
            new_values
        )
        VALUES (
            NEW.factor_id,
            'INSERT',
            NEW.version,
            NEW.owner_id,
            to_jsonb(NEW)
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN

        NEW.updated_at := NOW();
        NEW.version := OLD.version + 1;

        INSERT INTO factor_audit (
            factor_id,
            operation,
            previous_version,
            new_version,
            changed_by,
            previous_values,
            new_values
        )
        VALUES (
            NEW.factor_id,
            'UPDATE',
            OLD.version,
            NEW.version,
            NEW.owner_id,
            to_jsonb(OLD),
            to_jsonb(NEW)
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN

        INSERT INTO factor_audit (
            factor_id,
            operation,
            previous_version,
            previous_values
        )
        VALUES (
            OLD.factor_id,
            'DELETE',
            OLD.version,
            to_jsonb(OLD)
        );

        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_factor_audit
BEFORE INSERT OR UPDATE OR DELETE
ON factors
FOR EACH ROW
EXECUTE FUNCTION audit_factor_changes();

-- ============================================================
-- LIFECYCLE VALIDATION
-- ============================================================

CREATE FUNCTION validate_factor_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE'
       AND OLD.status <> NEW.status THEN

        IF NOT (
            (OLD.status = 'Identified'
                AND NEW.status = 'Assessed')
            OR
            (OLD.status = 'Assessed'
                AND NEW.status IN ('Approved', 'Closed'))
            OR
            (OLD.status = 'Approved'
                AND NEW.status IN ('Under Mitigation', 'Closed'))
            OR
            (OLD.status = 'Under Mitigation'
                AND NEW.status = 'Closed')
        ) THEN
            RAISE EXCEPTION
                'Invalid factor transition: % -> %',
                OLD.status,
                NEW.status;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_factor_transition
BEFORE UPDATE OF status
ON factors
FOR EACH ROW
EXECUTE FUNCTION validate_factor_transition();

-- ============================================================
-- VIEWS
-- ============================================================

CREATE VIEW factor_analysis AS
SELECT
    f.factor_id,
    f.assessment_id,
    f.factor_code,
    f.category,
    f.factor_title,
    f.factor_type,
    f.status,
    f.likelihood,
    f.impact,
    calculate_factor_score(f.likelihood, f.impact) AS risk_score,
    classify_priority(
        calculate_factor_score(f.likelihood, f.impact)
    ) AS priority,
    COALESCE(w.weight, 1.00) AS category_weight,
    calculate_factor_score(f.likelihood, f.impact)
        * COALESCE(w.weight, 1.00) AS weighted_score,
    a.full_name AS owner
FROM factors f
LEFT JOIN category_weights w
    ON w.assessment_id = f.assessment_id
   AND w.category = f.category
JOIN analysts a
    ON a.analyst_id = f.owner_id;

CREATE VIEW executive_dashboard AS
SELECT
    assessment_id,
    category,
    COUNT(*) AS factor_count,
    ROUND(AVG(risk_score), 2) AS average_score,
    COUNT(*) FILTER (
        WHERE factor_type = 'Threat'
    ) AS threats,
    COUNT(*) FILTER (
        WHERE factor_type = 'Opportunity'
    ) AS opportunities,
    COUNT(*) FILTER (
        WHERE priority = 'Critical'
    ) AS critical_factors,
    ROUND(SUM(weighted_score), 2) AS weighted_total
FROM factor_analysis
GROUP BY assessment_id, category;

-- ============================================================
-- WORKFLOW PROCEDURE
-- ============================================================

CREATE PROCEDURE update_factor_assessment(
    p_factor_id BIGINT,
    p_likelihood INTEGER,
    p_impact INTEGER,
    p_expected_version INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    current_version INTEGER;
BEGIN
    IF p_likelihood NOT BETWEEN 1 AND 5
       OR p_impact NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Scores must be between 1 and 5';
    END IF;

    SELECT version
    INTO current_version
    FROM factors
    WHERE factor_id = p_factor_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Factor not found';
    END IF;

    IF current_version <> p_expected_version THEN
        RAISE EXCEPTION
            'Version conflict. Expected %, actual %',
            p_expected_version,
            current_version;
    END IF;

    UPDATE factors
    SET likelihood = p_likelihood,
        impact = p_impact
    WHERE factor_id = p_factor_id;
END;
$$;

-- ============================================================
-- SAMPLE ORGANISATION AND USERS
-- ============================================================

INSERT INTO organisations (
    organisation_name,
    industry,
    country
)
VALUES (
    'National Digital Infrastructure Ltd',
    'Information Technology',
    'India'
);

INSERT INTO analysts (
    organisation_id,
    username,
    full_name,
    role_name
)
SELECT
    organisation_id,
    data.username,
    data.full_name,
    data.role_name
FROM organisations
CROSS JOIN (
    VALUES
        ('policy.admin', 'Policy Analyst', 'Policy Analyst'),
        ('finance.admin', 'Finance Manager', 'Finance Analyst'),
        ('research.admin', 'Research Analyst', 'Research Analyst'),
        ('security.admin', 'Security Manager', 'Security Analyst'),
        ('legal.admin', 'Legal Officer', 'Legal Analyst'),
        ('infrastructure.admin', 'Infrastructure Manager', 'Operations Analyst'),
        ('engineering.admin', 'Engineering Manager', 'Technology Analyst')
) AS data(username, full_name, role_name)
WHERE organisation_name = 'National Digital Infrastructure Ltd';

-- ============================================================
-- SAMPLE ASSESSMENT
-- ============================================================

INSERT INTO assessments (
    organisation_id,
    assessment_name,
    scope_description,
    geographic_scope,
    start_date,
    review_date,
    status,
    created_by
)
SELECT
    o.organisation_id,
    'India Digital Infrastructure Strategic Assessment',
    'External environment assessment for digital infrastructure.',
    'India',
    DATE '2026-01-01',
    DATE '2027-01-01',
    'Active',
    a.analyst_id
FROM organisations o
JOIN analysts a
    ON a.organisation_id = o.organisation_id
WHERE o.organisation_name = 'National Digital Infrastructure Ltd'
AND a.username = 'policy.admin';

-- ============================================================
-- CATEGORY WEIGHTS
-- ============================================================

INSERT INTO category_weights (
    assessment_id,
    category,
    weight
)
SELECT
    assessment_id,
    category,
    CASE category
        WHEN 'Technological' THEN 1.30
        WHEN 'Legal' THEN 1.20
        ELSE 1.00
    END
FROM assessments
CROSS JOIN unnest(enum_range(NULL::factor_category)) AS category;

-- ============================================================
-- SAMPLE FACTORS
-- ============================================================

INSERT INTO factors (
    assessment_id,
    factor_code,
    category,
    factor_title,
    description,
    likelihood,
    impact,
    factor_type,
    owner_id,
    evidence,
    mitigation
)
SELECT
    assessment_id,
    data.factor_code,
    data.category::factor_category,
    data.factor_title,
    data.description,
    data.likelihood,
    data.impact,
    data.factor_type::factor_type,
    analyst_id,
    data.evidence,
    data.mitigation
FROM assessments
CROSS JOIN (
    VALUES
    (
        'P001',
        'Political',
        'Government digital infrastructure policy',
        'Public investment and policy support.',
        4, 5, 'Threat',
        'policy.admin',
        'Government policy monitoring',
        'Monitor policy developments.'
    ),
    (
        'E001',
        'Economic',
        'Interest rate volatility',
        'Financing costs may affect investment.',
        3, 4, 'Threat',
        'finance.admin',
        'Financial market analysis',
        'Apply scenario-based budgeting.'
    ),
    (
        'S001',
        'Social',
        'Digital literacy expansion',
        'Increasing digital literacy creates demand.',
        4, 4, 'Opportunity',
        'research.admin',
        'Digital adoption assessment',
        'Expand accessible services.'
    ),
    (
        'T001',
        'Technological',
        'Cybersecurity threat escalation',
        'Cyberattacks may disrupt infrastructure.',
        5, 5, 'Threat',
        'security.admin',
        'Security threat intelligence',
        'Implement continuous monitoring.'
    ),
    (
        'L001',
        'Legal',
        'Data protection compliance',
        'Privacy obligations affect processing.',
        4, 5, 'Threat',
        'legal.admin',
        'Compliance assessment',
        'Maintain data governance controls.'
    ),
    (
        'ENV001',
        'Environmental',
        'Data centre energy consumption',
        'Energy requirements affect costs.',
        4, 4, 'Threat',
        'infrastructure.admin',
        'Energy consumption assessment',
        'Improve energy efficiency.'
    ),
    (
        'T002',
        'Technological',
        'Cloud automation opportunity',
        'Automation can improve scalability.',
        4, 4, 'Opportunity',
        'engineering.admin',
        'Technology assessment',
        'Evaluate automation investments.'
    )
) AS data(
    factor_code,
    category,
    factor_title,
    description,
    likelihood,
    impact,
    factor_type,
    username,
    evidence,
    mitigation
)
JOIN analysts
    ON analysts.username = data.username;

-- ============================================================
-- EVIDENCE RECORDS
-- ============================================================

INSERT INTO evidence_records (
    factor_id,
    evidence_type,
    source_name,
    observation_date,
    reliability,
    notes,
    recorded_by
)
SELECT
    f.factor_id,
    'Documentary Assessment',
    f.evidence,
    CURRENT_DATE,
    4,
    'Initial assessment evidence record.',
    f.owner_id
FROM factors f;

-- ============================================================
-- MITIGATION ACTIONS
-- ============================================================

INSERT INTO mitigation_actions (
    factor_id,
    action_description,
    responsible_analyst,
    target_date
)
SELECT
    factor_id,
    mitigation,
    owner_id,
    CURRENT_DATE + 90
FROM factors
WHERE factor_type = 'Threat'
AND mitigation IS NOT NULL;

-- ============================================================
-- RETRIEVAL: COMPLETE FACTOR REGISTER
-- ============================================================

SELECT *
FROM factor_analysis
ORDER BY weighted_score DESC, factor_code;

-- ============================================================
-- RETRIEVAL: CATEGORY REPORT
-- ============================================================

SELECT *
FROM executive_dashboard
ORDER BY weighted_total DESC;

-- ============================================================
-- VALIDATION: INVALID SCORE DETECTION
-- ============================================================

SELECT
    factor_id,
    factor_code,
    likelihood,
    impact
FROM factors
WHERE likelihood NOT BETWEEN 1 AND 5
   OR impact NOT BETWEEN 1 AND 5;

-- ============================================================
-- AGGREGATION: THREATS AND OPPORTUNITIES
-- ============================================================

SELECT
    category,
    factor_type,
    COUNT(*) AS total_factors,
    ROUND(AVG(likelihood * impact), 2) AS average_score,
    MAX(likelihood * impact) AS maximum_score
FROM factors
GROUP BY category, factor_type
ORDER BY category, factor_type;

-- ============================================================
-- EVALUATION: PRIORITY REGISTER
-- ============================================================

SELECT
    factor_code,
    factor_title,
    category,
    risk_score,
    weighted_score,
    priority,
    owner
FROM factor_analysis
WHERE priority IN ('Critical', 'High')
ORDER BY weighted_score DESC;

-- ============================================================
-- ELIGIBILITY: FACTORS REQUIRING MANAGEMENT ATTENTION
-- ============================================================

SELECT
    factor_code,
    factor_title,
    owner,
    priority,
    status,
    mitigation
FROM factor_analysis
WHERE priority IN ('Critical', 'High')
AND status <> 'Closed'
ORDER BY weighted_score DESC;

-- ============================================================
-- CTE: CATEGORY CONTRIBUTION ANALYSIS
-- ============================================================

WITH category_totals AS (
    SELECT
        category,
        SUM(weighted_score) AS total_weighted_score
    FROM factor_analysis
    GROUP BY category
),
overall AS (
    SELECT SUM(total_weighted_score) AS grand_total
    FROM category_totals
)
SELECT
    c.category,
    c.total_weighted_score,
    ROUND(
        100.0 * c.total_weighted_score
        / NULLIF(o.grand_total, 0),
        2
    ) AS percentage_contribution
FROM category_totals c
CROSS JOIN overall o
ORDER BY c.total_weighted_score DESC;

-- ============================================================
-- WORKFLOW PROCESSING: TRANSACTIONAL SCORE UPDATE
-- ============================================================

SAVEPOINT before_assessment_update;

CALL update_factor_assessment(
    (SELECT factor_id FROM factors WHERE factor_code = 'E001'),
    4,
    4,
    1
);

-- Trigger automatically records the new version.

RELEASE SAVEPOINT before_assessment_update;

-- ============================================================
-- LIFECYCLE: VALID TRANSITION
-- ============================================================

UPDATE factors
SET status = 'Assessed'
WHERE factor_code = 'T001'
AND status = 'Identified';

-- ============================================================
-- SCENARIO ANALYSIS: INCREASED LIKELIHOOD
-- ============================================================

WITH scenario AS (
    SELECT
        factor_code,
        category,
        likelihood,
        impact,
        LEAST(5, GREATEST(1, likelihood + 1)) AS scenario_likelihood,
        impact AS scenario_impact
    FROM factors
)
SELECT
    factor_code,
    category,
    likelihood * impact AS original_score,
    scenario_likelihood * scenario_impact AS scenario_score
FROM scenario
ORDER BY scenario_score DESC;

-- ============================================================
-- ACTION MONITORING
-- ============================================================

SELECT
    f.factor_code,
    f.factor_title,
    m.action_description,
    a.full_name AS responsible_person,
    m.target_date,
    m.completed,
    CASE
        WHEN m.completed THEN 'Completed'
        WHEN m.target_date < CURRENT_DATE THEN 'Overdue'
        ELSE 'Pending'
    END AS action_status
FROM mitigation_actions m
JOIN factors f ON f.factor_id = m.factor_id
JOIN analysts a ON a.analyst_id = m.responsible_analyst
ORDER BY m.target_date;

-- ============================================================
-- AUDIT REPORT
-- ============================================================

SELECT
    factor_id,
    operation,
    previous_version,
    new_version,
    changed_at,
    previous_values,
    new_values
FROM factor_audit
ORDER BY changed_at DESC;

COMMIT;
