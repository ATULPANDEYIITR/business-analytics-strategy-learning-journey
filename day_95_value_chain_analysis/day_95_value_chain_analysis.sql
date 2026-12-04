-- ================================================================
-- VALUE CHAIN ANALYSIS
-- Identifying Value Creation and Competitive Advantage
-- PostgreSQL 14+
--
-- Implements:
--   1. Organizational value chain structure
--   2. Primary and support activities
--   3. Activity-level financial and performance records
--   4. Industry benchmarking
--   5. Strategic initiatives
--   6. Investment evaluation
--   7. Competitive advantage assessment
--   8. Management reporting
-- ================================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS value_chain_lab;

SET search_path TO value_chain_lab, public;

-- ------------------------------------------------
-- 1. Domain tables
-- ------------------------------------------------

CREATE TABLE IF NOT EXISTS organizations (
    organization_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_name VARCHAR(150) NOT NULL UNIQUE,
    industry VARCHAR(120) NOT NULL,
    currency_code CHAR(3) NOT NULL DEFAULT 'INR',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_currency
        CHECK (currency_code ~ '^[A-Z]{3}$')
);

CREATE TABLE IF NOT EXISTS value_chain_activities (
    activity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id) ON DELETE CASCADE,

    activity_code VARCHAR(20) NOT NULL,
    activity_name VARCHAR(120) NOT NULL,

    activity_category VARCHAR(15) NOT NULL
        CHECK (activity_category IN ('PRIMARY', 'SUPPORT')),

    competitive_driver VARCHAR(200) NOT NULL,

    strategic_importance NUMERIC(5,2) NOT NULL
        CHECK (strategic_importance BETWEEN 0 AND 100),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (organization_id, activity_code),
    UNIQUE (organization_id, activity_name)
);

CREATE TABLE IF NOT EXISTS reporting_periods (
    period_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id) ON DELETE CASCADE,

    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    annual_revenue NUMERIC(18,2) NOT NULL
        CHECK (annual_revenue > 0),

    UNIQUE (organization_id, period_start),

    CHECK (period_end >= period_start)
);

CREATE TABLE IF NOT EXISTS activity_performance (
    performance_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    activity_id BIGINT NOT NULL
        REFERENCES value_chain_activities(activity_id)
        ON DELETE CASCADE,

    period_id BIGINT NOT NULL
        REFERENCES reporting_periods(period_id)
        ON DELETE CASCADE,

    activity_cost NUMERIC(18,2) NOT NULL
        CHECK (activity_cost >= 0),

    performance_score NUMERIC(5,2) NOT NULL
        CHECK (performance_score BETWEEN 0 AND 100),

    benchmark_score NUMERIC(5,2)
        CHECK (benchmark_score BETWEEN 0 AND 100),

    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (activity_id, period_id)
);

CREATE TABLE IF NOT EXISTS strategic_initiatives (
    initiative_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    organization_id BIGINT NOT NULL
        REFERENCES organizations(organization_id)
        ON DELETE CASCADE,

    activity_id BIGINT NOT NULL
        REFERENCES value_chain_activities(activity_id)
        ON DELETE CASCADE,

    initiative_code VARCHAR(30) NOT NULL,
    initiative_name VARCHAR(180) NOT NULL,

    description TEXT NOT NULL,

    investment NUMERIC(18,2) NOT NULL
        CHECK (investment >= 0),

    expected_annual_savings NUMERIC(18,2) NOT NULL
        CHECK (expected_annual_savings >= 0),

    expected_performance_gain NUMERIC(5,2) NOT NULL
        CHECK (expected_performance_gain BETWEEN 0 AND 100),

    duration_years INTEGER NOT NULL
        CHECK (duration_years BETWEEN 1 AND 50),

    discount_rate NUMERIC(7,5) NOT NULL DEFAULT 0.08
        CHECK (discount_rate >= 0 AND discount_rate < 1),

    status VARCHAR(20) NOT NULL DEFAULT 'PROPOSED'
        CHECK (status IN (
            'PROPOSED',
            'APPROVED',
            'IMPLEMENTED',
            'REJECTED'
        )),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (organization_id, initiative_code)
);

CREATE TABLE IF NOT EXISTS initiative_reviews (
    review_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    initiative_id BIGINT NOT NULL
        REFERENCES strategic_initiatives(initiative_id)
        ON DELETE CASCADE,

    reviewer_role VARCHAR(50) NOT NULL,

    decision VARCHAR(20) NOT NULL
        CHECK (decision IN ('APPROVE', 'REJECT', 'REQUEST_CHANGES')),

    comments TEXT NOT NULL DEFAULT '',

    reviewed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------
-- 2. Performance indexes
-- ------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_activity_organization
    ON value_chain_activities(organization_id, activity_category);

CREATE INDEX IF NOT EXISTS idx_performance_period
    ON activity_performance(period_id, activity_id);

CREATE INDEX IF NOT EXISTS idx_initiative_status
    ON strategic_initiatives(organization_id, status);

CREATE INDEX IF NOT EXISTS idx_initiative_activity
    ON strategic_initiatives(activity_id);

-- ------------------------------------------------
-- 3. Integrity triggers
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION validate_activity_organization()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    activity_organization BIGINT;
BEGIN
    SELECT organization_id
    INTO activity_organization
    FROM value_chain_activities
    WHERE activity_id = NEW.activity_id;

    IF activity_organization IS DISTINCT FROM NEW.organization_id THEN
        RAISE EXCEPTION
            'Initiative organization does not match activity organization';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_activity_organization
ON strategic_initiatives;

CREATE TRIGGER trg_validate_activity_organization
BEFORE INSERT OR UPDATE OF organization_id, activity_id
ON strategic_initiatives
FOR EACH ROW
EXECUTE FUNCTION validate_activity_organization();


CREATE OR REPLACE FUNCTION validate_performance_period()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    activity_organization BIGINT;
    period_organization BIGINT;
BEGIN
    SELECT organization_id
    INTO activity_organization
    FROM value_chain_activities
    WHERE activity_id = NEW.activity_id;

    SELECT organization_id
    INTO period_organization
    FROM reporting_periods
    WHERE period_id = NEW.period_id;

    IF activity_organization IS DISTINCT FROM period_organization THEN
        RAISE EXCEPTION
            'Activity and reporting period must belong to the same organization';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_performance_period
ON activity_performance;

CREATE TRIGGER trg_validate_performance_period
BEFORE INSERT OR UPDATE OF activity_id, period_id
ON activity_performance
FOR EACH ROW
EXECUTE FUNCTION validate_performance_period();


CREATE OR REPLACE FUNCTION validate_initiative_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.status = OLD.status THEN
        RETURN NEW;
    END IF;

    IF OLD.status = 'PROPOSED'
       AND NEW.status IN ('APPROVED', 'REJECTED') THEN
        RETURN NEW;
    END IF;

    IF OLD.status = 'APPROVED'
       AND NEW.status IN ('IMPLEMENTED', 'REJECTED') THEN
        RETURN NEW;
    END IF;

    RAISE EXCEPTION
        'Invalid initiative transition: % to %',
        OLD.status,
        NEW.status;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_initiative_transition
ON strategic_initiatives;

CREATE TRIGGER trg_validate_initiative_transition
BEFORE UPDATE OF status
ON strategic_initiatives
FOR EACH ROW
EXECUTE FUNCTION validate_initiative_transition();

-- ------------------------------------------------
-- 4. Activity-level reporting view
-- ------------------------------------------------

CREATE OR REPLACE VIEW activity_analysis AS
SELECT
    o.organization_name,
    o.industry,
    rp.period_id,
    rp.period_start,
    rp.period_end,
    va.activity_id,
    va.activity_code,
    va.activity_name,
    va.activity_category,
    va.competitive_driver,
    va.strategic_importance,
    ap.activity_cost,
    ap.performance_score,
    ap.benchmark_score,

    CASE
        WHEN ap.benchmark_score IS NULL THEN 'UNBENCHMARKED'
        WHEN ap.performance_score - ap.benchmark_score >= 10
            THEN 'COMPETITIVE_STRENGTH'
        WHEN ap.performance_score - ap.benchmark_score <= -10
            THEN 'COMPETITIVE_WEAKNESS'
        ELSE 'INDUSTRY_PARITY'
    END AS competitive_position,

    ap.performance_score - ap.benchmark_score AS benchmark_gap,

    CASE
        WHEN ap.activity_cost = 0 THEN 0
        ELSE ap.activity_cost
    END AS recorded_activity_cost

FROM value_chain_activities va
JOIN organizations o
    ON o.organization_id = va.organization_id
JOIN activity_performance ap
    ON ap.activity_id = va.activity_id
JOIN reporting_periods rp
    ON rp.period_id = ap.period_id;

-- ------------------------------------------------
-- 5. Financial and strategic analysis function
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_value_chain_summary(
    p_organization_id BIGINT,
    p_period_id BIGINT
)
RETURNS TABLE (
    annual_revenue NUMERIC,
    primary_cost NUMERIC,
    support_cost NUMERIC,
    total_cost NUMERIC,
    operating_surplus NUMERIC,
    operating_margin NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        rp.annual_revenue,

        COALESCE(
            SUM(ap.activity_cost) FILTER (
                WHERE va.activity_category = 'PRIMARY'
            ), 0
        ),

        COALESCE(
            SUM(ap.activity_cost) FILTER (
                WHERE va.activity_category = 'SUPPORT'
            ), 0
        ),

        COALESCE(SUM(ap.activity_cost), 0),

        rp.annual_revenue - COALESCE(SUM(ap.activity_cost), 0),

        ROUND(
            (
                rp.annual_revenue - COALESCE(SUM(ap.activity_cost), 0)
            ) / NULLIF(rp.annual_revenue, 0) * 100,
            2
        )

    FROM reporting_periods rp
    LEFT JOIN activity_performance ap
        ON ap.period_id = rp.period_id
    LEFT JOIN value_chain_activities va
        ON va.activity_id = ap.activity_id

    WHERE rp.organization_id = p_organization_id
      AND rp.period_id = p_period_id

    GROUP BY rp.period_id, rp.annual_revenue;
END;
$$;

-- ------------------------------------------------
-- 6. Weighted value creation score
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_value_creation_score(
    p_period_id BIGINT
)
RETURNS NUMERIC
LANGUAGE sql
STABLE
AS $$
    SELECT ROUND(
        COALESCE(
            SUM(ap.performance_score * va.strategic_importance)
            / NULLIF(SUM(va.strategic_importance), 0),
            0
        ),
        2
    )
    FROM activity_performance ap
    JOIN value_chain_activities va
        ON va.activity_id = ap.activity_id
    WHERE ap.period_id = p_period_id;
$$;

-- ------------------------------------------------
-- 7. Strategic initiative NPV function
-- ------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_initiative_npv(
    p_initiative_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_investment NUMERIC;
    v_savings NUMERIC;
    v_discount NUMERIC;
    v_duration INTEGER;
    v_present_value NUMERIC := 0;
    v_year INTEGER;
BEGIN
    SELECT
        investment,
        expected_annual_savings,
        discount_rate,
        duration_years
    INTO
        v_investment,
        v_savings,
        v_discount,
        v_duration
    FROM strategic_initiatives
    WHERE initiative_id = p_initiative_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown initiative: %', p_initiative_id;
    END IF;

    FOR v_year IN 1..v_duration LOOP
        v_present_value := v_present_value
            + v_savings / POWER(1 + v_discount, v_year);
    END LOOP;

    RETURN ROUND(v_present_value - v_investment, 2);
END;
$$;

-- ------------------------------------------------
-- 8. Stored procedure for activity cost recording
-- ------------------------------------------------

CREATE OR REPLACE PROCEDURE record_activity_performance(
    p_activity_id BIGINT,
    p_period_id BIGINT,
    p_cost NUMERIC,
    p_score NUMERIC,
    p_benchmark NUMERIC DEFAULT NULL
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_cost IS NULL OR p_cost < 0 THEN
        RAISE EXCEPTION 'Activity cost must be non-negative';
    END IF;

    IF p_score IS NULL OR p_score < 0 OR p_score > 100 THEN
        RAISE EXCEPTION 'Performance score must be between 0 and 100';
    END IF;

    IF p_benchmark IS NOT NULL
       AND (p_benchmark < 0 OR p_benchmark > 100) THEN
        RAISE EXCEPTION 'Benchmark must be between 0 and 100';
    END IF;

    INSERT INTO activity_performance (
        activity_id,
        period_id,
        activity_cost,
        performance_score,
        benchmark_score
    )
    VALUES (
        p_activity_id,
        p_period_id,
        p_cost,
        p_score,
        p_benchmark
    )
    ON CONFLICT (activity_id, period_id)
    DO UPDATE SET
        activity_cost = EXCLUDED.activity_cost,
        performance_score = EXCLUDED.performance_score,
        benchmark_score = EXCLUDED.benchmark_score,
        recorded_at = CURRENT_TIMESTAMP;
END;
$$;

-- ------------------------------------------------
-- 9. Sample organization
-- ------------------------------------------------

INSERT INTO organizations (
    organization_name,
    industry,
    currency_code
)
VALUES (
    'Apex Manufacturing',
    'Industrial Manufacturing',
    'INR'
)
ON CONFLICT (organization_name) DO NOTHING;

INSERT INTO reporting_periods (
    organization_id,
    period_start,
    period_end,
    annual_revenue
)
SELECT
    organization_id,
    DATE '2026-04-01',
    DATE '2027-03-31',
    10000000
FROM organizations
WHERE organization_name = 'Apex Manufacturing'
ON CONFLICT (organization_id, period_start) DO NOTHING;

INSERT INTO value_chain_activities (
    organization_id,
    activity_code,
    activity_name,
    activity_category,
    competitive_driver,
    strategic_importance
)
SELECT
    o.organization_id,
    v.activity_code,
    v.activity_name,
    v.activity_category,
    v.competitive_driver,
    v.strategic_importance
FROM organizations o
CROSS JOIN (
    VALUES
    ('A01', 'Inbound Logistics', 'PRIMARY',
     'Supplier coordination', 80::NUMERIC),

    ('A02', 'Operations', 'PRIMARY',
     'Production efficiency', 100::NUMERIC),

    ('A03', 'Outbound Logistics', 'PRIMARY',
     'Delivery reliability', 75::NUMERIC),

    ('A04', 'Marketing and Sales', 'PRIMARY',
     'Brand differentiation', 85::NUMERIC),

    ('A05', 'Service', 'PRIMARY',
     'Customer retention', 90::NUMERIC),

    ('A06', 'Procurement', 'SUPPORT',
     'Strategic sourcing', 85::NUMERIC),

    ('A07', 'Technology Development', 'SUPPORT',
     'Process innovation', 95::NUMERIC),

    ('A08', 'Human Resource Management', 'SUPPORT',
     'Workforce capability', 70::NUMERIC),

    ('A09', 'Firm Infrastructure', 'SUPPORT',
     'Organizational governance', 80::NUMERIC)
) AS v(
    activity_code,
    activity_name,
    activity_category,
    competitive_driver,
    strategic_importance
)
WHERE o.organization_name = 'Apex Manufacturing'
ON CONFLICT (organization_id, activity_code) DO NOTHING;

-- ------------------------------------------------
-- 10. Sample activity performance and cost records
-- ------------------------------------------------

INSERT INTO activity_performance (
    activity_id,
    period_id,
    activity_cost,
    performance_score,
    benchmark_score
)
SELECT
    va.activity_id,
    rp.period_id,
    v.activity_cost,
    v.performance_score,
    v.benchmark_score
FROM organizations o
JOIN reporting_periods rp
    ON rp.organization_id = o.organization_id
JOIN (
    VALUES
    ('A01', 700000::NUMERIC, 78::NUMERIC, 80::NUMERIC),
    ('A02', 2400000, 88, 82),
    ('A03', 850000, 82, 85),
    ('A04', 1000000, 74, 78),
    ('A05', 450000, 91, 80),
    ('A06', 550000, 76, 80),
    ('A07', 800000, 86, 80),
    ('A08', 650000, 79, 82),
    ('A09', 600000, 83, 80)
) AS v(
    activity_code,
    activity_cost,
    performance_score,
    benchmark_score
)
    ON TRUE
JOIN value_chain_activities va
    ON va.organization_id = o.organization_id
   AND va.activity_code = v.activity_code
WHERE o.organization_name = 'Apex Manufacturing'
ON CONFLICT (activity_id, period_id) DO NOTHING;

-- ------------------------------------------------
-- 11. Strategic improvement initiatives
-- ------------------------------------------------

INSERT INTO strategic_initiatives (
    organization_id,
    activity_id,
    initiative_code,
    initiative_name,
    description,
    investment,
    expected_annual_savings,
    expected_performance_gain,
    duration_years,
    discount_rate,
    status
)
SELECT
    o.organization_id,
    va.activity_id,
    v.initiative_code,
    v.initiative_name,
    v.description,
    v.investment,
    v.annual_savings,
    v.performance_gain,
    v.duration_years,
    0.08,
    'PROPOSED'
FROM organizations o
JOIN (
    VALUES
    (
        'A02',
        'I01',
        'Production Automation',
        'Automated production and predictive maintenance',
        300000::NUMERIC,
        180000::NUMERIC,
        8::NUMERIC,
        3
    ),
    (
        'A01',
        'I02',
        'Supplier Integration',
        'Supplier integration and inventory optimization',
        120000,
        75000,
        5,
        3
    )
) AS v(
    activity_code,
    initiative_code,
    initiative_name,
    description,
    investment,
    annual_savings,
    performance_gain,
    duration_years
)
    ON TRUE
JOIN value_chain_activities va
    ON va.organization_id = o.organization_id
   AND va.activity_code = v.activity_code
WHERE o.organization_name = 'Apex Manufacturing'
ON CONFLICT (organization_id, initiative_code) DO NOTHING;

-- ------------------------------------------------
-- 12. Initiative review records
-- ------------------------------------------------

INSERT INTO initiative_reviews (
    initiative_id,
    reviewer_role,
    decision,
    comments
)
SELECT
    initiative_id,
    'OPERATIONS_MANAGER',
    'REQUEST_CHANGES',
    'Validate production downtime assumptions.'
FROM strategic_initiatives
WHERE initiative_code = 'I01'
AND organization_id = (
    SELECT organization_id
    FROM organizations
    WHERE organization_name = 'Apex Manufacturing'
)
AND NOT EXISTS (
    SELECT 1
    FROM initiative_reviews r
    WHERE r.initiative_id = strategic_initiatives.initiative_id
);

-- ------------------------------------------------
-- 13. Transactional demonstration
-- ------------------------------------------------

-- Record an updated performance observation atomically.
SAVEPOINT before_performance_update;

DO $$
DECLARE
    v_activity_id BIGINT;
    v_period_id BIGINT;
BEGIN
    SELECT activity_id
    INTO v_activity_id
    FROM value_chain_activities
    WHERE activity_code = 'A02'
      AND organization_id = (
          SELECT organization_id
          FROM organizations
          WHERE organization_name = 'Apex Manufacturing'
      );

    SELECT period_id
    INTO v_period_id
    FROM reporting_periods
    WHERE period_start = DATE '2026-04-01'
      AND organization_id = (
          SELECT organization_id
          FROM organizations
          WHERE organization_name = 'Apex Manufacturing'
      );

    CALL record_activity_performance(
        v_activity_id,
        v_period_id,
        2400000,
        88,
        82
    );
END;
$$;

-- ------------------------------------------------
-- 14. Retrieval and financial reporting
-- ------------------------------------------------

SELECT *
FROM activity_analysis
WHERE organization_name = 'Apex Manufacturing'
ORDER BY activity_category, activity_name;

SELECT
    o.organization_name,
    rp.period_start,
    summary.*
FROM organizations o
JOIN reporting_periods rp
    ON rp.organization_id = o.organization_id
CROSS JOIN LATERAL calculate_value_chain_summary(
    o.organization_id,
    rp.period_id
) AS summary
WHERE o.organization_name = 'Apex Manufacturing';

-- ------------------------------------------------
-- 15. Activity cost aggregation
-- ------------------------------------------------

SELECT
    va.activity_category,
    SUM(ap.activity_cost) AS category_cost,
    ROUND(
        SUM(ap.activity_cost) /
        NULLIF(rp.annual_revenue, 0) * 100,
        2
    ) AS percentage_of_revenue,
    ROUND(AVG(ap.performance_score), 2) AS average_performance
FROM value_chain_activities va
JOIN activity_performance ap
    ON ap.activity_id = va.activity_id
JOIN reporting_periods rp
    ON rp.period_id = ap.period_id
GROUP BY
    va.activity_category,
    rp.annual_revenue
ORDER BY va.activity_category;

-- ------------------------------------------------
-- 16. Competitive advantage and improvement priorities
-- ------------------------------------------------

SELECT
    activity_name,
    activity_category,
    activity_cost,
    performance_score,
    benchmark_score,
    competitive_position,
    benchmark_gap,

    ROUND(
        strategic_importance *
        (100 - performance_score) / 100,
        2
    ) AS improvement_priority

FROM activity_analysis
WHERE organization_name = 'Apex Manufacturing'
ORDER BY improvement_priority DESC;

-- ------------------------------------------------
-- 17. Cost and performance opportunity identification
-- ------------------------------------------------

WITH activity_costs AS (
    SELECT
        va.activity_id,
        va.activity_name,
        va.strategic_importance,
        ap.activity_cost,
        ap.performance_score,
        SUM(ap.activity_cost) OVER (
            PARTITION BY ap.period_id
        ) AS total_cost
    FROM value_chain_activities va
    JOIN activity_performance ap
        ON ap.activity_id = va.activity_id
)
SELECT
    activity_name,
    activity_cost,
    ROUND(
        activity_cost / NULLIF(total_cost, 0) * 100,
        2
    ) AS cost_share_percentage,
    performance_score,
    ROUND(
        strategic_importance *
        (100 - performance_score) / 100,
        2
    ) AS improvement_priority
FROM activity_costs
WHERE activity_cost / NULLIF(total_cost, 0) >= 0.10
  AND performance_score < 80
ORDER BY improvement_priority DESC;

-- ------------------------------------------------
-- 18. Value creation score
-- ------------------------------------------------

SELECT
    organization_name,
    calculate_value_creation_score(rp.period_id)
        AS weighted_value_creation_score
FROM organizations o
JOIN reporting_periods rp
    ON rp.organization_id = o.organization_id
WHERE organization_name = 'Apex Manufacturing';

-- ------------------------------------------------
-- 19. Initiative investment evaluation
-- ------------------------------------------------

SELECT
    initiative_code,
    initiative_name,
    investment,
    expected_annual_savings,
    calculate_initiative_npv(initiative_id) AS net_present_value,
    CASE
        WHEN calculate_initiative_npv(initiative_id) > 0
            THEN 'FINANCIALLY VIABLE'
        ELSE 'REVIEW REQUIRED'
    END AS investment_assessment,
    status
FROM strategic_initiatives
WHERE organization_id = (
    SELECT organization_id
    FROM organizations
    WHERE organization_name = 'Apex Manufacturing'
)
ORDER BY net_present_value DESC;

-- ------------------------------------------------
-- 20. Reporting of strategic initiative states
-- ------------------------------------------------

SELECT
    status,
    COUNT(*) AS initiative_count,
    SUM(investment) AS proposed_investment,
    SUM(expected_annual_savings) AS expected_annual_savings
FROM strategic_initiatives
GROUP BY status
ORDER BY status;

-- ------------------------------------------------
-- 21. Invalid financial observation demonstration
-- ------------------------------------------------

-- This block demonstrates validation without aborting
-- the complete reporting transaction.

DO $$
DECLARE
    validation_failed BOOLEAN := FALSE;
BEGIN
    BEGIN
        CALL record_activity_performance(
            -1,
            -1,
            -100,
            150,
            80
        );
    EXCEPTION
        WHEN OTHERS THEN
            validation_failed := TRUE;
            RAISE NOTICE 'Invalid activity observation rejected: %',
                SQLERRM;
    END;

    IF NOT validation_failed THEN
        RAISE EXCEPTION
            'Invalid observation was unexpectedly accepted';
    END IF;
END;
$$;

-- ------------------------------------------------
-- 22. Commit
-- ------------------------------------------------

COMMIT;
