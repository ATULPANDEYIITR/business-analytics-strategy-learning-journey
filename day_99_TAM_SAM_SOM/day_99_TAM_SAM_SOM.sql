-- ============================================================
-- TAM, SAM & SOM
-- Market Sizing and Opportunity Estimation System
--
-- PostgreSQL 14+
--
-- Database capabilities:
-- 1. Market and market-version management
-- 2. Geographic market definition
-- 3. Customer segmentation
-- 4. Customer and revenue assumptions
-- 5. Top-down market estimation
-- 6. Bottom-up market estimation
-- 7. Hybrid market estimation
-- 8. Scenario analysis
-- 9. Sensitivity analysis
-- 10. Growth forecasting
-- 11. Market eligibility validation
-- 12. Audit history
-- 13. Market reporting
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS market_intelligence;

SET search_path TO market_intelligence, public;

-- ============================================================
-- ENUMERATIONS
-- ============================================================

CREATE TYPE customer_segment_type AS ENUM (
    'ENTERPRISE',
    'MID_MARKET',
    'SMALL_BUSINESS',
    'CONSUMER'
);

CREATE TYPE estimation_method AS ENUM (
    'TOP_DOWN',
    'BOTTOM_UP',
    'HYBRID'
);

CREATE TYPE market_scenario AS ENUM (
    'CONSERVATIVE',
    'BASE',
    'OPTIMISTIC'
);

CREATE TYPE market_record_status AS ENUM (
    'DRAFT',
    'VALIDATED',
    'APPROVED',
    'ARCHIVED'
);

-- ============================================================
-- MARKET MASTER
-- ============================================================

CREATE TABLE markets (
    market_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_code VARCHAR(40) NOT NULL UNIQUE,

    market_name VARCHAR(200) NOT NULL,

    industry VARCHAR(150) NOT NULL,

    description TEXT,

    currency CHAR(3) NOT NULL DEFAULT 'USD',

    measurement_period DATE NOT NULL,

    status market_record_status NOT NULL DEFAULT 'DRAFT',

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT market_code_nonempty
        CHECK (length(trim(market_code)) > 0),

    CONSTRAINT market_name_nonempty
        CHECK (length(trim(market_name)) > 0),

    CONSTRAINT valid_currency
        CHECK (currency ~ '^[A-Z]{3}$')
);

-- ============================================================
-- MARKET GEOGRAPHIES
-- ============================================================

CREATE TABLE market_geographies (
    geography_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_id BIGINT NOT NULL
        REFERENCES markets(market_id)
        ON DELETE CASCADE,

    geography_code VARCHAR(20) NOT NULL,

    geography_name VARCHAR(150) NOT NULL,

    country_code CHAR(2) NOT NULL,

    geographic_share NUMERIC(8,6) NOT NULL DEFAULT 1,

    is_serviceable BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT unique_market_geography
        UNIQUE (market_id, geography_code),

    CONSTRAINT geographic_share_valid
        CHECK (geographic_share BETWEEN 0 AND 1)
);

CREATE INDEX idx_geography_market
    ON market_geographies(market_id);

-- ============================================================
-- CUSTOMER SEGMENTS
-- ============================================================

CREATE TABLE customer_segments (
    segment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_id BIGINT NOT NULL
        REFERENCES markets(market_id)
        ON DELETE CASCADE,

    segment_code VARCHAR(40) NOT NULL,

    segment_name VARCHAR(150) NOT NULL,

    segment_type customer_segment_type NOT NULL,

    geography_id BIGINT NOT NULL
        REFERENCES market_geographies(geography_id),

    customer_count BIGINT NOT NULL,

    annual_revenue_per_customer NUMERIC(18,2) NOT NULL,

    product_eligible BOOLEAN NOT NULL DEFAULT TRUE,

    adoption_rate NUMERIC(8,6) NOT NULL DEFAULT 1,

    competitive_capture NUMERIC(8,6) NOT NULL DEFAULT 1,

    source_reference TEXT,

    data_confidence NUMERIC(5,4) NOT NULL DEFAULT 0.80,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_market_segment
        UNIQUE (market_id, segment_code),

    CONSTRAINT valid_customer_count
        CHECK (customer_count >= 0),

    CONSTRAINT valid_segment_revenue
        CHECK (annual_revenue_per_customer >= 0),

    CONSTRAINT valid_adoption
        CHECK (adoption_rate BETWEEN 0 AND 1),

    CONSTRAINT valid_segment_capture
        CHECK (competitive_capture BETWEEN 0 AND 1),

    CONSTRAINT valid_confidence
        CHECK (data_confidence BETWEEN 0 AND 1)
);

CREATE INDEX idx_segments_market
    ON customer_segments(market_id);

CREATE INDEX idx_segments_type
    ON customer_segments(market_id, segment_type);

CREATE INDEX idx_segments_eligible
    ON customer_segments(market_id, product_eligible);

CREATE INDEX idx_segments_geography
    ON customer_segments(geography_id);

-- ============================================================
-- MARKET ASSUMPTIONS
-- Each version preserves a separate estimation baseline.
-- ============================================================

CREATE TABLE market_assumptions (
    assumption_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_id BIGINT NOT NULL
        REFERENCES markets(market_id)
        ON DELETE CASCADE,

    version_number INTEGER NOT NULL,

    geographic_share NUMERIC(8,6) NOT NULL,

    product_eligibility_share NUMERIC(8,6) NOT NULL,

    annual_penetration_rate NUMERIC(8,6) NOT NULL,

    competitive_capture_share NUMERIC(8,6) NOT NULL,

    annual_growth_rate NUMERIC(8,6) NOT NULL,

    confidence_score NUMERIC(5,4) NOT NULL,

    effective_from DATE NOT NULL,

    effective_until DATE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_assumption_version
        UNIQUE (market_id, version_number),

    CONSTRAINT valid_geographic_share
        CHECK (geographic_share BETWEEN 0 AND 1),

    CONSTRAINT valid_product_eligibility
        CHECK (product_eligibility_share BETWEEN 0 AND 1),

    CONSTRAINT valid_penetration
        CHECK (annual_penetration_rate BETWEEN 0 AND 1),

    CONSTRAINT valid_competitive_capture
        CHECK (competitive_capture_share BETWEEN 0 AND 1),

    CONSTRAINT valid_growth_rate
        CHECK (annual_growth_rate BETWEEN -1 AND 10),

    CONSTRAINT valid_assumption_confidence
        CHECK (confidence_score BETWEEN 0 AND 1),

    CONSTRAINT valid_effective_period
        CHECK (
            effective_until IS NULL
            OR effective_until >= effective_from
        )
);

CREATE INDEX idx_assumptions_market_version
    ON market_assumptions(market_id, version_number DESC);

-- ============================================================
-- ESTIMATION RESULTS
-- ============================================================

CREATE TABLE market_estimates (
    estimate_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_id BIGINT NOT NULL
        REFERENCES markets(market_id),

    assumption_id BIGINT NOT NULL
        REFERENCES market_assumptions(assumption_id),

    method estimation_method NOT NULL,

    tam NUMERIC(22,2) NOT NULL,

    sam NUMERIC(22,2) NOT NULL,

    som NUMERIC(22,2) NOT NULL,

    eligible_customers BIGINT NOT NULL,

    obtainable_customers NUMERIC(20,2) NOT NULL,

    external_tam NUMERIC(22,2),

    top_down_weight NUMERIC(8,6),

    calculated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_estimate_values
        CHECK (
            tam >= 0
            AND sam >= 0
            AND som >= 0
            AND sam <= tam
            AND som <= sam
        ),

    CONSTRAINT valid_estimate_customers
        CHECK (
            eligible_customers >= 0
            AND obtainable_customers >= 0
        ),

    CONSTRAINT valid_hybrid_weight
        CHECK (
            top_down_weight IS NULL
            OR top_down_weight BETWEEN 0 AND 1
        )
);

CREATE INDEX idx_estimates_market_date
    ON market_estimates(market_id, calculated_at DESC);

CREATE INDEX idx_estimates_method
    ON market_estimates(method);

-- ============================================================
-- SEGMENT-LEVEL ESTIMATION RESULTS
-- ============================================================

CREATE TABLE segment_estimates (
    segment_estimate_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    estimate_id BIGINT NOT NULL
        REFERENCES market_estimates(estimate_id)
        ON DELETE CASCADE,

    segment_id BIGINT NOT NULL
        REFERENCES customer_segments(segment_id),

    tam NUMERIC(22,2) NOT NULL,

    sam NUMERIC(22,2) NOT NULL,

    som NUMERIC(22,2) NOT NULL,

    eligible_customers BIGINT NOT NULL,

    CONSTRAINT unique_estimate_segment
        UNIQUE (estimate_id, segment_id),

    CONSTRAINT valid_segment_estimate
        CHECK (
            tam >= 0
            AND sam >= 0
            AND som >= 0
            AND sam <= tam
            AND som <= sam
            AND eligible_customers >= 0
        )
);

CREATE INDEX idx_segment_estimates_parent
    ON segment_estimates(estimate_id);

-- ============================================================
-- SCENARIO RESULTS
-- ============================================================

CREATE TABLE scenario_estimates (
    scenario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    estimate_id BIGINT NOT NULL
        REFERENCES market_estimates(estimate_id)
        ON DELETE CASCADE,

    scenario market_scenario NOT NULL,

    tam_multiplier NUMERIC(8,6) NOT NULL,

    sam_multiplier NUMERIC(8,6) NOT NULL,

    som_multiplier NUMERIC(8,6) NOT NULL,

    projected_tam NUMERIC(22,2) NOT NULL,

    projected_sam NUMERIC(22,2) NOT NULL,

    projected_som NUMERIC(22,2) NOT NULL,

    CONSTRAINT unique_estimate_scenario
        UNIQUE (estimate_id, scenario),

    CONSTRAINT valid_scenario_multipliers
        CHECK (
            tam_multiplier >= 0
            AND sam_multiplier >= 0
            AND som_multiplier >= 0
        ),

    CONSTRAINT valid_scenario_values
        CHECK (
            projected_tam >= 0
            AND projected_sam >= 0
            AND projected_som >= 0
            AND projected_sam <= projected_tam
            AND projected_som <= projected_sam
        )
);

-- ============================================================
-- GROWTH FORECASTS
-- ============================================================

CREATE TABLE market_forecasts (
    forecast_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    estimate_id BIGINT NOT NULL
        REFERENCES market_estimates(estimate_id)
        ON DELETE CASCADE,

    forecast_year INTEGER NOT NULL,

    projected_tam NUMERIC(22,2) NOT NULL,

    projected_sam NUMERIC(22,2) NOT NULL,

    projected_som NUMERIC(22,2) NOT NULL,

    CONSTRAINT unique_estimate_year
        UNIQUE (estimate_id, forecast_year),

    CONSTRAINT valid_forecast
        CHECK (
            forecast_year BETWEEN 2000 AND 2200
            AND projected_tam >= 0
            AND projected_sam >= 0
            AND projected_som >= 0
            AND projected_sam <= projected_tam
            AND projected_som <= projected_sam
        )
);

-- ============================================================
-- AUDIT EVENTS
-- ============================================================

CREATE TABLE market_audit_log (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    market_id BIGINT NOT NULL
        REFERENCES markets(market_id),

    event_type VARCHAR(80) NOT NULL,

    event_details JSONB NOT NULL DEFAULT '{}'::JSONB,

    occurred_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    database_user TEXT NOT NULL DEFAULT CURRENT_USER
);

CREATE INDEX idx_audit_market_time
    ON market_audit_log(market_id, occurred_at DESC);

-- ============================================================
-- UPDATED TIMESTAMP TRIGGER
-- ============================================================

CREATE FUNCTION update_modified_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_market_updated
BEFORE UPDATE ON markets
FOR EACH ROW
EXECUTE FUNCTION update_modified_timestamp();

-- ============================================================
-- MARKET AUDIT TRIGGER
-- ============================================================

CREATE FUNCTION audit_market_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO market_audit_log (
        market_id,
        event_type,
        event_details
    )
    VALUES (
        NEW.market_id,
        TG_OP,
        jsonb_build_object(
            'market_code', NEW.market_code,
            'market_name', NEW.market_name,
            'status', NEW.status
        )
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_market_audit
AFTER INSERT OR UPDATE ON markets
FOR EACH ROW
EXECUTE FUNCTION audit_market_change();

-- ============================================================
-- REUSABLE MARKET ESTIMATION FUNCTION
-- ============================================================

CREATE FUNCTION calculate_market_estimate(
    p_market_id BIGINT,
    p_assumption_id BIGINT,
    p_method estimation_method,
    p_external_tam NUMERIC DEFAULT NULL,
    p_top_down_weight NUMERIC DEFAULT 0.5
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_assumptions market_assumptions%ROWTYPE;

    v_tam NUMERIC(22,2);
    v_sam NUMERIC(22,2);
    v_som NUMERIC(22,2);

    v_eligible_customers BIGINT;
    v_obtainable_customers NUMERIC(20,2);

    v_top_tam NUMERIC(22,2);
    v_top_sam NUMERIC(22,2);
    v_top_som NUMERIC(22,2);

    v_bottom_tam NUMERIC(22,2);
    v_bottom_sam NUMERIC(22,2);
    v_bottom_som NUMERIC(22,2);

    v_estimate_id BIGINT;
BEGIN
    SELECT *
    INTO v_assumptions
    FROM market_assumptions
    WHERE assumption_id = p_assumption_id
      AND market_id = p_market_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Assumptions do not belong to market %',
            p_market_id;
    END IF;

    IF p_method IN ('TOP_DOWN', 'HYBRID')
       AND (
           p_external_tam IS NULL
           OR p_external_tam < 0
       ) THEN
        RAISE EXCEPTION
            'Valid external TAM is required for %',
            p_method;
    END IF;

    IF p_method = 'HYBRID'
       AND (
           p_top_down_weight IS NULL
           OR p_top_down_weight NOT BETWEEN 0 AND 1
       ) THEN
        RAISE EXCEPTION
            'Hybrid weight must be between 0 and 1';
    END IF;

    -- Bottom-up TAM and SAM.
    SELECT
        COALESCE(SUM(
            customer_count * annual_revenue_per_customer
        ), 0),

        COALESCE(SUM(
            CASE
                WHEN product_eligible AND g.is_serviceable
                THEN
                    customer_count
                    * annual_revenue_per_customer
                    * g.geographic_share
                    * v_assumptions.product_eligibility_share
                ELSE 0
            END
        ), 0),

        COALESCE(SUM(
            CASE
                WHEN product_eligible AND g.is_serviceable
                THEN customer_count
                ELSE 0
            END
        ), 0)

    INTO
        v_bottom_tam,
        v_bottom_sam,
        v_eligible_customers

    FROM customer_segments s

    JOIN market_geographies g
        ON g.geography_id = s.geography_id

    WHERE s.market_id = p_market_id
      AND g.market_id = p_market_id;

    -- Bottom-up SOM uses segment-level adoption and capture.
    SELECT
        COALESCE(SUM(
            customer_count
            * annual_revenue_per_customer
            * g.geographic_share
            * v_assumptions.product_eligibility_share
            * adoption_rate
            * competitive_capture
            * v_assumptions.annual_penetration_rate
            * v_assumptions.competitive_capture_share
        ), 0),

        COALESCE(SUM(
            customer_count
            * adoption_rate
            * competitive_capture
            * v_assumptions.annual_penetration_rate
            * v_assumptions.competitive_capture_share
        ), 0)

    INTO
        v_bottom_som,
        v_obtainable_customers

    FROM customer_segments s

    JOIN market_geographies g
        ON g.geography_id = s.geography_id

    WHERE s.market_id = p_market_id
      AND s.product_eligible
      AND g.is_serviceable
      AND g.market_id = p_market_id;

    -- Top-down estimates.
    v_top_tam := p_external_tam;

    v_top_sam :=
        v_top_tam
        * v_assumptions.geographic_share
        * v_assumptions.product_eligibility_share;

    v_top_som :=
        v_top_sam
        * v_assumptions.annual_penetration_rate
        * v_assumptions.competitive_capture_share;

    -- Select the calculation method.
    IF p_method = 'TOP_DOWN' THEN
        v_tam := v_top_tam;
        v_sam := v_top_sam;
        v_som := v_top_som;

        v_obtainable_customers :=
            v_eligible_customers
            * v_assumptions.annual_penetration_rate
            * v_assumptions.competitive_capture_share;

    ELSIF p_method = 'BOTTOM_UP' THEN
        v_tam := v_bottom_tam;
        v_sam := v_bottom_sam;
        v_som := v_bottom_som;

    ELSE
        v_tam :=
            v_top_tam * p_top_down_weight
            + v_bottom_tam * (1 - p_top_down_weight);

        v_sam :=
            v_top_sam * p_top_down_weight
            + v_bottom_sam * (1 - p_top_down_weight);

        v_som :=
            v_top_som * p_top_down_weight
            + v_bottom_som * (1 - p_top_down_weight);
    END IF;

    IF v_sam > v_tam OR v_som > v_sam THEN
        RAISE EXCEPTION 'Market hierarchy validation failed';
    END IF;

    INSERT INTO market_estimates (
        market_id,
        assumption_id,
        method,
        tam,
        sam,
        som,
        eligible_customers,
        obtainable_customers,
        external_tam,
        top_down_weight
    )
    VALUES (
        p_market_id,
        p_assumption_id,
        p_method,
        v_tam,
        v_sam,
        v_som,
        v_eligible_customers,
        v_obtainable_customers,
        p_external_tam,
        CASE
            WHEN p_method = 'HYBRID'
            THEN p_top_down_weight
            ELSE NULL
        END
    )
    RETURNING estimate_id INTO v_estimate_id;

    -- Preserve segment-level calculation results.
    INSERT INTO segment_estimates (
        estimate_id,
        segment_id,
        tam,
        sam,
        som,
        eligible_customers
    )
    SELECT
        v_estimate_id,
        s.segment_id,

        s.customer_count
        * s.annual_revenue_per_customer,

        CASE
            WHEN s.product_eligible AND g.is_serviceable
            THEN
                s.customer_count
                * s.annual_revenue_per_customer
                * g.geographic_share
                * v_assumptions.product_eligibility_share
            ELSE 0
        END,

        CASE
            WHEN s.product_eligible AND g.is_serviceable
            THEN
                s.customer_count
                * s.annual_revenue_per_customer
                * g.geographic_share
                * v_assumptions.product_eligibility_share
                * s.adoption_rate
                * s.competitive_capture
                * v_assumptions.annual_penetration_rate
                * v_assumptions.competitive_capture_share
            ELSE 0
        END,

        CASE
            WHEN s.product_eligible AND g.is_serviceable
            THEN s.customer_count
            ELSE 0
        END

    FROM customer_segments s

    JOIN market_geographies g
        ON g.geography_id = s.geography_id

    WHERE s.market_id = p_market_id;

    RETURN v_estimate_id;
END;
$$;

-- ============================================================
-- SCENARIO EVALUATION PROCEDURE
-- ============================================================

CREATE PROCEDURE generate_market_scenarios(
    p_estimate_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estimate market_estimates%ROWTYPE;
    v_factor RECORD;
BEGIN
    SELECT *
    INTO v_estimate
    FROM market_estimates
    WHERE estimate_id = p_estimate_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Estimate % does not exist', p_estimate_id;
    END IF;

    FOR v_factor IN
        SELECT *
        FROM (
            VALUES
                ('CONSERVATIVE'::market_scenario, 0.70::NUMERIC),
                ('BASE'::market_scenario, 1.00::NUMERIC),
                ('OPTIMISTIC'::market_scenario, 1.15::NUMERIC)
        ) AS scenarios(scenario, multiplier)
    LOOP
        INSERT INTO scenario_estimates (
            estimate_id,
            scenario,
            tam_multiplier,
            sam_multiplier,
            som_multiplier,
            projected_tam,
            projected_sam,
            projected_som
        )
        VALUES (
            p_estimate_id,
            v_factor.scenario,
            v_factor.multiplier,
            v_factor.multiplier,
            v_factor.multiplier,
            v_estimate.tam * v_factor.multiplier,
            v_estimate.sam * v_factor.multiplier,
            v_estimate.som * v_factor.multiplier
        )
        ON CONFLICT (estimate_id, scenario)
        DO UPDATE SET
            tam_multiplier = EXCLUDED.tam_multiplier,
            sam_multiplier = EXCLUDED.sam_multiplier,
            som_multiplier = EXCLUDED.som_multiplier,
            projected_tam = EXCLUDED.projected_tam,
            projected_sam = EXCLUDED.projected_sam,
            projected_som = EXCLUDED.projected_som;
    END LOOP;
END;
$$;

-- ============================================================
-- FORECAST GENERATION PROCEDURE
-- ============================================================

CREATE PROCEDURE generate_market_forecast(
    p_estimate_id BIGINT,
    p_years INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_estimate market_estimates%ROWTYPE;
    v_growth NUMERIC;
    v_year INTEGER;
    v_market_tam NUMERIC;
    v_market_sam NUMERIC;
    v_market_som NUMERIC;
    v_base_year INTEGER;
BEGIN
    IF p_years < 0 OR p_years > 50 THEN
        RAISE EXCEPTION
            'Forecast horizon must be between 0 and 50';
    END IF;

    SELECT
        e.*,
        a.annual_growth_rate
    INTO
        v_estimate,
        v_growth
    FROM market_estimates e

    JOIN market_assumptions a
        ON a.assumption_id = e.assumption_id

    WHERE e.estimate_id = p_estimate_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Estimate not found';
    END IF;

    v_base_year := EXTRACT(YEAR FROM CURRENT_DATE)::INTEGER;

    FOR v_year IN 0..p_years LOOP
        v_market_tam :=
            v_estimate.tam * POWER(1 + v_growth, v_year);

        v_market_sam :=
            v_estimate.sam * POWER(1 + v_growth, v_year);

        v_market_som :=
            v_estimate.som * POWER(1 + v_growth, v_year);

        INSERT INTO market_forecasts (
            estimate_id,
            forecast_year,
            projected_tam,
            projected_sam,
            projected_som
        )
        VALUES (
            p_estimate_id,
            v_base_year + v_year,
            v_market_tam,
            v_market_sam,
            v_market_som
        )
        ON CONFLICT (estimate_id, forecast_year)
        DO UPDATE SET
            projected_tam = EXCLUDED.projected_tam,
            projected_sam = EXCLUDED.projected_sam,
            projected_som = EXCLUDED.projected_som;
    END LOOP;
END;
$$;

-- ============================================================
-- REPORTING VIEW
-- ============================================================

CREATE VIEW market_opportunity_report AS
SELECT
    m.market_code,
    m.market_name,
    m.industry,
    m.currency,
    e.estimate_id,
    e.method,
    e.tam,
    e.sam,
    e.som,
    e.eligible_customers,
    e.obtainable_customers,
    a.version_number,
    a.confidence_score,
    e.calculated_at

FROM markets m

JOIN market_estimates e
    ON e.market_id = m.market_id

JOIN market_assumptions a
    ON a.assumption_id = e.assumption_id;

-- ============================================================
-- SEGMENT REPORTING VIEW
-- ============================================================

CREATE VIEW segment_opportunity_report AS
SELECT
    m.market_name,
    s.segment_code,
    s.segment_name,
    s.segment_type,
    g.geography_name,
    s.customer_count,
    s.annual_revenue_per_customer,
    se.tam,
    se.sam,
    se.som,
    se.eligible_customers

FROM segment_estimates se

JOIN market_estimates e
    ON e.estimate_id = se.estimate_id

JOIN markets m
    ON m.market_id = e.market_id

JOIN customer_segments s
    ON s.segment_id = se.segment_id

JOIN market_geographies g
    ON g.geography_id = s.geography_id;

-- ============================================================
-- SAMPLE MARKET
-- ============================================================

INSERT INTO markets (
    market_code,
    market_name,
    industry,
    description,
    currency,
    measurement_period,
    status
)
VALUES (
    'CYBER-IN-2026',
    'Enterprise Cybersecurity Software',
    'Cybersecurity',
    'Illustrative Indian enterprise cybersecurity software market',
    'USD',
    DATE '2026-01-01',
    'DRAFT'
);

INSERT INTO market_geographies (
    market_id,
    geography_code,
    geography_name,
    country_code,
    geographic_share,
    is_serviceable
)
SELECT
    market_id,
    'IN',
    'India',
    'IN',
    0.60,
    TRUE
FROM markets
WHERE market_code = 'CYBER-IN-2026';

INSERT INTO market_geographies (
    market_id,
    geography_code,
    geography_name,
    country_code,
    geographic_share,
    is_serviceable
)
SELECT
    market_id,
    'US',
    'United States',
    'US',
    0.20,
    FALSE
FROM markets
WHERE market_code = 'CYBER-IN-2026';

INSERT INTO customer_segments (
    market_id,
    segment_code,
    segment_name,
    segment_type,
    geography_id,
    customer_count,
    annual_revenue_per_customer,
    product_eligible,
    adoption_rate,
    competitive_capture,
    source_reference,
    data_confidence
)
SELECT
    m.market_id,
    v.segment_code,
    v.segment_name,
    v.segment_type::customer_segment_type,
    g.geography_id,
    v.customer_count,
    v.annual_revenue,
    v.product_eligible,
    v.adoption_rate,
    v.competitive_capture,
    v.source_reference,
    v.confidence

FROM markets m

JOIN market_geographies g
    ON g.market_id = m.market_id
   AND g.geography_code = 'IN'

CROSS JOIN (
    VALUES
    (
        'ENT-001',
        'Large Enterprises',
        'ENTERPRISE',
        5000::BIGINT,
        24000::NUMERIC,
        TRUE,
        0.75::NUMERIC,
        0.30::NUMERIC,
        'Illustrative enterprise customer dataset',
        0.90::NUMERIC
    ),
    (
        'MID-001',
        'Mid-Market Organizations',
        'MID_MARKET',
        25000::BIGINT,
        6000::NUMERIC,
        TRUE,
        0.55::NUMERIC,
        0.25::NUMERIC,
        'Illustrative mid-market dataset',
        0.85::NUMERIC
    ),
    (
        'SMB-001',
        'Small Businesses',
        'SMALL_BUSINESS',
        80000::BIGINT,
        1200::NUMERIC,
        TRUE,
        0.35::NUMERIC,
        0.20::NUMERIC,
        'Illustrative small business dataset',
        0.80::NUMERIC
    ),
    (
        'CON-001',
        'Individual Consumers',
        'CONSUMER',
        500000::BIGINT,
        60::NUMERIC,
        FALSE,
        0.10::NUMERIC,
        0.10::NUMERIC,
        'Excluded consumer segment',
        0.60::NUMERIC
    )
) AS v(
    segment_code,
    segment_name,
    segment_type,
    customer_count,
    annual_revenue,
    product_eligible,
    adoption_rate,
    competitive_capture,
    source_reference,
    confidence
)

WHERE m.market_code = 'CYBER-IN-2026';

-- ============================================================
-- SAMPLE ASSUMPTION VERSION
-- ============================================================

INSERT INTO market_assumptions (
    market_id,
    version_number,
    geographic_share,
    product_eligibility_share,
    annual_penetration_rate,
    competitive_capture_share,
    annual_growth_rate,
    confidence_score,
    effective_from
)
SELECT
    market_id,
    1,
    0.60,
    0.75,
    0.08,
    0.25,
    0.12,
    0.85,
    DATE '2026-01-01'
FROM markets
WHERE market_code = 'CYBER-IN-2026';

-- ============================================================
-- EXECUTE BOTTOM-UP ESTIMATION
-- ============================================================

SELECT calculate_market_estimate(
    m.market_id,
    a.assumption_id,
    'BOTTOM_UP',
    NULL,
    0.5
) AS bottom_up_estimate_id

FROM markets m

JOIN market_assumptions a
    ON a.market_id = m.market_id
   AND a.version_number = 1

WHERE m.market_code = 'CYBER-IN-2026';

-- ============================================================
-- EXECUTE TOP-DOWN ESTIMATION
-- ============================================================

SELECT calculate_market_estimate(
    m.market_id,
    a.assumption_id,
    'TOP_DOWN',
    2000000000,
    0.5
) AS top_down_estimate_id

FROM markets m

JOIN market_assumptions a
    ON a.market_id = m.market_id
   AND a.version_number = 1

WHERE m.market_code = 'CYBER-IN-2026';

-- ============================================================
-- EXECUTE HYBRID ESTIMATION
-- ============================================================

SELECT calculate_market_estimate(
    m.market_id,
    a.assumption_id,
    'HYBRID',
    2000000000,
    0.5
) AS hybrid_estimate_id

FROM markets m

JOIN market_assumptions a
    ON a.market_id = m.market_id
   AND a.version_number = 1

WHERE m.market_code = 'CYBER-IN-2026';

-- ============================================================
-- GENERATE SCENARIOS AND FORECASTS
-- ============================================================

CALL generate_market_scenarios(
    (
        SELECT MAX(estimate_id)
        FROM market_estimates
        WHERE method = 'HYBRID'
    )
);

CALL generate_market_forecast(
    (
        SELECT MAX(estimate_id)
        FROM market_estimates
        WHERE method = 'HYBRID'
    ),
    5
);

-- ============================================================
-- QUERY 1: MARKET ESTIMATES
-- ============================================================

SELECT
    market_name,
    method,
    currency,
    ROUND(tam, 2) AS tam,
    ROUND(sam, 2) AS sam,
    ROUND(som, 2) AS som,
    eligible_customers,
    ROUND(obtainable_customers, 2) AS obtainable_customers

FROM market_opportunity_report

ORDER BY calculated_at DESC;

-- ============================================================
-- QUERY 2: SEGMENT CONTRIBUTION
-- ============================================================

SELECT
    segment_name,
    segment_type,
    geography_name,
    customer_count,
    tam,
    sam,
    som,

    ROUND(
        100.0 * som / NULLIF(
            SUM(som) OVER (),
            0
        ),
        2
    ) AS som_contribution_percentage

FROM segment_opportunity_report

WHERE market_name = 'Enterprise Cybersecurity Software'

ORDER BY som DESC;

-- ============================================================
-- QUERY 3: ESTIMATE VALIDATION
-- ============================================================

SELECT
    estimate_id,
    method,
    tam,
    sam,
    som,

    CASE
        WHEN tam >= sam AND sam >= som
        THEN 'VALID'
        ELSE 'INVALID'
    END AS hierarchy_validation,

    CASE
        WHEN tam = 0 THEN NULL
        ELSE ROUND(100 * sam / tam, 2)
    END AS serviceable_percentage,

    CASE
        WHEN sam = 0 THEN NULL
        ELSE ROUND(100 * som / sam, 2)
    END AS obtainable_percentage

FROM market_estimates

ORDER BY estimate_id;

-- ============================================================
-- QUERY 4: SCENARIO COMPARISON
-- ============================================================

SELECT
    e.estimate_id,
    s.scenario,
    s.projected_tam,
    s.projected_sam,
    s.projected_som

FROM scenario_estimates s

JOIN market_estimates e
    ON e.estimate_id = s.estimate_id

ORDER BY
    e.estimate_id,
    s.scenario;

-- ============================================================
-- QUERY 5: FORECAST
-- ============================================================

SELECT
    estimate_id,
    forecast_year,
    projected_tam,
    projected_sam,
    projected_som

FROM market_forecasts

ORDER BY forecast_year;

-- ============================================================
-- QUERY 6: MARKET CONCENTRATION
-- ============================================================

WITH segment_revenue AS (
    SELECT
        segment_type,
        SUM(tam) AS segment_tam,
        SUM(sam) AS segment_sam,
        SUM(som) AS segment_som

    FROM segment_opportunity_report

    GROUP BY segment_type
)

SELECT
    segment_type,
    segment_tam,
    segment_sam,
    segment_som,

    ROUND(
        100 * segment_tam
        / NULLIF(SUM(segment_tam) OVER (), 0),
        2
    ) AS tam_share_percentage

FROM segment_revenue

ORDER BY segment_tam DESC;

-- ============================================================
-- QUERY 7: MARKET DATA QUALITY
-- ============================================================

SELECT
    s.segment_code,
    s.segment_name,
    s.customer_count,
    s.data_confidence,
    s.product_eligible,
    g.is_serviceable,

    CASE
        WHEN s.customer_count = 0
            THEN 'ZERO_CUSTOMERS'

        WHEN s.annual_revenue_per_customer = 0
            THEN 'ZERO_REVENUE'

        WHEN s.data_confidence < 0.50
            THEN 'LOW_CONFIDENCE'

        WHEN NOT s.product_eligible
            THEN 'PRODUCT_INELIGIBLE'

        WHEN NOT g.is_serviceable
            THEN 'GEOGRAPHY_NOT_SERVICEABLE'

        ELSE 'VALID'
    END AS data_quality_status

FROM customer_segments s

JOIN market_geographies g
    ON g.geography_id = s.geography_id

ORDER BY s.segment_code;

-- ============================================================
-- QUERY 8: LATEST ASSUMPTION VERSION
-- ============================================================

SELECT DISTINCT ON (market_id)
    market_id,
    version_number,
    geographic_share,
    product_eligibility_share,
    annual_penetration_rate,
    competitive_capture_share,
    annual_growth_rate,
    confidence_score

FROM market_assumptions

ORDER BY market_id, version_number DESC;

-- ============================================================
-- QUERY 9: AUDIT HISTORY
-- ============================================================

SELECT
    audit_id,
    event_type,
    event_details,
    database_user,
    occurred_at

FROM market_audit_log

ORDER BY occurred_at DESC;

-- ============================================================
-- QUERY 10: ELIGIBILITY DETERMINATION
-- ============================================================

SELECT
    s.segment_name,
    s.customer_count,
    s.product_eligible,
    g.is_serviceable,

    (
        s.product_eligible
        AND g.is_serviceable
        AND s.customer_count > 0
        AND s.annual_revenue_per_customer > 0
    ) AS eligible_for_sam,

    (
        s.product_eligible
        AND g.is_serviceable
        AND s.customer_count > 0
        AND s.annual_revenue_per_customer > 0
        AND s.adoption_rate > 0
        AND s.competitive_capture > 0
    ) AS eligible_for_som

FROM customer_segments s

JOIN market_geographies g
    ON g.geography_id = s.geography_id;

-- ============================================================
-- QUERY 11: CONFIDENCE-WEIGHTED SEGMENT REVENUE
-- ============================================================

SELECT
    segment_name,
    tam,
    sam,
    som,
    confidence_score,

    ROUND(tam * confidence_score, 2)
        AS confidence_weighted_tam,

    ROUND(sam * confidence_score, 2)
        AS confidence_weighted_sam,

    ROUND(som * confidence_score, 2)
        AS confidence_weighted_som

FROM segment_opportunity_report r

JOIN customer_segments s
    ON s.segment_name = r.segment_name
   AND s.segment_code IS NOT NULL;

-- ============================================================
-- QUERY 12: ESTIMATE METHOD RECONCILIATION
-- ============================================================

SELECT
    method,
    COUNT(*) AS estimate_count,
    AVG(tam) AS average_tam,
    AVG(sam) AS average_sam,
    AVG(som) AS average_som,
    MIN(som) AS minimum_som,
    MAX(som) AS maximum_som

FROM market_estimates

GROUP BY method

ORDER BY method;

-- ============================================================
-- TRANSACTIONAL MARKET STATUS UPDATE
-- ============================================================

SAVEPOINT before_market_validation;

UPDATE markets
SET status = 'VALIDATED'
WHERE market_code = 'CYBER-IN-2026'
  AND EXISTS (
      SELECT 1
      FROM market_estimates e
      WHERE e.market_id = markets.market_id
        AND e.tam >= e.sam
        AND e.sam >= e.som
  );

-- Confirm status and audit event.
SELECT
    market_code,
    status,
    updated_at
FROM markets
WHERE market_code = 'CYBER-IN-2026';

-- All sample data and calculations are committed together.
COMMIT;

-- ============================================================
-- OPERATIONAL NOTES
--
-- 1. Execute this script once in a dedicated database.
-- 2. Illustrative data is not verified industry research.
-- 3. Replace assumptions with sourced, dated market evidence.
-- 4. Version assumptions instead of overwriting historical
--    estimation baselines.
-- 5. Restrict production write permissions using database roles.
-- 6. Apply row-level security when markets are tenant-specific.
-- 7. Use EXPLAIN ANALYZE for larger datasets.
-- 8. Currency conversion must be performed using documented
--    exchange-rate sources and a consistent measurement date.
-- 9. Segment populations must be mutually exclusive when
--    aggregated into a total market.
-- 10. Market confidence is an evidence-quality indicator,
--     not a statistically calibrated probability.
-- ============================================================
