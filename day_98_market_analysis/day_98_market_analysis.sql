/*
 * MARKET ANALYSIS DATABASE
 *
 * PostgreSQL market intelligence and strategic evaluation system.
 *
 * Domain coverage:
 * 1. Market definitions and segmentation
 * 2. TAM, SAM and SOM
 * 3. Historical market observations
 * 4. Market growth and forecasts
 * 5. Competitor intelligence
 * 6. Market trends
 * 7. Market attractiveness policies
 * 8. Weighted strategic evaluation
 * 9. Scenario analysis
 * 10. Audit history and reporting
 *
 * Demonstration figures are synthetic.
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS market_intelligence;

SET search_path TO market_intelligence, public;

-- ============================================================
-- 1. ENUMERATED DOMAIN TYPES
-- ============================================================

CREATE TYPE market_stage AS ENUM (
    'emerging',
    'growing',
    'mature',
    'declining'
);

CREATE TYPE trend_direction AS ENUM (
    'increasing',
    'stable',
    'decreasing',
    'disruptive'
);

CREATE TYPE attractiveness_rating AS ENUM (
    'highly_attractive',
    'attractive',
    'moderate',
    'low'
);

CREATE TYPE scenario_type AS ENUM (
    'pessimistic',
    'base',
    'optimistic'
);

-- ============================================================
-- 2. MARKET MASTER DATA
-- ============================================================

CREATE TABLE markets (
    market_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_code VARCHAR(40) NOT NULL UNIQUE,
    market_name VARCHAR(200) NOT NULL,
    industry VARCHAR(120) NOT NULL,
    geography VARCHAR(120) NOT NULL,
    currency_code CHAR(3) NOT NULL DEFAULT 'USD',
    description TEXT,
    current_stage market_stage NOT NULL DEFAULT 'emerging',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT market_code_nonempty
        CHECK (length(trim(market_code)) > 0),

    CONSTRAINT market_name_nonempty
        CHECK (length(trim(market_name)) > 0),

    CONSTRAINT valid_currency
        CHECK (currency_code ~ '^[A-Z]{3}$')
);

-- ============================================================
-- 3. MARKET SEGMENTS
-- ============================================================

CREATE TABLE market_segments (
    segment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id)
        ON DELETE CASCADE,

    segment_name VARCHAR(150) NOT NULL,
    customer_count BIGINT NOT NULL,
    annual_spend NUMERIC(20, 2) NOT NULL,

    addressable_rate NUMERIC(6, 5) NOT NULL,
    serviceable_rate NUMERIC(6, 5) NOT NULL,
    obtainable_rate NUMERIC(6, 5) NOT NULL,

    annual_growth_rate NUMERIC(9, 6) NOT NULL,
    competition_intensity NUMERIC(6, 5) NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_segment_name
        UNIQUE (market_id, segment_name),

    CONSTRAINT valid_customer_count
        CHECK (customer_count >= 0),

    CONSTRAINT valid_annual_spend
        CHECK (annual_spend >= 0),

    CONSTRAINT valid_addressable_rate
        CHECK (addressable_rate BETWEEN 0 AND 1),

    CONSTRAINT valid_serviceable_rate
        CHECK (serviceable_rate BETWEEN 0 AND 1),

    CONSTRAINT valid_obtainable_rate
        CHECK (obtainable_rate BETWEEN 0 AND 1),

    CONSTRAINT valid_segment_growth
        CHECK (annual_growth_rate > -1),

    CONSTRAINT valid_competition
        CHECK (competition_intensity BETWEEN 0 AND 1)
);

CREATE INDEX idx_segments_market
    ON market_segments(market_id);

CREATE INDEX idx_segments_growth
    ON market_segments(annual_growth_rate DESC);

-- ============================================================
-- 4. HISTORICAL MARKET OBSERVATIONS
-- ============================================================

CREATE TABLE market_observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id)
        ON DELETE CASCADE,

    observation_year INTEGER NOT NULL,
    revenue NUMERIC(20, 2) NOT NULL,
    source_name VARCHAR(200) NOT NULL,
    confidence_score NUMERIC(5, 2) NOT NULL DEFAULT 80,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_market_year
        UNIQUE (market_id, observation_year),

    CONSTRAINT valid_observation_year
        CHECK (observation_year BETWEEN 1900 AND 2200),

    CONSTRAINT valid_revenue
        CHECK (revenue >= 0),

    CONSTRAINT valid_confidence
        CHECK (confidence_score BETWEEN 0 AND 100)
);

CREATE INDEX idx_observations_market_year
    ON market_observations(market_id, observation_year);

-- ============================================================
-- 5. COMPETITOR INTELLIGENCE
-- ============================================================

CREATE TABLE competitors (
    competitor_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id)
        ON DELETE CASCADE,

    competitor_name VARCHAR(180) NOT NULL,
    estimated_market_share NUMERIC(6, 5) NOT NULL,
    pricing_position VARCHAR(50),
    competitive_strength NUMERIC(5, 2) NOT NULL,
    competitive_weakness TEXT,

    CONSTRAINT unique_competitor
        UNIQUE (market_id, competitor_name),

    CONSTRAINT valid_market_share
        CHECK (estimated_market_share BETWEEN 0 AND 1),

    CONSTRAINT valid_competitive_strength
        CHECK (competitive_strength BETWEEN 0 AND 100)
);

CREATE INDEX idx_competitors_market_share
    ON competitors(market_id, estimated_market_share DESC);

-- ============================================================
-- 6. MARKET TRENDS
-- ============================================================

CREATE TABLE market_trends (
    trend_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id)
        ON DELETE CASCADE,

    trend_name VARCHAR(200) NOT NULL,
    category VARCHAR(100) NOT NULL,
    direction trend_direction NOT NULL,
    estimated_impact NUMERIC(5, 2) NOT NULL,
    confidence_score NUMERIC(5, 2) NOT NULL,
    observation_year INTEGER NOT NULL,
    evidence_description TEXT NOT NULL,

    CONSTRAINT valid_trend_impact
        CHECK (estimated_impact BETWEEN -100 AND 100),

    CONSTRAINT valid_trend_confidence
        CHECK (confidence_score BETWEEN 0 AND 100),

    CONSTRAINT valid_trend_year
        CHECK (observation_year BETWEEN 1900 AND 2200)
);

CREATE INDEX idx_trends_market_category
    ON market_trends(market_id, category);

-- ============================================================
-- 7. ATTRACTIVENESS POLICY
-- ============================================================

CREATE TABLE attractiveness_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    policy_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE policy_criteria (
    criterion_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    policy_id BIGINT NOT NULL
        REFERENCES attractiveness_policies(policy_id)
        ON DELETE CASCADE,

    criterion_code VARCHAR(60) NOT NULL,
    criterion_name VARCHAR(120) NOT NULL,
    weight NUMERIC(6, 5) NOT NULL,
    higher_is_better BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT unique_policy_criterion
        UNIQUE (policy_id, criterion_code),

    CONSTRAINT valid_criterion_weight
        CHECK (weight BETWEEN 0 AND 1)
);

-- The total policy weight is validated when an evaluation occurs.
-- This avoids rejecting individual criteria during policy creation.

-- ============================================================
-- 8. MARKET EVALUATIONS
-- ============================================================

CREATE TABLE market_evaluations (
    evaluation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id),
    policy_id BIGINT NOT NULL
        REFERENCES attractiveness_policies(policy_id),

    tam NUMERIC(20, 2) NOT NULL,
    sam NUMERIC(20, 2) NOT NULL,
    som NUMERIC(20, 2) NOT NULL,

    historical_cagr NUMERIC(12, 8),
    forecast_growth NUMERIC(12, 8),

    attractiveness_score NUMERIC(6, 2) NOT NULL,
    rating attractiveness_rating NOT NULL,

    evaluation_date TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_market_hierarchy
        CHECK (tam >= sam AND sam >= som AND som >= 0),

    CONSTRAINT valid_attractiveness_score
        CHECK (attractiveness_score BETWEEN 0 AND 100)
);

CREATE INDEX idx_evaluations_market_date
    ON market_evaluations(market_id, evaluation_date DESC);

-- ============================================================
-- 9. INDIVIDUAL EVALUATION SCORES
-- ============================================================

CREATE TABLE evaluation_scores (
    score_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    evaluation_id BIGINT NOT NULL
        REFERENCES market_evaluations(evaluation_id)
        ON DELETE CASCADE,

    criterion_id BIGINT NOT NULL
        REFERENCES policy_criteria(criterion_id),

    raw_value NUMERIC(20, 6) NOT NULL,
    normalized_score NUMERIC(6, 2) NOT NULL,
    weighted_contribution NUMERIC(8, 4) NOT NULL,

    CONSTRAINT unique_evaluation_criterion
        UNIQUE (evaluation_id, criterion_id),

    CONSTRAINT valid_normalized_score
        CHECK (normalized_score BETWEEN 0 AND 100)
);

-- ============================================================
-- 10. FORECASTS AND SCENARIOS
-- ============================================================

CREATE TABLE market_forecasts (
    forecast_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT NOT NULL REFERENCES markets(market_id),
    evaluation_id BIGINT NOT NULL
        REFERENCES market_evaluations(evaluation_id)
        ON DELETE CASCADE,

    forecast_year INTEGER NOT NULL,
    projected_revenue NUMERIC(20, 2) NOT NULL,
    growth_rate NUMERIC(12, 8) NOT NULL,

    scenario scenario_type NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_market_forecast
        UNIQUE (
            evaluation_id,
            forecast_year,
            scenario
        ),

    CONSTRAINT valid_forecast_year
        CHECK (forecast_year BETWEEN 1900 AND 2200),

    CONSTRAINT valid_projected_revenue
        CHECK (projected_revenue >= 0),

    CONSTRAINT valid_forecast_growth
        CHECK (growth_rate > -1)
);

CREATE INDEX idx_forecasts_market_year
    ON market_forecasts(market_id, forecast_year);

-- ============================================================
-- 11. AUDIT LOG
-- ============================================================

CREATE TABLE market_audit_log (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    market_id BIGINT REFERENCES markets(market_id)
        ON DELETE SET NULL,

    action VARCHAR(80) NOT NULL,
    details JSONB NOT NULL DEFAULT '{}'::JSONB,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_audit_market_date
    ON market_audit_log(market_id, recorded_at DESC);

-- ============================================================
-- 12. AUTOMATIC MARKET MASTER TIMESTAMP
-- ============================================================

CREATE OR REPLACE FUNCTION update_market_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_market_timestamp
BEFORE UPDATE ON markets
FOR EACH ROW
EXECUTE FUNCTION update_market_timestamp();

-- ============================================================
-- 13. AUTOMATIC MARKET AUDIT
-- ============================================================

CREATE OR REPLACE FUNCTION audit_market_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO market_audit_log (
        market_id,
        action,
        details
    )
    VALUES (
        NEW.market_id,
        TG_OP,
        jsonb_build_object(
            'market_code', NEW.market_code,
            'market_name', NEW.market_name,
            'geography', NEW.geography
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
-- 14. MARKET SIZE CALCULATION
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_market_size(
    p_market_id BIGINT
)
RETURNS TABLE (
    total_tam NUMERIC,
    total_sam NUMERIC,
    total_som NUMERIC
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        COALESCE(
            SUM(customer_count * annual_spend),
            0
        ),
        COALESCE(
            SUM(
                customer_count
                * annual_spend
                * addressable_rate
            ),
            0
        ),
        COALESCE(
            SUM(
                customer_count
                * annual_spend
                * addressable_rate
                * serviceable_rate
                * obtainable_rate
            ),
            0
        )
    FROM market_segments
    WHERE market_id = p_market_id;
$$;

-- ============================================================
-- 15. HISTORICAL CAGR
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_historical_cagr(
    p_market_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_first RECORD;
    v_last RECORD;
    v_periods INTEGER;
BEGIN
    SELECT observation_year, revenue
    INTO v_first
    FROM market_observations
    WHERE market_id = p_market_id
    ORDER BY observation_year
    LIMIT 1;

    SELECT observation_year, revenue
    INTO v_last
    FROM market_observations
    WHERE market_id = p_market_id
    ORDER BY observation_year DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No historical observations found for market %',
            p_market_id;
    END IF;

    IF v_first.revenue <= 0 THEN
        RAISE EXCEPTION
            'CAGR requires positive starting revenue';
    END IF;

    v_periods := v_last.observation_year - v_first.observation_year;

    IF v_periods <= 0 THEN
        RAISE EXCEPTION 'Insufficient observation period';
    END IF;

    IF v_last.revenue = 0 THEN
        RETURN -1;
    END IF;

    RETURN power(
        v_last.revenue / v_first.revenue,
        1.0 / v_periods
    ) - 1;
END;
$$;

-- ============================================================
-- 16. WEIGHTED SEGMENT GROWTH
-- ============================================================

CREATE OR REPLACE FUNCTION calculate_forecast_growth(
    p_market_id BIGINT
)
RETURNS NUMERIC
LANGUAGE sql
STABLE
AS $$
    SELECT
        CASE
            WHEN COALESCE(SUM(customer_count * annual_spend), 0) = 0
            THEN 0
            ELSE
                SUM(
                    annual_growth_rate
                    * customer_count
                    * annual_spend
                )
                / SUM(customer_count * annual_spend)
        END
    FROM market_segments
    WHERE market_id = p_market_id;
$$;

-- ============================================================
-- 17. ATTRACTIVENESS EVALUATION PROCEDURE
-- ============================================================

CREATE OR REPLACE PROCEDURE evaluate_market(
    p_market_id BIGINT,
    p_policy_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_size RECORD;
    v_forecast_growth NUMERIC;
    v_historical_cagr NUMERIC;
    v_score NUMERIC := 0;
    v_total_weight NUMERIC;
    v_rating attractiveness_rating;
    v_evaluation_id BIGINT;

    v_growth_score NUMERIC;
    v_size_score NUMERIC;
    v_access_score NUMERIC;
    v_competition_score NUMERIC;
    v_obtainability_score NUMERIC;
BEGIN
    PERFORM 1
    FROM markets
    WHERE market_id = p_market_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Market % does not exist', p_market_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM attractiveness_policies
        WHERE policy_id = p_policy_id
          AND is_active = TRUE
    ) THEN
        RAISE EXCEPTION 'Policy is missing or inactive';
    END IF;

    SELECT SUM(weight)
    INTO v_total_weight
    FROM policy_criteria
    WHERE policy_id = p_policy_id;

    IF v_total_weight IS NULL
       OR ABS(v_total_weight - 1) > 0.00001 THEN
        RAISE EXCEPTION
            'Policy weights must total 1. Actual total: %',
            v_total_weight;
    END IF;

    SELECT * INTO v_size
    FROM calculate_market_size(p_market_id);

    v_forecast_growth :=
        calculate_forecast_growth(p_market_id);

    v_historical_cagr :=
        calculate_historical_cagr(p_market_id);

    SELECT
        LEAST(100, GREATEST(0, v_forecast_growth * 1000)),
        CASE
            WHEN v_size.total_sam > 0
            THEN LEAST(
                100,
                LN(1 + v_size.total_sam) / LN(10) * 10
            )
            ELSE 0
        END,
        COALESCE(AVG(
            addressable_rate * serviceable_rate * 100
        ), 0),
        COALESCE(AVG(
            (1 - competition_intensity) * 100
        ), 0),
        COALESCE(AVG(
            obtainable_rate * 100
        ), 0)
    INTO
        v_growth_score,
        v_size_score,
        v_access_score,
        v_competition_score,
        v_obtainability_score
    FROM market_segments
    WHERE market_id = p_market_id;

    /*
     * Calculate score using explicit criterion mappings.
     * Criteria not recognized by this procedure are rejected.
     */
    IF EXISTS (
        SELECT 1
        FROM policy_criteria
        WHERE policy_id = p_policy_id
          AND criterion_code NOT IN (
              'growth',
              'size',
              'customer_access',
              'competition',
              'obtainability'
          )
    ) THEN
        RAISE EXCEPTION 'Policy contains an unsupported criterion';
    END IF;

    SELECT SUM(
        pc.weight *
        CASE pc.criterion_code
            WHEN 'growth' THEN v_growth_score
            WHEN 'size' THEN v_size_score
            WHEN 'customer_access' THEN v_access_score
            WHEN 'competition' THEN v_competition_score
            WHEN 'obtainability' THEN v_obtainability_score
        END
    )
    INTO v_score
    FROM policy_criteria pc
    WHERE pc.policy_id = p_policy_id;

    v_rating := CASE
        WHEN v_score >= 75 THEN 'highly_attractive'
        WHEN v_score >= 60 THEN 'attractive'
        WHEN v_score >= 40 THEN 'moderate'
        ELSE 'low'
    END;

    INSERT INTO market_evaluations (
        market_id,
        policy_id,
        tam,
        sam,
        som,
        historical_cagr,
        forecast_growth,
        attractiveness_score,
        rating
    )
    VALUES (
        p_market_id,
        p_policy_id,
        v_size.total_tam,
        v_size.total_sam,
        v_size.total_som,
        v_historical_cagr,
        v_forecast_growth,
        v_score,
        v_rating
    )
    RETURNING evaluation_id INTO v_evaluation_id;

    -- Preserve each criterion's normalized result for auditing.
    INSERT INTO evaluation_scores (
        evaluation_id,
        criterion_id,
        raw_value,
        normalized_score,
        weighted_contribution
    )
    SELECT
        v_evaluation_id,
        pc.criterion_id,
        CASE pc.criterion_code
            WHEN 'growth' THEN v_forecast_growth
            WHEN 'size' THEN v_size.total_sam
            WHEN 'customer_access' THEN v_access_score
            WHEN 'competition' THEN 100 - v_competition_score
            WHEN 'obtainability' THEN v_obtainability_score
        END,
        CASE pc.criterion_code
            WHEN 'growth' THEN v_growth_score
            WHEN 'size' THEN v_size_score
            WHEN 'customer_access' THEN v_access_score
            WHEN 'competition' THEN v_competition_score
            WHEN 'obtainability' THEN v_obtainability_score
        END,
        pc.weight *
        CASE pc.criterion_code
            WHEN 'growth' THEN v_growth_score
            WHEN 'size' THEN v_size_score
            WHEN 'customer_access' THEN v_access_score
            WHEN 'competition' THEN v_competition_score
            WHEN 'obtainability' THEN v_obtainability_score
        END
    FROM policy_criteria pc
    WHERE pc.policy_id = p_policy_id;

    INSERT INTO market_audit_log (
        market_id,
        action,
        details
    )
    VALUES (
        p_market_id,
        'MARKET_EVALUATED',
        jsonb_build_object(
            'evaluation_id', v_evaluation_id,
            'policy_id', p_policy_id,
            'score', v_score,
            'rating', v_rating
        )
    );
END;
$$;

-- ============================================================
-- 18. FORECAST GENERATION PROCEDURE
-- ============================================================

CREATE OR REPLACE PROCEDURE generate_market_forecasts(
    p_evaluation_id BIGINT,
    p_years INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_market_id BIGINT;
    v_current_revenue NUMERIC;
    v_current_year INTEGER;
    v_growth NUMERIC;
    v_adjustment NUMERIC;
    v_scenario scenario_type;
    v_scenario_growth NUMERIC;
    v_year INTEGER;
BEGIN
    IF p_years < 1 OR p_years > 50 THEN
        RAISE EXCEPTION 'Forecast horizon must be between 1 and 50';
    END IF;

    SELECT market_id, forecast_growth
    INTO v_market_id, v_growth
    FROM market_evaluations
    WHERE evaluation_id = p_evaluation_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Evaluation does not exist';
    END IF;

    SELECT observation_year, revenue
    INTO v_current_year, v_current_revenue
    FROM market_observations
    WHERE market_id = v_market_id
    ORDER BY observation_year DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Historical revenue is unavailable';
    END IF;

    FOR v_scenario, v_adjustment IN
        SELECT *
        FROM (
            VALUES
                ('pessimistic'::scenario_type, -0.05::NUMERIC),
                ('base'::scenario_type, 0::NUMERIC),
                ('optimistic'::scenario_type, 0.05::NUMERIC)
        ) AS scenarios(scenario, adjustment)
    LOOP
        v_scenario_growth := v_growth + v_adjustment;

        IF v_scenario_growth <= -1 THEN
            RAISE EXCEPTION 'Scenario growth cannot be below -100%%';
        END IF;

        FOR v_year IN 1..p_years LOOP
            INSERT INTO market_forecasts (
                market_id,
                evaluation_id,
                forecast_year,
                projected_revenue,
                growth_rate,
                scenario
            )
            VALUES (
                v_market_id,
                p_evaluation_id,
                v_current_year + v_year,
                v_current_revenue
                    * power(1 + v_scenario_growth, v_year),
                v_scenario_growth,
                v_scenario
            )
            ON CONFLICT (
                evaluation_id,
                forecast_year,
                scenario
            )
            DO UPDATE SET
                projected_revenue = EXCLUDED.projected_revenue,
                growth_rate = EXCLUDED.growth_rate;
        END LOOP;
    END LOOP;
END;
$$;

-- ============================================================
-- 19. REPORTING VIEW
-- ============================================================

CREATE OR REPLACE VIEW market_analysis_dashboard AS
SELECT
    m.market_id,
    m.market_code,
    m.market_name,
    m.industry,
    m.geography,
    m.current_stage,

    e.evaluation_id,
    e.tam,
    e.sam,
    e.som,
    e.historical_cagr,
    e.forecast_growth,
    e.attractiveness_score,
    e.rating,
    e.evaluation_date

FROM markets m

LEFT JOIN LATERAL (
    SELECT *
    FROM market_evaluations me
    WHERE me.market_id = m.market_id
    ORDER BY me.evaluation_date DESC
    LIMIT 1
) e ON TRUE;

-- ============================================================
-- 20. SEGMENT PERFORMANCE VIEW
-- ============================================================

CREATE OR REPLACE VIEW market_segment_dashboard AS
SELECT
    m.market_name,
    s.segment_name,
    s.customer_count,
    s.annual_spend,

    s.customer_count * s.annual_spend AS tam,

    s.customer_count
        * s.annual_spend
        * s.addressable_rate AS sam,

    s.customer_count
        * s.annual_spend
        * s.addressable_rate
        * s.serviceable_rate
        * s.obtainable_rate AS som,

    s.annual_growth_rate,
    s.competition_intensity

FROM market_segments s
JOIN markets m ON m.market_id = s.market_id;

-- ============================================================
-- 21. SYNTHETIC MARKET DATA
-- ============================================================

INSERT INTO markets (
    market_code,
    market_name,
    industry,
    geography,
    currency_code,
    description,
    current_stage
)
VALUES (
    'B2B-TECH-INDIA',
    'Enterprise Technology Solutions',
    'Enterprise Technology',
    'India',
    'USD',
    'Synthetic enterprise technology market for analytical demonstration.',
    'growing'
);

INSERT INTO market_segments (
    market_id,
    segment_name,
    customer_count,
    annual_spend,
    addressable_rate,
    serviceable_rate,
    obtainable_rate,
    annual_growth_rate,
    competition_intensity
)
SELECT
    market_id,
    segment_name,
    customer_count,
    annual_spend,
    addressable_rate,
    serviceable_rate,
    obtainable_rate,
    annual_growth_rate,
    competition_intensity
FROM markets
CROSS JOIN (
    VALUES
    (
        'Enterprise',
        10000::BIGINT,
        50000::NUMERIC,
        0.75::NUMERIC,
        0.60::NUMERIC,
        0.10::NUMERIC,
        0.16::NUMERIC,
        0.70::NUMERIC
    ),
    (
        'Mid-market',
        40000::BIGINT,
        12000::NUMERIC,
        0.80::NUMERIC,
        0.65::NUMERIC,
        0.08::NUMERIC,
        0.21::NUMERIC,
        0.55::NUMERIC
    ),
    (
        'Small business',
        150000::BIGINT,
        2500::NUMERIC,
        0.55::NUMERIC,
        0.50::NUMERIC,
        0.04::NUMERIC,
        0.12::NUMERIC,
        0.85::NUMERIC
    )
) AS data(
    segment_name,
    customer_count,
    annual_spend,
    addressable_rate,
    serviceable_rate,
    obtainable_rate,
    annual_growth_rate,
    competition_intensity
)
WHERE market_code = 'B2B-TECH-INDIA';

INSERT INTO market_observations (
    market_id,
    observation_year,
    revenue,
    source_name,
    confidence_score
)
SELECT
    market_id,
    data.observation_year,
    data.revenue,
    'Synthetic demonstration dataset',
    90
FROM markets
CROSS JOIN (
    VALUES
        (2021, 250000000::NUMERIC),
        (2022, 280000000::NUMERIC),
        (2023, 320000000::NUMERIC),
        (2024, 360000000::NUMERIC),
        (2025, 410000000::NUMERIC)
) AS data(observation_year, revenue)
WHERE market_code = 'B2B-TECH-INDIA';

INSERT INTO competitors (
    market_id,
    competitor_name,
    estimated_market_share,
    pricing_position,
    competitive_strength,
    competitive_weakness
)
SELECT
    market_id,
    data.competitor_name,
    data.market_share,
    data.pricing_position,
    data.competitive_strength,
    data.weakness
FROM markets
CROSS JOIN (
    VALUES
        (
            'Competitor Alpha',
            0.25::NUMERIC,
            'Premium',
            85::NUMERIC,
            'Higher implementation cost'
        ),
        (
            'Competitor Beta',
            0.18::NUMERIC,
            'Mid-range',
            72::NUMERIC,
            'Limited product integration'
        ),
        (
            'Competitor Gamma',
            0.12::NUMERIC,
            'Economy',
            65::NUMERIC,
            'Limited enterprise coverage'
        )
) AS data(
    competitor_name,
    market_share,
    pricing_position,
    competitive_strength,
    weakness
)
WHERE market_code = 'B2B-TECH-INDIA';

INSERT INTO market_trends (
    market_id,
    trend_name,
    category,
    direction,
    estimated_impact,
    confidence_score,
    observation_year,
    evidence_description
)
SELECT
    market_id,
    data.trend_name,
    data.category,
    data.direction,
    data.impact,
    data.confidence,
    2025,
    data.evidence
FROM markets
CROSS JOIN (
    VALUES
    (
        'Enterprise cloud adoption',
        'Technology',
        'increasing'::trend_direction,
        85::NUMERIC,
        90::NUMERIC,
        'Illustrative expansion in cloud adoption.'
    ),
    (
        'Automation demand',
        'Operations',
        'increasing'::trend_direction,
        78::NUMERIC,
        82::NUMERIC,
        'Illustrative increase in automation demand.'
    ),
    (
        'Legacy infrastructure',
        'Infrastructure',
        'decreasing'::trend_direction,
        -45::NUMERIC,
        75::NUMERIC,
        'Illustrative reduction in legacy infrastructure preference.'
    ),
    (
        'Cybersecurity spending',
        'Security',
        'increasing'::trend_direction,
        92::NUMERIC,
        88::NUMERIC,
        'Illustrative growth in security investment.'
    )
) AS data(
    trend_name,
    category,
    direction,
    impact,
    confidence,
    evidence
)
WHERE market_code = 'B2B-TECH-INDIA';

-- ============================================================
-- 22. STRATEGIC POLICY AND WEIGHTS
-- ============================================================

INSERT INTO attractiveness_policies (
    policy_name,
    description
)
VALUES (
    'Standard Strategic Market Assessment',
    'Weighted market growth, size, access, competition and obtainability.'
);

INSERT INTO policy_criteria (
    policy_id,
    criterion_code,
    criterion_name,
    weight,
    higher_is_better
)
SELECT
    policy_id,
    data.code,
    data.name,
    data.weight,
    TRUE
FROM attractiveness_policies
CROSS JOIN (
    VALUES
        ('growth', 'Market growth', 0.25::NUMERIC),
        ('size', 'Serviceable market size', 0.20::NUMERIC),
        ('customer_access', 'Customer access', 0.20::NUMERIC),
        ('competition', 'Competitive conditions', 0.20::NUMERIC),
        ('obtainability', 'Market obtainability', 0.15::NUMERIC)
) AS data(code, name, weight)
WHERE policy_name = 'Standard Strategic Market Assessment';

-- ============================================================
-- 23. EXECUTE EVALUATION AND FORECAST WORKFLOW
-- ============================================================

DO $$
DECLARE
    v_market_id BIGINT;
    v_policy_id BIGINT;
    v_evaluation_id BIGINT;
BEGIN
    SELECT market_id
    INTO v_market_id
    FROM markets
    WHERE market_code = 'B2B-TECH-INDIA';

    SELECT policy_id
    INTO v_policy_id
    FROM attractiveness_policies
    WHERE policy_name = 'Standard Strategic Market Assessment';

    CALL evaluate_market(v_market_id, v_policy_id);

    SELECT evaluation_id
    INTO v_evaluation_id
    FROM market_evaluations
    WHERE market_id = v_market_id
    ORDER BY evaluation_date DESC
    LIMIT 1;

    CALL generate_market_forecasts(v_evaluation_id, 5);
END;
$$;

COMMIT;

-- ============================================================
-- 24. MARKET SIZE RETRIEVAL
-- ============================================================

SELECT
    m.market_name,
    sizes.total_tam,
    sizes.total_sam,
    sizes.total_som
FROM markets m
CROSS JOIN LATERAL calculate_market_size(m.market_id) sizes
WHERE m.market_code = 'B2B-TECH-INDIA';

-- ============================================================
-- 25. MARKET DASHBOARD
-- ============================================================

SELECT *
FROM market_analysis_dashboard
ORDER BY evaluation_date DESC NULLS LAST;

-- ============================================================
-- 26. SEGMENT AGGREGATION
-- ============================================================

SELECT
    segment_name,
    SUM(tam) AS total_tam,
    SUM(sam) AS total_sam,
    SUM(som) AS total_som,
    AVG(annual_growth_rate) AS average_growth,
    AVG(competition_intensity) AS average_competition
FROM market_segment_dashboard
GROUP BY segment_name
ORDER BY total_sam DESC;

-- ============================================================
-- 27. HISTORICAL GROWTH VALIDATION
-- ============================================================

SELECT
    market_name,
    calculate_historical_cagr(market_id) AS historical_cagr,
    calculate_forecast_growth(market_id) AS forecast_growth
FROM markets
WHERE market_code = 'B2B-TECH-INDIA';

-- ============================================================
-- 28. COMPETITIVE LANDSCAPE
-- ============================================================

SELECT
    competitor_name,
    estimated_market_share,
    pricing_position,
    competitive_strength
FROM competitors c
JOIN markets m ON m.market_id = c.market_id
WHERE m.market_code = 'B2B-TECH-INDIA'
ORDER BY estimated_market_share DESC;

-- ============================================================
-- 29. TREND REPORT
-- ============================================================

SELECT
    trend_name,
    category,
    direction,
    estimated_impact,
    confidence_score,
    evidence_description
FROM market_trends t
JOIN markets m ON m.market_id = t.market_id
WHERE m.market_code = 'B2B-TECH-INDIA'
ORDER BY ABS(estimated_impact) DESC;

-- ============================================================
-- 30. FORECAST SCENARIO COMPARISON
-- ============================================================

SELECT
    forecast_year,
    scenario,
    projected_revenue,
    growth_rate
FROM market_forecasts f
JOIN markets m ON m.market_id = f.market_id
WHERE m.market_code = 'B2B-TECH-INDIA'
ORDER BY forecast_year, scenario;

-- ============================================================
-- 31. EVALUATION CRITERIA BREAKDOWN
-- ============================================================

SELECT
    pc.criterion_name,
    pc.weight,
    es.raw_value,
    es.normalized_score,
    es.weighted_contribution
FROM evaluation_scores es
JOIN policy_criteria pc
    ON pc.criterion_id = es.criterion_id
JOIN market_evaluations e
    ON e.evaluation_id = es.evaluation_id
JOIN markets m
    ON m.market_id = e.market_id
WHERE m.market_code = 'B2B-TECH-INDIA'
ORDER BY pc.criterion_name;

-- ============================================================
-- 32. DATA QUALITY VALIDATION
-- ============================================================

SELECT
    market_code,
    market_name,
    CASE
        WHEN NOT EXISTS (
            SELECT 1
            FROM market_segments s
            WHERE s.market_id = m.market_id
        )
        THEN 'MISSING SEGMENTS'

        WHEN (
            SELECT COUNT(*)
            FROM market_observations o
            WHERE o.market_id = m.market_id
        ) < 2
        THEN 'INSUFFICIENT HISTORY'

        WHEN (
            SELECT COUNT(*)
            FROM market_evaluations e
            WHERE e.market_id = m.market_id
        ) = 0
        THEN 'NOT EVALUATED'

        ELSE 'VALID'
    END AS data_quality_status
FROM markets m;

-- ============================================================
-- 33. AUDIT REPORT
-- ============================================================

SELECT
    audit_id,
    market_id,
    action,
    details,
    recorded_at
FROM market_audit_log
ORDER BY recorded_at DESC;

-- ============================================================
-- 34. TRANSACTIONAL FAILURE EXAMPLE
-- ============================================================
--
-- Uncomment to verify that constraints reject invalid market data.
-- The exception rolls back the attempted insert.
--
-- BEGIN;
--
-- INSERT INTO market_segments (
--     market_id,
--     segment_name,
--     customer_count,
--     annual_spend,
--     addressable_rate,
--     serviceable_rate,
--     obtainable_rate,
--     annual_growth_rate,
--     competition_intensity
-- )
-- SELECT
--     market_id,
--     'Invalid Segment',
--     100,
--     1000,
--     1.50,
--     0.50,
--     0.10,
--     0.10,
--     0.50
-- FROM markets
-- WHERE market_code = 'B2B-TECH-INDIA';
--
-- ROLLBACK;
--
-- ============================================================
-- END OF MARKET ANALYSIS DATABASE
-- ============================================================
