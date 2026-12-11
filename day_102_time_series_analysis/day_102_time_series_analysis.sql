/*
===============================================================================
TIME-SERIES ANALYSIS: TRENDS, SEASONALITY AND FORECASTING
Database: PostgreSQL 15+
Schema: timeseries
===============================================================================

Implemented capabilities:
1. Time-series dataset management.
2. Frequency and observation validation.
3. Missing-period detection.
4. Moving averages.
5. Linear trend estimation.
6. Additive seasonal decomposition.
7. Forecast generation.
8. MAE, RMSE and MAPE evaluation.
9. Out-of-sample model evaluation.
10. Forecast history and reporting.
11. Transaction-safe ingestion.
12. Database constraints and audit triggers.

Forecast model:
Y(t) = Trend(t) + Seasonal(t) + Residual(t)

Trend(t) = Intercept + Slope * t

Seasonal(t) = Average detrended residual for the
              corresponding seasonal position.

This is an additive decomposition model, not an ARIMA or
exponential-smoothing implementation.
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS timeseries;

SET search_path TO timeseries, public;

-- ============================================================================
-- 1. ENUM TYPES
-- ============================================================================

CREATE TYPE frequency_type AS ENUM (
    'monthly',
    'quarterly',
    'weekly'
);

CREATE TYPE model_status AS ENUM (
    'draft',
    'ready',
    'evaluated',
    'forecasted',
    'failed'
);

CREATE TYPE forecast_status AS ENUM (
    'generated',
    'validated',
    'superseded'
);

-- ============================================================================
-- 2. DATASET
-- ============================================================================

CREATE TABLE dataset (
    dataset_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    frequency frequency_type NOT NULL DEFAULT 'monthly',
    target_unit VARCHAR(50) NOT NULL DEFAULT 'units',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT dataset_name_not_empty
        CHECK (length(trim(dataset_name)) > 0),

    CONSTRAINT dataset_unit_not_empty
        CHECK (length(trim(target_unit)) > 0)
);

-- ============================================================================
-- 3. OBSERVATIONS
-- ============================================================================

CREATE TABLE observation (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_id BIGINT NOT NULL REFERENCES dataset(dataset_id),
    observation_period DATE NOT NULL,
    observed_value NUMERIC(20, 6) NOT NULL,
    source_reference VARCHAR(200),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT observation_period_month_start
        CHECK (EXTRACT(DAY FROM observation_period) = 1),

    CONSTRAINT observation_value_finite
        CHECK (
            observed_value > '-Infinity'::NUMERIC
            AND observed_value < 'Infinity'::NUMERIC
        ),

    CONSTRAINT unique_dataset_period
        UNIQUE (dataset_id, observation_period)
);

CREATE INDEX idx_observation_dataset_period
    ON observation(dataset_id, observation_period);

CREATE INDEX idx_observation_period
    ON observation(observation_period);

-- ============================================================================
-- 4. ANALYSIS MODEL
-- ============================================================================

CREATE TABLE analysis_model (
    model_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dataset_id BIGINT NOT NULL REFERENCES dataset(dataset_id),
    model_name VARCHAR(150) NOT NULL,
    seasonal_period INTEGER NOT NULL,
    training_observation_count INTEGER NOT NULL,
    slope NUMERIC(20, 10),
    intercept NUMERIC(20, 10),
    r_squared NUMERIC(12, 10),
    status model_status NOT NULL DEFAULT 'draft',
    trained_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT seasonal_period_valid
        CHECK (seasonal_period BETWEEN 2 AND 365),

    CONSTRAINT training_count_valid
        CHECK (training_observation_count >= 0),

    CONSTRAINT r_squared_valid
        CHECK (r_squared IS NULL OR r_squared BETWEEN 0 AND 1)
);

CREATE INDEX idx_model_dataset_status
    ON analysis_model(dataset_id, status);

-- ============================================================================
-- 5. SEASONAL INDICES
-- ============================================================================

CREATE TABLE seasonal_index (
    seasonal_index_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL REFERENCES analysis_model(model_id)
        ON DELETE CASCADE,
    seasonal_position INTEGER NOT NULL,
    seasonal_effect NUMERIC(20, 10) NOT NULL,

    CONSTRAINT unique_model_seasonal_position
        UNIQUE(model_id, seasonal_position),

    CONSTRAINT seasonal_position_positive
        CHECK (seasonal_position >= 0)
);

-- ============================================================================
-- 6. FORECASTS
-- ============================================================================

CREATE TABLE forecast (
    forecast_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL REFERENCES analysis_model(model_id),
    forecast_period DATE NOT NULL,
    predicted_value NUMERIC(20, 6) NOT NULL,
    lower_bound NUMERIC(20, 6) NOT NULL,
    upper_bound NUMERIC(20, 6) NOT NULL,
    status forecast_status NOT NULL DEFAULT 'generated',
    generated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT forecast_bounds_valid
        CHECK (
            lower_bound <= predicted_value
            AND predicted_value <= upper_bound
        ),

    CONSTRAINT unique_model_forecast_period
        UNIQUE(model_id, forecast_period)
);

CREATE INDEX idx_forecast_model_period
    ON forecast(model_id, forecast_period);

-- ============================================================================
-- 7. MODEL EVALUATION
-- ============================================================================

CREATE TABLE model_evaluation (
    evaluation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL REFERENCES analysis_model(model_id),
    test_start DATE NOT NULL,
    test_end DATE NOT NULL,
    mae NUMERIC(20, 8) NOT NULL,
    rmse NUMERIC(20, 8) NOT NULL,
    mape NUMERIC(20, 8),
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT evaluation_dates_valid
        CHECK (test_start <= test_end),

    CONSTRAINT evaluation_metrics_nonnegative
        CHECK (
            mae >= 0
            AND rmse >= 0
            AND (mape IS NULL OR mape >= 0)
        )
);

CREATE INDEX idx_evaluation_model
    ON model_evaluation(model_id, evaluated_at DESC);

-- ============================================================================
-- 8. AUDIT LOG
-- ============================================================================

CREATE TABLE observation_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    observation_id BIGINT,
    dataset_id BIGINT NOT NULL,
    operation VARCHAR(10) NOT NULL,
    old_value NUMERIC(20, 6),
    new_value NUMERIC(20, 6),
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    database_user TEXT NOT NULL DEFAULT CURRENT_USER
);

-- ============================================================================
-- 9. VALIDATION TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION validate_observation_frequency()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    selected_frequency frequency_type;
BEGIN
    SELECT frequency
    INTO selected_frequency
    FROM dataset
    WHERE dataset_id = NEW.dataset_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Dataset % does not exist', NEW.dataset_id;
    END IF;

    IF selected_frequency = 'monthly'
       AND EXTRACT(DAY FROM NEW.observation_period) <> 1 THEN
        RAISE EXCEPTION 'Monthly observations must use month-start dates';
    END IF;

    IF selected_frequency = 'quarterly'
       AND (
           EXTRACT(DAY FROM NEW.observation_period) <> 1
           OR EXTRACT(MONTH FROM NEW.observation_period) NOT IN (1, 4, 7, 10)
       ) THEN
        RAISE EXCEPTION 'Quarterly observations must start in Jan, Apr, Jul or Oct';
    END IF;

    IF selected_frequency = 'weekly'
       AND EXTRACT(ISODOW FROM NEW.observation_period) <> 1 THEN
        RAISE EXCEPTION 'Weekly observations must use Monday dates';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_observation_frequency
BEFORE INSERT OR UPDATE OF dataset_id, observation_period
ON observation
FOR EACH ROW
EXECUTE FUNCTION validate_observation_frequency();

-- ============================================================================
-- 10. OBSERVATION AUDIT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION audit_observation_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO observation_audit (
            observation_id,
            dataset_id,
            operation,
            new_value
        )
        VALUES (
            NEW.observation_id,
            NEW.dataset_id,
            'INSERT',
            NEW.observed_value
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO observation_audit (
            observation_id,
            dataset_id,
            operation,
            old_value,
            new_value
        )
        VALUES (
            NEW.observation_id,
            NEW.dataset_id,
            'UPDATE',
            OLD.observed_value,
            NEW.observed_value
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO observation_audit (
            observation_id,
            dataset_id,
            operation,
            old_value
        )
        VALUES (
            OLD.observation_id,
            OLD.dataset_id,
            'DELETE',
            OLD.observed_value
        );

        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_observation_audit
AFTER INSERT OR UPDATE OR DELETE
ON observation
FOR EACH ROW
EXECUTE FUNCTION audit_observation_change();

-- ============================================================================
-- 11. MISSING-PERIOD DETECTION
-- ============================================================================

CREATE OR REPLACE FUNCTION find_missing_months(
    p_dataset_id BIGINT
)
RETURNS TABLE (
    missing_period DATE
)
LANGUAGE sql
STABLE
AS $$
    WITH bounds AS (
        SELECT
            MIN(observation_period) AS first_period,
            MAX(observation_period) AS last_period
        FROM observation
        WHERE dataset_id = p_dataset_id
    ),
    calendar AS (
        SELECT generated_period::DATE AS period
        FROM bounds,
        LATERAL generate_series(
            first_period::TIMESTAMP,
            last_period::TIMESTAMP,
            INTERVAL '1 month'
        ) AS generated_period
        WHERE first_period IS NOT NULL
    )
    SELECT calendar.period
    FROM calendar
    LEFT JOIN observation o
        ON o.dataset_id = p_dataset_id
       AND o.observation_period = calendar.period
    WHERE o.observation_id IS NULL
    ORDER BY calendar.period;
$$;

-- ============================================================================
-- 12. MOVING AVERAGE
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_moving_average(
    p_dataset_id BIGINT,
    p_window INTEGER
)
RETURNS TABLE (
    observation_period DATE,
    observed_value NUMERIC,
    moving_average NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_window < 1 OR p_window > 120 THEN
        RAISE EXCEPTION 'Moving-average window must be between 1 and 120';
    END IF;

    RETURN QUERY
    SELECT
        o.observation_period,
        o.observed_value,
        AVG(o.observed_value) OVER (
            ORDER BY o.observation_period
            ROWS BETWEEN (p_window - 1) PRECEDING AND CURRENT ROW
        )
    FROM observation o
    WHERE o.dataset_id = p_dataset_id
    ORDER BY o.observation_period;
END;
$$;

-- ============================================================================
-- 13. TREND ESTIMATION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_linear_trend(
    p_dataset_id BIGINT
)
RETURNS TABLE (
    observation_count BIGINT,
    slope NUMERIC,
    intercept NUMERIC,
    r_squared NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF (
        SELECT COUNT(*)
        FROM observation
        WHERE dataset_id = p_dataset_id
    ) < 3 THEN
        RAISE EXCEPTION 'At least three observations are required';
    END IF;

    RETURN QUERY
    WITH indexed AS (
        SELECT
            ROW_NUMBER() OVER (
                ORDER BY observation_period
            ) - 1 AS x,
            observed_value::DOUBLE PRECISION AS y
        FROM observation
        WHERE dataset_id = p_dataset_id
    ),
    stats AS (
        SELECT
            COUNT(*) AS n,
            AVG(x::DOUBLE PRECISION) AS x_mean,
            AVG(y) AS y_mean,
            REGR_SLOPE(y, x::DOUBLE PRECISION) AS slope_value,
            REGR_INTERCEPT(y, x::DOUBLE PRECISION) AS intercept_value,
            REGR_R2(y, x::DOUBLE PRECISION) AS r2
        FROM indexed
    )
    SELECT
        n,
        slope_value::NUMERIC,
        intercept_value::NUMERIC,
        COALESCE(r2, 1.0)::NUMERIC
    FROM stats;
END;
$$;

-- ============================================================================
-- 14. ADDITIVE SEASONAL DECOMPOSITION
-- ============================================================================

CREATE OR REPLACE FUNCTION calculate_seasonality(
    p_dataset_id BIGINT,
    p_period INTEGER
)
RETURNS TABLE (
    seasonal_position INTEGER,
    seasonal_effect NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_period < 2 OR p_period > 365 THEN
        RAISE EXCEPTION 'Invalid seasonal period';
    END IF;

    IF (
        SELECT COUNT(*)
        FROM observation
        WHERE dataset_id = p_dataset_id
    ) < 2 * p_period THEN
        RAISE EXCEPTION 'At least two seasonal cycles are required';
    END IF;

    RETURN QUERY
    WITH indexed AS (
        SELECT
            ROW_NUMBER() OVER (
                ORDER BY observation_period
            ) - 1 AS x,
            observed_value::DOUBLE PRECISION AS y
        FROM observation
        WHERE dataset_id = p_dataset_id
    ),
    trend AS (
        SELECT
            REGR_SLOPE(y, x::DOUBLE PRECISION) AS slope,
            REGR_INTERCEPT(y, x::DOUBLE PRECISION) AS intercept
        FROM indexed
    ),
    residuals AS (
        SELECT
            MOD(i.x, p_period)::INTEGER AS position,
            i.y - (
                t.intercept + t.slope * i.x::DOUBLE PRECISION
            ) AS residual
        FROM indexed i
        CROSS JOIN trend t
    ),
    raw_seasonal AS (
        SELECT
            position,
            AVG(residual) AS seasonal_value
        FROM residuals
        GROUP BY position
    ),
    centered AS (
        SELECT
            position,
            seasonal_value - AVG(seasonal_value) OVER () AS effect
        FROM raw_seasonal
    )
    SELECT
        position,
        effect::NUMERIC
    FROM centered
    ORDER BY position;
END;
$$;

-- ============================================================================
-- 15. FORECAST GENERATION PROCEDURE
-- ============================================================================

CREATE OR REPLACE PROCEDURE generate_forecast(
    p_model_id BIGINT,
    p_horizon INTEGER,
    p_confidence_multiplier NUMERIC DEFAULT 1.96
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_dataset_id BIGINT;
    v_period INTEGER;
    v_count INTEGER;
    v_slope DOUBLE PRECISION;
    v_intercept DOUBLE PRECISION;
    v_residual_std DOUBLE PRECISION;
    v_last_date DATE;
    v_step INTEGER;
    v_index INTEGER;
    v_prediction DOUBLE PRECISION;
    v_uncertainty DOUBLE PRECISION;
    v_seasonal DOUBLE PRECISION;
BEGIN
    IF p_horizon < 1 OR p_horizon > 120 THEN
        RAISE EXCEPTION 'Forecast horizon must be between 1 and 120';
    END IF;

    IF p_confidence_multiplier <= 0 THEN
        RAISE EXCEPTION 'Confidence multiplier must be positive';
    END IF;

    SELECT
        m.dataset_id,
        m.seasonal_period
    INTO
        v_dataset_id,
        v_period
    FROM analysis_model m
    WHERE m.model_id = p_model_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Model % not found', p_model_id;
    END IF;

    SELECT
        COUNT(*),
        MAX(observation_period)
    INTO
        v_count,
        v_last_date
    FROM observation
    WHERE dataset_id = v_dataset_id;

    IF v_count < 2 * v_period THEN
        RAISE EXCEPTION 'Insufficient training observations';
    END IF;

    SELECT
        slope,
        intercept
    INTO
        v_slope,
        v_intercept
    FROM calculate_linear_trend(v_dataset_id);

    SELECT SQRT(
        SUM(POWER(
            o.observed_value::DOUBLE PRECISION -
            (
                v_intercept +
                v_slope * (
                    ROW_NUMBER() OVER (
                        ORDER BY o.observation_period
                    ) - 1
                ) +
                s.seasonal_effect::DOUBLE PRECISION
            ),
            2
        )) / GREATEST(v_count - 2, 1)
    )
    INTO v_residual_std
    FROM observation o
    JOIN seasonal_index s
      ON s.model_id = p_model_id
     AND s.seasonal_position = MOD(
         (
             SELECT COUNT(*)::INTEGER - 1
             FROM observation earlier
             WHERE earlier.dataset_id = o.dataset_id
               AND earlier.observation_period <= o.observation_period
         ),
         v_period
     )
    WHERE o.dataset_id = v_dataset_id;

    IF v_residual_std IS NULL THEN
        RAISE EXCEPTION 'Residual estimation failed';
    END IF;

    DELETE FROM forecast
    WHERE model_id = p_model_id
      AND status = 'generated';

    FOR v_step IN 1..p_horizon LOOP
        v_index := v_count + v_step - 1;

        SELECT seasonal_effect
        INTO v_seasonal
        FROM seasonal_index
        WHERE model_id = p_model_id
          AND seasonal_position = MOD(v_index, v_period);

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Missing seasonal index for position %',
                MOD(v_index, v_period);
        END IF;

        v_prediction :=
            v_intercept +
            v_slope * v_index +
            v_seasonal;

        v_uncertainty :=
            p_confidence_multiplier *
            v_residual_std *
            SQRT(1.0 + (v_step - 1)::DOUBLE PRECISION / v_count);

        INSERT INTO forecast (
            model_id,
            forecast_period,
            predicted_value,
            lower_bound,
            upper_bound
        )
        VALUES (
            p_model_id,
            CASE
                WHEN (
                    SELECT frequency
                    FROM dataset
                    WHERE dataset_id = v_dataset_id
                ) = 'monthly'
                THEN (
                    v_last_date +
                    MAKE_INTERVAL(months => v_step)
                )::DATE
                WHEN (
                    SELECT frequency
                    FROM dataset
                    WHERE dataset_id = v_dataset_id
                ) = 'quarterly'
                THEN (
                    v_last_date +
                    MAKE_INTERVAL(months => 3 * v_step)
                )::DATE
                ELSE (
                    v_last_date +
                    MAKE_INTERVAL(weeks => v_step)
                )::DATE
            END,
            v_prediction,
            v_prediction - v_uncertainty,
            v_prediction + v_uncertainty
        );
    END LOOP;

    UPDATE analysis_model
    SET status = 'forecasted'
    WHERE model_id = p_model_id;
END;
$$;

-- ============================================================================
-- 16. REPORTING VIEW
-- ============================================================================

CREATE OR REPLACE VIEW dataset_analysis_report AS
SELECT
    d.dataset_id,
    d.dataset_name,
    d.frequency,
    COUNT(o.observation_id) AS observation_count,
    MIN(o.observation_period) AS first_period,
    MAX(o.observation_period) AS last_period,
    ROUND(AVG(o.observed_value), 3) AS average_value,
    ROUND(STDDEV_POP(o.observed_value), 3) AS population_stddev,
    ROUND(MIN(o.observed_value), 3) AS minimum_value,
    ROUND(MAX(o.observed_value), 3) AS maximum_value
FROM dataset d
LEFT JOIN observation o
    ON o.dataset_id = d.dataset_id
GROUP BY
    d.dataset_id,
    d.dataset_name,
    d.frequency;

-- ============================================================================
-- 17. SAMPLE DATASET
-- ============================================================================

INSERT INTO dataset (
    dataset_name,
    description,
    frequency,
    target_unit
)
VALUES (
    'Retail Monthly Sales',
    'Five-year monthly retail sales with trend and seasonal variation.',
    'monthly',
    'INR'
);

-- Generate 60 monthly observations.
INSERT INTO observation (
    dataset_id,
    observation_period,
    observed_value,
    source_reference
)
SELECT
    d.dataset_id,
    DATE '2022-01-01' + (g.n * INTERVAL '1 month'),
    (
        1000
        + 12 * g.n
        + (
            ARRAY[
                -100, -60, -20, 20, 60, 100,
                130, 110, 70, 20, -40, -90
            ]
        )[MOD(g.n, 12) + 1]
        + (MOD(g.n * 17, 19) - 9) * 2
    )::NUMERIC(20, 6),
    'synthetic-retail-dataset'
FROM dataset d
CROSS JOIN generate_series(0, 59) AS g(n)
WHERE d.dataset_name = 'Retail Monthly Sales';

-- ============================================================================
-- 18. CREATE ANALYSIS MODEL
-- ============================================================================

INSERT INTO analysis_model (
    dataset_id,
    model_name,
    seasonal_period,
    training_observation_count,
    status
)
SELECT
    dataset_id,
    'Linear Trend Additive Seasonal Model',
    12,
    60,
    'ready'
FROM dataset
WHERE dataset_name = 'Retail Monthly Sales';

-- ============================================================================
-- 19. STORE TREND PARAMETERS
-- ============================================================================

UPDATE analysis_model m
SET
    slope = t.slope,
    intercept = t.intercept,
    r_squared = t.r_squared,
    trained_at = CURRENT_TIMESTAMP
FROM calculate_linear_trend(
    (
        SELECT dataset_id
        FROM dataset
        WHERE dataset_name = 'Retail Monthly Sales'
    )
) t
WHERE m.model_name = 'Linear Trend Additive Seasonal Model';

-- ============================================================================
-- 20. STORE SEASONAL INDICES
-- ============================================================================

INSERT INTO seasonal_index (
    model_id,
    seasonal_position,
    seasonal_effect
)
SELECT
    m.model_id,
    s.seasonal_position,
    s.seasonal_effect
FROM analysis_model m
CROSS JOIN LATERAL calculate_seasonality(
    m.dataset_id,
    m.seasonal_period
) s
WHERE m.model_name = 'Linear Trend Additive Seasonal Model'
ON CONFLICT (model_id, seasonal_position)
DO UPDATE SET
    seasonal_effect = EXCLUDED.seasonal_effect;

-- ============================================================================
-- 21. OUT-OF-SAMPLE VALIDATION
-- ============================================================================

WITH indexed AS (
    SELECT
        observation_period,
        observed_value,
        ROW_NUMBER() OVER (
            ORDER BY observation_period
        ) AS row_number,
        COUNT(*) OVER () AS total_count
    FROM observation
    WHERE dataset_id = (
        SELECT dataset_id
        FROM dataset
        WHERE dataset_name = 'Retail Monthly Sales'
    )
),
training AS (
    SELECT *
    FROM indexed
    WHERE row_number <= total_count - 12
),
test_data AS (
    SELECT *
    FROM indexed
    WHERE row_number > total_count - 12
),
trend AS (
    SELECT
        REGR_SLOPE(
            observed_value::DOUBLE PRECISION,
            (row_number - 1)::DOUBLE PRECISION
        ) AS slope,
        REGR_INTERCEPT(
            observed_value::DOUBLE PRECISION,
            (row_number - 1)::DOUBLE PRECISION
        ) AS intercept
    FROM training
),
seasonal_raw AS (
    SELECT
        MOD(row_number - 1, 12)::INTEGER AS position,
        AVG(
            observed_value::DOUBLE PRECISION -
            (
                trend.intercept +
                trend.slope * (row_number - 1)
            )
        ) AS effect
    FROM training
    CROSS JOIN trend
    GROUP BY MOD(row_number - 1, 12)
),
seasonal AS (
    SELECT
        position,
        effect - AVG(effect) OVER () AS effect
    FROM seasonal_raw
),
predictions AS (
    SELECT
        t.observed_value::DOUBLE PRECISION AS actual,
        (
            trend.intercept +
            trend.slope * (t.row_number - 1) +
            seasonal.effect
        ) AS predicted
    FROM test_data t
    CROSS JOIN trend
    JOIN seasonal
      ON seasonal.position = MOD(t.row_number - 1, 12)
),
metrics AS (
    SELECT
        AVG(ABS(actual - predicted)) AS mae,
        SQRT(AVG(POWER(actual - predicted, 2))) AS rmse,
        AVG(
            ABS((actual - predicted) / NULLIF(actual, 0))
        ) FILTER (WHERE actual <> 0) * 100 AS mape
    FROM predictions
)
INSERT INTO model_evaluation (
    model_id,
    test_start,
    test_end,
    mae,
    rmse,
    mape
)
SELECT
    m.model_id,
    MIN(t.observation_period),
    MAX(t.observation_period),
    metrics.mae,
    metrics.rmse,
    metrics.mape
FROM analysis_model m
JOIN metrics ON TRUE
JOIN test_data t ON TRUE
WHERE m.model_name = 'Linear Trend Additive Seasonal Model'
GROUP BY
    m.model_id,
    metrics.mae,
    metrics.rmse,
    metrics.mape;

UPDATE analysis_model
SET status = 'evaluated'
WHERE model_name = 'Linear Trend Additive Seasonal Model';

-- ============================================================================
-- 22. GENERATE FORECASTS
-- ============================================================================

CALL generate_forecast(
    (
        SELECT model_id
        FROM analysis_model
        WHERE model_name = 'Linear Trend Additive Seasonal Model'
    ),
    12,
    1.96
);

COMMIT;

-- ============================================================================
-- 23. RETRIEVAL QUERIES
-- ============================================================================

-- Dataset statistics.
SELECT *
FROM dataset_analysis_report
ORDER BY dataset_id;

-- Original time series.
SELECT
    observation_period,
    observed_value
FROM observation
WHERE dataset_id = 1
ORDER BY observation_period;

-- Trend coefficients.
SELECT *
FROM calculate_linear_trend(1);

-- ============================================================================
-- 24. MOVING AVERAGE QUERY
-- ============================================================================

SELECT *
FROM calculate_moving_average(1, 12);

-- ============================================================================
-- 25. SEASONALITY QUERY
-- ============================================================================

SELECT *
FROM calculate_seasonality(1, 12);

-- ============================================================================
-- 26. MISSING PERIOD VALIDATION
-- ============================================================================

SELECT *
FROM find_missing_months(1);

-- ============================================================================
-- 27. FORECAST REPORT
-- ============================================================================

SELECT
    m.model_name,
    f.forecast_period,
    f.predicted_value,
    f.lower_bound,
    f.upper_bound,
    f.status
FROM forecast f
JOIN analysis_model m
    ON m.model_id = f.model_id
ORDER BY f.forecast_period;

-- ============================================================================
-- 28. MODEL EVALUATION REPORT
-- ============================================================================

SELECT
    m.model_name,
    e.test_start,
    e.test_end,
    e.mae,
    e.rmse,
    e.mape,
    e.evaluated_at
FROM model_evaluation e
JOIN analysis_model m
    ON m.model_id = e.model_id
ORDER BY e.evaluated_at DESC;

-- ============================================================================
-- 29. AUDIT REPORT
-- ============================================================================

SELECT
    dataset_id,
    operation,
    COUNT(*) AS operation_count,
    MAX(changed_at) AS latest_change
FROM observation_audit
GROUP BY dataset_id, operation
ORDER BY dataset_id, operation;

-- ============================================================================
-- 30. DEMONSTRATE TRANSACTION ROLLBACK
-- ============================================================================

-- The invalid duplicate is intentionally rolled back.
-- The transaction leaves no duplicate observation behind.

BEGIN;

SAVEPOINT before_invalid_observation;

DO $$
BEGIN
    BEGIN
        INSERT INTO observation (
            dataset_id,
            observation_period,
            observed_value
        )
        VALUES (
            1,
            DATE '2022-01-01',
            999999
        );

    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'Duplicate observation correctly rejected.';
    END;
END;
$$;

ROLLBACK;

-- ============================================================================
-- 31. PERFORMANCE AND OPERATIONAL NOTES
-- ============================================================================

-- The composite unique constraint supports efficient dataset-period
-- retrieval and prevents duplicate observations.
--
-- Window functions provide moving averages without procedural loops.
--
-- REGR_SLOPE, REGR_INTERCEPT and REGR_R2 implement least-squares
-- regression inside PostgreSQL.
--
-- For large datasets:
-- 1. Partition observations by dataset or observation-period range.
-- 2. Use incremental ingestion with conflict detection.
-- 3. Materialize expensive reporting views where appropriate.
-- 4. Store model-version identifiers with every forecast.
-- 5. Use role-based database permissions.
-- 6. Restrict direct access to audit and model tables.
-- 7. Run expensive forecast generation asynchronously.
--
-- The confidence interval calculation is an approximate residual-based
-- prediction band. It is not a calibrated probabilistic guarantee.
