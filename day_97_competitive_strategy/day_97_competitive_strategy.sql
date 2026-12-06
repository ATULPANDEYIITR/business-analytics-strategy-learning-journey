/*
===============================================================================
COMPETITIVE STRATEGY AND COMPETITOR ANALYSIS
PostgreSQL 15+

Database capabilities:
- Competitor intelligence
- Market positioning
- Market segmentation
- Strategic groups
- SWOT analysis
- Porter's Five Forces
- Competitive benchmarking
- Strategic observations
- Investment governance
- Strategic decisions
- Audit logging
- Market-share analysis
- Reporting and evaluation

Execute the script using a PostgreSQL account permitted to create schemas.
===============================================================================
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS strategy;

SET search_path TO strategy, public;

-- ============================================================================
-- 1. DOMAIN TYPES
-- ============================================================================

CREATE TYPE positioning_type AS ENUM (
    'cost_leadership',
    'differentiation',
    'focus',
    'integrated'
);

CREATE TYPE decision_type AS ENUM (
    'market_expansion',
    'product_differentiation',
    'cost_reduction',
    'market_defense',
    'strategic_repositioning'
);

CREATE TYPE decision_status AS ENUM (
    'pending',
    'approved',
    'rejected',
    'cancelled'
);

CREATE TYPE threat_level AS ENUM (
    'low',
    'moderate',
    'high'
);

CREATE TYPE observation_category AS ENUM (
    'pricing',
    'product',
    'innovation',
    'distribution',
    'marketing',
    'acquisition',
    'regulation',
    'customer_experience'
);

-- ============================================================================
-- 2. ORGANIZATIONS AND COMPETITORS
-- ============================================================================

CREATE TABLE companies (
    company_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    company_name VARCHAR(150) NOT NULL UNIQUE,

    market_share NUMERIC(6,2) NOT NULL
        CHECK (market_share BETWEEN 0 AND 100),

    price_index NUMERIC(6,2) NOT NULL
        CHECK (price_index BETWEEN 0 AND 100),

    product_quality NUMERIC(5,2) NOT NULL
        CHECK (product_quality BETWEEN 0 AND 100),

    innovation_score NUMERIC(5,2) NOT NULL
        CHECK (innovation_score BETWEEN 0 AND 100),

    customer_satisfaction NUMERIC(5,2) NOT NULL
        CHECK (customer_satisfaction BETWEEN 0 AND 100),

    distribution_strength NUMERIC(5,2) NOT NULL
        CHECK (distribution_strength BETWEEN 0 AND 100),

    brand_strength NUMERIC(5,2) NOT NULL
        CHECK (brand_strength BETWEEN 0 AND 100),

    operational_efficiency NUMERIC(5,2) NOT NULL
        CHECK (operational_efficiency BETWEEN 0 AND 100),

    positioning positioning_type NOT NULL,

    is_own_company BOOLEAN NOT NULL DEFAULT FALSE,

    active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX uq_single_own_company
ON companies (is_own_company)
WHERE is_own_company = TRUE;

CREATE INDEX idx_companies_market_share
ON companies (market_share DESC)
WHERE active = TRUE;

CREATE INDEX idx_companies_positioning
ON companies (positioning);

-- ============================================================================
-- 3. MARKET SEGMENTS
-- ============================================================================

CREATE TABLE market_segments (
    segment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    segment_name VARCHAR(150) NOT NULL UNIQUE,

    estimated_market_size NUMERIC(18,2) NOT NULL
        CHECK (estimated_market_size > 0),

    growth_rate NUMERIC(6,2) NOT NULL
        CHECK (growth_rate BETWEEN 0 AND 100),

    profitability NUMERIC(5,2) NOT NULL
        CHECK (profitability BETWEEN 0 AND 100),

    accessibility NUMERIC(5,2) NOT NULL
        CHECK (accessibility BETWEEN 0 AND 100),

    strategic_fit NUMERIC(5,2) NOT NULL
        CHECK (strategic_fit BETWEEN 0 AND 100),

    active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE INDEX idx_market_segments_active
ON market_segments (active, growth_rate DESC);

CREATE TABLE company_segment_positions (
    company_id BIGINT NOT NULL
        REFERENCES companies(company_id) ON DELETE CASCADE,

    segment_id BIGINT NOT NULL
        REFERENCES market_segments(segment_id) ON DELETE CASCADE,

    estimated_share NUMERIC(6,2) NOT NULL
        CHECK (estimated_share BETWEEN 0 AND 100),

    competitive_strength NUMERIC(5,2) NOT NULL
        CHECK (competitive_strength BETWEEN 0 AND 100),

    PRIMARY KEY (company_id, segment_id)
);

-- ============================================================================
-- 4. PORTER'S FIVE FORCES
-- ============================================================================

CREATE TABLE market_force_assessments (
    assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_name VARCHAR(150) NOT NULL,

    assessment_date DATE NOT NULL DEFAULT CURRENT_DATE,

    supplier_power SMALLINT NOT NULL
        CHECK (supplier_power BETWEEN 1 AND 5),

    buyer_power SMALLINT NOT NULL
        CHECK (buyer_power BETWEEN 1 AND 5),

    competitive_rivalry SMALLINT NOT NULL
        CHECK (competitive_rivalry BETWEEN 1 AND 5),

    substitute_threat SMALLINT NOT NULL
        CHECK (substitute_threat BETWEEN 1 AND 5),

    entrant_threat SMALLINT NOT NULL
        CHECK (entrant_threat BETWEEN 1 AND 5),

    analyst_notes TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (market_name, assessment_date)
);

-- ============================================================================
-- 5. SWOT ANALYSIS
-- ============================================================================

CREATE TABLE swot_entries (
    swot_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    company_id BIGINT NOT NULL
        REFERENCES companies(company_id) ON DELETE CASCADE,

    category VARCHAR(20) NOT NULL
        CHECK (
            category IN (
                'strength',
                'weakness',
                'opportunity',
                'threat'
            )
        ),

    description TEXT NOT NULL
        CHECK (length(trim(description)) > 0),

    impact SMALLINT NOT NULL
        CHECK (impact BETWEEN 1 AND 5),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_swot_company_category
ON swot_entries(company_id, category);

-- ============================================================================
-- 6. COMPETITOR INTELLIGENCE
-- ============================================================================

CREATE TABLE competitor_observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    competitor_id BIGINT NOT NULL
        REFERENCES companies(company_id),

    category observation_category NOT NULL,

    description TEXT NOT NULL
        CHECK (length(trim(description)) > 0),

    severity SMALLINT NOT NULL
        CHECK (severity BETWEEN 1 AND 5),

    source_reference VARCHAR(500),

    observed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    verified BOOLEAN NOT NULL DEFAULT FALSE,

    verified_at TIMESTAMPTZ
);

CREATE INDEX idx_observations_competitor_date
ON competitor_observations(
    competitor_id,
    observed_at DESC
);

CREATE INDEX idx_observations_high_priority
ON competitor_observations(severity DESC, observed_at DESC)
WHERE severity >= 4;

-- ============================================================================
-- 7. STRATEGIC DECISIONS AND INVESTMENT GOVERNANCE
-- ============================================================================

CREATE TABLE strategic_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    company_id BIGINT NOT NULL
        REFERENCES companies(company_id),

    decision decision_type NOT NULL,

    title VARCHAR(200) NOT NULL,

    justification TEXT NOT NULL,

    investment_amount NUMERIC(18,2) NOT NULL
        CHECK (investment_amount >= 0),

    available_budget NUMERIC(18,2) NOT NULL
        CHECK (available_budget >= 0),

    regulatory_approved BOOLEAN NOT NULL DEFAULT FALSE,

    risk_assessment_completed BOOLEAN NOT NULL DEFAULT FALSE,

    status decision_status NOT NULL DEFAULT 'pending',

    submitted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    evaluated_at TIMESTAMPTZ,

    evaluation_reason TEXT
);

CREATE INDEX idx_decisions_status_date
ON strategic_decisions(status, submitted_at DESC);

-- ============================================================================
-- 8. STRATEGIC DECISION AUDIT
-- ============================================================================

CREATE TABLE decision_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    decision_id BIGINT NOT NULL
        REFERENCES strategic_decisions(decision_id),

    previous_status decision_status,

    new_status decision_status NOT NULL,

    reason TEXT,

    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- 9. COMPANY UPDATED-AT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION update_company_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_company_timestamp
BEFORE UPDATE ON companies
FOR EACH ROW
EXECUTE FUNCTION update_company_timestamp();

-- ============================================================================
-- 10. STRATEGIC DECISION VALIDATION TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION validate_decision_transition()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN

        IF OLD.status IN ('approved', 'rejected', 'cancelled')
           AND NEW.status <> OLD.status THEN

            RAISE EXCEPTION
                'Finalized strategic decisions cannot be changed';

        END IF;

        IF OLD.status = 'pending'
           AND NEW.status NOT IN (
               'pending',
               'approved',
               'rejected',
               'cancelled'
           ) THEN

            RAISE EXCEPTION 'Invalid decision transition';

        END IF;

    END IF;

    IF NEW.status IN ('approved', 'rejected') THEN
        NEW.evaluated_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_decision_transition
BEFORE UPDATE ON strategic_decisions
FOR EACH ROW
EXECUTE FUNCTION validate_decision_transition();

-- ============================================================================
-- 11. DECISION AUDIT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION audit_decision_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status IS DISTINCT FROM NEW.status THEN

        INSERT INTO decision_audit (
            decision_id,
            previous_status,
            new_status,
            reason
        )
        VALUES (
            NEW.decision_id,
            OLD.status,
            NEW.status,
            NEW.evaluation_reason
        );

    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_decision_audit
AFTER UPDATE ON strategic_decisions
FOR EACH ROW
EXECUTE FUNCTION audit_decision_status();

-- ============================================================================
-- 12. COMPETITIVE SCORE FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_competitive_score(
    p_company_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    result NUMERIC;
BEGIN
    SELECT
        ROUND(
            (
                market_share * 0.15
                + GREATEST(0, LEAST(100, 200 - price_index)) * 0.15
                + product_quality * 0.15
                + innovation_score * 0.15
                + customer_satisfaction * 0.15
                + distribution_strength * 0.10
                + brand_strength * 0.10
                + operational_efficiency * 0.05
            ),
            2
        )
    INTO result
    FROM companies
    WHERE company_id = p_company_id
      AND active = TRUE;

    IF result IS NULL THEN
        RAISE EXCEPTION
            'Company does not exist or is inactive: %',
            p_company_id;
    END IF;

    RETURN result;
END;
$$;

-- ============================================================================
-- 13. MARKET PRESSURE FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_market_pressure(
    p_assessment_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    average_rating NUMERIC;
BEGIN
    SELECT (
        supplier_power +
        buyer_power +
        competitive_rivalry +
        substitute_threat +
        entrant_threat
    ) / 5.0
    INTO average_rating
    FROM market_force_assessments
    WHERE assessment_id = p_assessment_id;

    IF average_rating IS NULL THEN
        RAISE EXCEPTION 'Market assessment not found.';
    END IF;

    RETURN ROUND((average_rating - 1) * 25, 2);
END;
$$;

-- ============================================================================
-- 14. MARKET SEGMENT ATTRACTIVENESS FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_segment_attractiveness(
    p_segment_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    result NUMERIC;
BEGIN
    SELECT ROUND(
        growth_rate * 0.20
        + profitability * 0.30
        + accessibility * 0.20
        + strategic_fit * 0.30,
        2
    )
    INTO result
    FROM market_segments
    WHERE segment_id = p_segment_id
      AND active = TRUE;

    IF result IS NULL THEN
        RAISE EXCEPTION 'Active market segment not found.';
    END IF;

    RETURN result;
END;
$$;

-- ============================================================================
-- 15. STRATEGIC DECISION EVALUATION PROCEDURE
-- ============================================================================

CREATE OR REPLACE PROCEDURE evaluate_strategic_decision(
    p_decision_id BIGINT,
    p_market_pressure NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    decision_record strategic_decisions%ROWTYPE;
    rejection_reasons TEXT[] := ARRAY[]::TEXT[];
    final_status decision_status;
BEGIN
    IF p_market_pressure < 0 OR p_market_pressure > 100 THEN
        RAISE EXCEPTION 'Market pressure must be between 0 and 100.';
    END IF;

    SELECT *
    INTO decision_record
    FROM strategic_decisions
    WHERE decision_id = p_decision_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Strategic decision not found: %', p_decision_id;
    END IF;

    IF decision_record.status <> 'pending' THEN
        RAISE EXCEPTION 'Only pending decisions can be evaluated.';
    END IF;

    IF decision_record.investment_amount >
       decision_record.available_budget THEN

        rejection_reasons := array_append(
            rejection_reasons,
            'Investment exceeds available budget'
        );
    END IF;

    IF NOT decision_record.regulatory_approved THEN
        rejection_reasons := array_append(
            rejection_reasons,
            'Regulatory approval missing'
        );
    END IF;

    IF NOT decision_record.risk_assessment_completed THEN
        rejection_reasons := array_append(
            rejection_reasons,
            'Risk assessment incomplete'
        );
    END IF;

    IF p_market_pressure >= 75
       AND decision_record.decision = 'market_expansion' THEN

        rejection_reasons := array_append(
            rejection_reasons,
            'High market pressure requires additional strategic review'
        );
    END IF;

    IF cardinality(rejection_reasons) = 0 THEN
        final_status := 'approved';
    ELSE
        final_status := 'rejected';
    END IF;

    UPDATE strategic_decisions
    SET
        status = final_status,
        evaluation_reason = CASE
            WHEN cardinality(rejection_reasons) = 0
                THEN 'All governance requirements satisfied'
            ELSE array_to_string(rejection_reasons, '; ')
        END
    WHERE decision_id = p_decision_id;

END;
$$;

-- ============================================================================
-- 16. REPORTING VIEWS
-- ============================================================================

CREATE OR REPLACE VIEW competitive_benchmark AS
SELECT
    company_id,
    company_name,
    market_share,
    positioning,

    ROUND(
        (
            market_share * 0.15
            + GREATEST(0, LEAST(100, 200 - price_index)) * 0.15
            + product_quality * 0.15
            + innovation_score * 0.15
            + customer_satisfaction * 0.15
            + distribution_strength * 0.10
            + brand_strength * 0.10
            + operational_efficiency * 0.05
        ),
        2
    ) AS competitive_score,

    DENSE_RANK() OVER (
        ORDER BY
            (
                market_share * 0.15
                + GREATEST(0, LEAST(100, 200 - price_index)) * 0.15
                + product_quality * 0.15
                + innovation_score * 0.15
                + customer_satisfaction * 0.15
                + distribution_strength * 0.10
                + brand_strength * 0.10
                + operational_efficiency * 0.05
            ) DESC
    ) AS competitive_rank

FROM companies
WHERE active = TRUE;

CREATE OR REPLACE VIEW market_segment_ranking AS
SELECT
    segment_id,
    segment_name,
    estimated_market_size,
    growth_rate,

    ROUND(
        growth_rate * 0.20
        + profitability * 0.30
        + accessibility * 0.20
        + strategic_fit * 0.30,
        2
    ) AS attractiveness_score,

    DENSE_RANK() OVER (
        ORDER BY (
            growth_rate * 0.20
            + profitability * 0.30
            + accessibility * 0.20
            + strategic_fit * 0.30
        ) DESC
    ) AS segment_rank

FROM market_segments
WHERE active = TRUE;

CREATE OR REPLACE VIEW strategic_group_analysis AS
SELECT
    positioning,
    COUNT(*) AS company_count,
    ROUND(AVG(price_index), 2) AS average_price_index,
    ROUND(AVG(product_quality), 2) AS average_product_quality,
    ROUND(AVG(innovation_score), 2) AS average_innovation,
    ROUND(AVG(market_share), 2) AS average_market_share
FROM companies
WHERE active = TRUE
GROUP BY positioning;

CREATE OR REPLACE VIEW competitor_threat_report AS
SELECT
    c.company_name,
    o.category,
    COUNT(*) AS observation_count,
    MAX(o.severity) AS highest_severity,
    MAX(o.observed_at) AS latest_observation
FROM competitor_observations o
JOIN companies c
    ON c.company_id = o.competitor_id
GROUP BY c.company_name, o.category;

-- ============================================================================
-- 17. SAMPLE COMPANY DATA
-- ============================================================================

INSERT INTO companies (
    company_name,
    market_share,
    price_index,
    product_quality,
    innovation_score,
    customer_satisfaction,
    distribution_strength,
    brand_strength,
    operational_efficiency,
    positioning,
    is_own_company
)
VALUES
(
    'Apex Technologies',
    22, 105, 84, 78, 82, 75, 80, 76,
    'differentiation',
    TRUE
),
(
    'Vertex Systems',
    35, 95, 82, 85, 79, 90, 88, 84,
    'integrated',
    FALSE
),
(
    'Nova Digital',
    18, 80, 73, 70, 76, 68, 72, 90,
    'cost_leadership',
    FALSE
),
(
    'Orion Innovations',
    12, 120, 94, 95, 88, 65, 85, 70,
    'differentiation',
    FALSE
);

-- ============================================================================
-- 18. MARKET SEGMENT DATA
-- ============================================================================

INSERT INTO market_segments (
    segment_name,
    estimated_market_size,
    growth_rate,
    profitability,
    accessibility,
    strategic_fit
)
VALUES
(
    'Enterprise Solutions',
    5000,
    18, 85, 70, 90
),
(
    'Small Business',
    8000,
    25, 65, 90, 75
),
(
    'Public Sector',
    3000,
    12, 78, 60, 88
);

-- ============================================================================
-- 19. PORTER'S FIVE FORCES SAMPLE
-- ============================================================================

INSERT INTO market_force_assessments (
    market_name,
    supplier_power,
    buyer_power,
    competitive_rivalry,
    substitute_threat,
    entrant_threat,
    analyst_notes
)
VALUES (
    'Enterprise Technology',
    3, 4, 5, 3, 2,
    'High rivalry and buyer bargaining power.'
);

-- ============================================================================
-- 20. SWOT SAMPLE DATA
-- ============================================================================

INSERT INTO swot_entries (
    company_id,
    category,
    description,
    impact
)
SELECT
    company_id,
    data.category,
    data.description,
    data.impact
FROM companies c
CROSS JOIN (
    VALUES
    (
        'strength',
        'Strong enterprise product quality',
        5
    ),
    (
        'strength',
        'Established customer relationships',
        4
    ),
    (
        'weakness',
        'Market share below the industry leader',
        4
    ),
    (
        'weakness',
        'Moderate operational efficiency',
        3
    ),
    (
        'opportunity',
        'Enterprise digital transformation demand',
        5
    ),
    (
        'opportunity',
        'Public-sector market expansion',
        4
    ),
    (
        'threat',
        'Aggressive competitor pricing',
        5
    ),
    (
        'threat',
        'Rapid technological change',
        4
    )
) AS data(category, description, impact)
WHERE c.company_name = 'Apex Technologies';

-- ============================================================================
-- 21. COMPETITOR INTELLIGENCE SAMPLE
-- ============================================================================

INSERT INTO competitor_observations (
    competitor_id,
    category,
    description,
    severity,
    source_reference,
    verified
)
SELECT
    company_id,
    'pricing',
    'New enterprise pricing structure announced.',
    4,
    'MARKET-OBS-001',
    TRUE
FROM companies
WHERE company_name = 'Vertex Systems';

INSERT INTO competitor_observations (
    competitor_id,
    category,
    description,
    severity,
    source_reference,
    verified
)
SELECT
    company_id,
    'innovation',
    'Premium product launch detected.',
    5,
    'MARKET-OBS-002',
    FALSE
FROM companies
WHERE company_name = 'Orion Innovations';

-- ============================================================================
-- 22. STRATEGIC DECISION SAMPLE DATA
-- ============================================================================

INSERT INTO strategic_decisions (
    company_id,
    decision,
    title,
    justification,
    investment_amount,
    available_budget,
    regulatory_approved,
    risk_assessment_completed
)
SELECT
    company_id,
    'market_expansion',
    'Enterprise market expansion',
    'Expand enterprise solution distribution.',
    500000,
    750000,
    TRUE,
    TRUE
FROM companies
WHERE company_name = 'Apex Technologies';

INSERT INTO strategic_decisions (
    company_id,
    decision,
    title,
    justification,
    investment_amount,
    available_budget,
    regulatory_approved,
    risk_assessment_completed
)
SELECT
    company_id,
    'market_expansion',
    'Unfunded expansion proposal',
    'Expansion proposal exceeding the available budget.',
    900000,
    500000,
    FALSE,
    FALSE
FROM companies
WHERE company_name = 'Apex Technologies';

-- ============================================================================
-- 23. COMPETITIVE BENCHMARK RETRIEVAL
-- ============================================================================

SELECT
    company_name,
    competitive_score,
    competitive_rank,
    market_share,
    positioning
FROM competitive_benchmark
ORDER BY competitive_rank, company_name;

-- ============================================================================
-- 24. RELATIVE MARKET SHARE
-- ============================================================================

WITH own_company AS (
    SELECT market_share
    FROM companies
    WHERE is_own_company = TRUE
      AND active = TRUE
),
largest_competitor AS (
    SELECT MAX(market_share) AS market_share
    FROM companies
    WHERE is_own_company = FALSE
      AND active = TRUE
)
SELECT
    own_company.market_share AS own_market_share,
    largest_competitor.market_share AS competitor_leader_share,
    ROUND(
        own_company.market_share /
        NULLIF(largest_competitor.market_share, 0),
        3
    ) AS relative_market_share
FROM own_company
CROSS JOIN largest_competitor;

-- ============================================================================
-- 25. MARKET SEGMENT EVALUATION
-- ============================================================================

SELECT
    segment_name,
    estimated_market_size,
    attractiveness_score,
    segment_rank
FROM market_segment_ranking
ORDER BY segment_rank;

-- ============================================================================
-- 26. FIVE FORCES EVALUATION
-- ============================================================================

SELECT
    market_name,
    assessment_date,

    calculate_market_pressure(assessment_id) AS market_pressure,

    CASE
        WHEN calculate_market_pressure(assessment_id) >= 75
            THEN 'high'
        WHEN calculate_market_pressure(assessment_id) >= 40
            THEN 'moderate'
        ELSE 'low'
    END AS pressure_level

FROM market_force_assessments;

-- ============================================================================
-- 27. STRATEGIC GROUP ANALYSIS
-- ============================================================================

SELECT
    positioning,
    company_count,
    average_price_index,
    average_product_quality,
    average_innovation,
    average_market_share
FROM strategic_group_analysis
ORDER BY average_market_share DESC;

-- ============================================================================
-- 28. SWOT REPORTING
-- ============================================================================

SELECT
    category,
    description,
    impact
FROM swot_entries
WHERE company_id = (
    SELECT company_id
    FROM companies
    WHERE is_own_company = TRUE
)
ORDER BY category, impact DESC;

-- ============================================================================
-- 29. HIGH-PRIORITY COMPETITOR THREATS
-- ============================================================================

SELECT
    c.company_name,
    o.category,
    o.description,
    o.severity,
    o.verified,
    o.observed_at
FROM competitor_observations o
JOIN companies c
    ON c.company_id = o.competitor_id
WHERE o.severity >= 4
ORDER BY o.severity DESC, o.observed_at DESC;

-- ============================================================================
-- 30. COMPETITIVE POSITIONING GAP
-- ============================================================================

WITH own_company AS (
    SELECT *
    FROM companies
    WHERE is_own_company = TRUE
),
competitor_averages AS (
    SELECT
        AVG(product_quality) AS avg_quality,
        AVG(innovation_score) AS avg_innovation,
        AVG(customer_satisfaction) AS avg_satisfaction,
        AVG(distribution_strength) AS avg_distribution,
        AVG(brand_strength) AS avg_brand
    FROM companies
    WHERE is_own_company = FALSE
      AND active = TRUE
)
SELECT
    o.company_name,

    ROUND(
        o.product_quality - c.avg_quality,
        2
    ) AS product_quality_gap,

    ROUND(
        o.innovation_score - c.avg_innovation,
        2
    ) AS innovation_gap,

    ROUND(
        o.customer_satisfaction - c.avg_satisfaction,
        2
    ) AS satisfaction_gap,

    ROUND(
        o.distribution_strength - c.avg_distribution,
        2
    ) AS distribution_gap,

    ROUND(
        o.brand_strength - c.avg_brand,
        2
    ) AS brand_gap

FROM own_company o
CROSS JOIN competitor_averages c;

-- ============================================================================
-- 31. STRATEGIC DECISION PROCESSING
-- ============================================================================

-- The procedure locks the selected decision row and updates its status.
-- Both decisions are processed independently within one transaction.

DO $$
DECLARE
    first_decision BIGINT;
    second_decision BIGINT;
    pressure NUMERIC;
BEGIN
    SELECT calculate_market_pressure(assessment_id)
    INTO pressure
    FROM market_force_assessments
    WHERE market_name = 'Enterprise Technology';

    SELECT decision_id
    INTO first_decision
    FROM strategic_decisions
    WHERE title = 'Enterprise market expansion';

    SELECT decision_id
    INTO second_decision
    FROM strategic_decisions
    WHERE title = 'Unfunded expansion proposal';

    CALL evaluate_strategic_decision(
        first_decision,
        pressure
    );

    CALL evaluate_strategic_decision(
        second_decision,
        pressure
    );
END;
$$;

-- ============================================================================
-- 32. DECISION ELIGIBILITY REPORT
-- ============================================================================

SELECT
    decision_id,
    title,
    decision,
    investment_amount,
    available_budget,
    status,
    evaluation_reason,
    evaluated_at
FROM strategic_decisions
ORDER BY decision_id;

-- ============================================================================
-- 33. DECISION AUDIT REPORT
-- ============================================================================

SELECT
    audit_id,
    decision_id,
    previous_status,
    new_status,
    reason,
    changed_at
FROM decision_audit
ORDER BY changed_at;

-- ============================================================================
-- 34. STRATEGIC PERFORMANCE AGGREGATION
-- ============================================================================

SELECT
    positioning,
    COUNT(*) AS company_count,
    ROUND(AVG(market_share), 2) AS average_market_share,
    ROUND(AVG(product_quality), 2) AS average_quality,
    ROUND(AVG(innovation_score), 2) AS average_innovation,
    ROUND(AVG(customer_satisfaction), 2) AS average_satisfaction
FROM companies
WHERE active = TRUE
GROUP BY positioning
ORDER BY average_market_share DESC;

-- ============================================================================
-- 35. STRATEGIC RECOMMENDATION INPUTS
-- ============================================================================

WITH own AS (
    SELECT *
    FROM companies
    WHERE is_own_company = TRUE
),
competitor_leader AS (
    SELECT *
    FROM companies
    WHERE is_own_company = FALSE
      AND active = TRUE
    ORDER BY market_share DESC
    LIMIT 1
),
best_segment AS (
    SELECT *
    FROM market_segment_ranking
    ORDER BY attractiveness_score DESC
    LIMIT 1
)
SELECT
    own.company_name,
    own.market_share,
    competitor_leader.company_name AS leading_competitor,
    competitor_leader.market_share AS leader_market_share,

    ROUND(
        own.market_share /
        NULLIF(competitor_leader.market_share, 0),
        3
    ) AS relative_market_share,

    best_segment.segment_name AS priority_segment,
    best_segment.attractiveness_score AS segment_attractiveness

FROM own
CROSS JOIN competitor_leader
CROSS JOIN best_segment;

COMMIT;

/*
===============================================================================
OPERATIONAL NOTES

1. Market share represents a percentage and is not interchangeable with
   competitive capability scores.

2. Price index uses a reference value of 100. Lower values indicate a lower
   price relative to the reference market.

3. Competitive scores use fixed weighted metrics. The weights must be reviewed
   before applying the model to a different industry.

4. Market-force assessments use a five-point scale.

5. Strategic decisions are evaluated under a transaction and protected by
   row-level locking.

6. Finalized decisions cannot be reopened through ordinary updates.

7. Audit records preserve status transitions, not every possible field change.

8. Database constraints validate individual records. Cross-record business
   rules are evaluated through procedures and transactions.

9. Production access should use restricted database roles, parameterized
   statements, encrypted connections, backups, and controlled schema changes.

10. Market observations should include verifiable sources and observation
    dates. Unverified information should not be treated as established fact.
===============================================================================
*/
