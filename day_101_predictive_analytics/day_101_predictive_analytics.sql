-- ============================================================
-- PREDICTIVE ANALYTICS
-- Historical demand forecasting using PostgreSQL
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS predictive_analytics;

SET search_path TO predictive_analytics, public;

-- ------------------------------------------------------------
-- 1. DOMAIN TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS historical_observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    series_name VARCHAR(100) NOT NULL,
    period_number INTEGER NOT NULL CHECK (period_number >= 0),
    observation_date DATE NOT NULL,
    actual_value NUMERIC(14, 4) NOT NULL CHECK (actual_value >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_series_period
        UNIQUE (series_name, period_number),

    CONSTRAINT uq_series_date
        UNIQUE (series_name, observation_date)
);

CREATE TABLE IF NOT EXISTS model_runs (
    model_run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    series_name VARCHAR(100) NOT NULL,
    algorithm VARCHAR(50) NOT NULL,
    model_version VARCHAR(30) NOT NULL,
    training_observations INTEGER NOT NULL
        CHECK (training_observations >= 3),
    training_start_period INTEGER NOT NULL,
    training_end_period INTEGER NOT NULL,
    intercept NUMERIC(18, 8) NOT NULL,
    slope NUMERIC(18, 8) NOT NULL,
    residual_std NUMERIC(18, 8) NOT NULL
        CHECK (residual_std >= 0),
    mae NUMERIC(18, 8),
    rmse NUMERIC(18, 8),
    mape NUMERIC(18, 8),
    model_status VARCHAR(20) NOT NULL
        CHECK (model_status IN (
            'TRAINED',
            'EVALUATED',
            'APPROVED',
            'REJECTED'
        )),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_training_range
        CHECK (training_start_period <= training_end_period)
);

CREATE TABLE IF NOT EXISTS forecast_results (
    forecast_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_run_id BIGINT NOT NULL
        REFERENCES model_runs(model_run_id)
        ON DELETE RESTRICT,
    period_number INTEGER NOT NULL CHECK (period_number >= 0),
    predicted_value NUMERIC(18, 4) NOT NULL
        CHECK (predicted_value >= 0),
    lower_bound NUMERIC(18, 4) NOT NULL
        CHECK (lower_bound >= 0),
    upper_bound NUMERIC(18, 4) NOT NULL,
    forecast_type VARCHAR(20) NOT NULL
        CHECK (forecast_type IN ('VALIDATION', 'FUTURE')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT ck_prediction_interval
        CHECK (
            lower_bound <= predicted_value
            AND predicted_value <= upper_bound
        ),

    CONSTRAINT uq_model_period
        UNIQUE (model_run_id, period_number)
);

CREATE TABLE IF NOT EXISTS model_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    policy_name VARCHAR(100) NOT NULL UNIQUE,
    minimum_training_size INTEGER NOT NULL
        CHECK (minimum_training_size >= 3),
    maximum_mape NUMERIC(8, 4) NOT NULL
        CHECK (maximum_mape >= 0),
    maximum_rmse NUMERIC(12, 4) NOT NULL
        CHECK (maximum_rmse >= 0),
    active BOOLEAN NOT NULL DEFAULT TRUE
);

-- ------------------------------------------------------------
-- 2. INDEXES
-- ------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_observations_series_period
    ON historical_observations(series_name, period_number);

CREATE INDEX IF NOT EXISTS idx_observations_date
    ON historical_observations(observation_date);

CREATE INDEX IF NOT EXISTS idx_model_runs_series_status
    ON model_runs(series_name, model_status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_forecast_model_period
    ON forecast_results(model_run_id, period_number);

-- ------------------------------------------------------------
-- 3. SAMPLE HISTORICAL DATA
-- ------------------------------------------------------------

INSERT INTO historical_observations (
    series_name,
    period_number,
    observation_date,
    actual_value
)
SELECT
    'MONTHLY_PRODUCT_DEMAND',
    period_number,
    DATE '2025-01-01' + (period_number * INTERVAL '1 month'),
    actual_value
FROM (
    VALUES
        (0, 120.0),
        (1, 126.0),
        (2, 131.0),
        (3, 135.0),
        (4, 143.0),
        (5, 148.0),
        (6, 154.0),
        (7, 159.0),
        (8, 165.0),
        (9, 171.0),
        (10, 176.0),
        (11, 184.0),
        (12, 188.0),
        (13, 195.0),
        (14, 202.0),
        (15, 208.0),
        (16, 215.0),
        (17, 221.0),
        (18, 227.0),
        (19, 234.0),
        (20, 241.0),
        (21, 247.0),
        (22, 254.0),
        (23, 262.0)
) AS sample(period_number, actual_value)
ON CONFLICT (series_name, period_number)
DO NOTHING;

INSERT INTO model_policies (
    policy_name,
    minimum_training_size,
    maximum_mape,
    maximum_rmse
)
VALUES (
    'STANDARD_DEMAND_FORECAST',
    5,
    15.0,
    15.0
)
ON CONFLICT (policy_name) DO NOTHING;

-- ------------------------------------------------------------
-- 4. DATA QUALITY VIEW
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW observation_quality_report AS
SELECT
    series_name,
    COUNT(*) AS observation_count,
    COUNT(DISTINCT period_number) AS distinct_periods,
    MIN(period_number) AS first_period,
    MAX(period_number) AS last_period,
    AVG(actual_value) AS average_value,
    MIN(actual_value) AS minimum_value,
    MAX(actual_value) AS maximum_value,
    STDDEV_POP(actual_value) AS population_stddev
FROM historical_observations
GROUP BY series_name;

-- ------------------------------------------------------------
-- 5. REGRESSION TRAINING FUNCTION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION train_linear_forecast(
    p_series_name VARCHAR,
    p_test_size INTEGER DEFAULT 4,
    p_policy_name VARCHAR DEFAULT 'STANDARD_DEMAND_FORECAST'
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_training_count INTEGER;
    v_test_count INTEGER;
    v_start_period INTEGER;
    v_end_period INTEGER;

    v_intercept NUMERIC;
    v_slope NUMERIC;
    v_residual_std NUMERIC;

    v_mae NUMERIC;
    v_rmse NUMERIC;
    v_mape NUMERIC;

    v_maximum_mape NUMERIC;
    v_maximum_rmse NUMERIC;
    v_minimum_training INTEGER;

    v_status VARCHAR(20);
    v_run_id BIGINT;
BEGIN
    IF p_series_name IS NULL OR
       LENGTH(TRIM(p_series_name)) = 0 THEN
        RAISE EXCEPTION 'Series name is required.';
    END IF;

    IF p_test_size <= 0 THEN
        RAISE EXCEPTION 'Test size must be positive.';
    END IF;

    SELECT
        minimum_training_size,
        maximum_mape,
        maximum_rmse
    INTO
        v_minimum_training,
        v_maximum_mape,
        v_maximum_rmse
    FROM model_policies
    WHERE policy_name = p_policy_name
      AND active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active model policy not found.';
    END IF;

    SELECT COUNT(*)
    INTO v_test_count
    FROM historical_observations
    WHERE series_name = p_series_name;

    IF v_test_count < v_minimum_training + p_test_size THEN
        RAISE EXCEPTION
            'Insufficient data: available %, minimum training %, test %',
            v_test_count,
            v_minimum_training,
            p_test_size;
    END IF;

    -- Reserve the latest observations for out-of-sample testing.
    WITH ranked AS (
        SELECT
            period_number,
            actual_value,
            ROW_NUMBER() OVER (
                ORDER BY period_number DESC
            ) AS reverse_rank
        FROM historical_observations
        WHERE series_name = p_series_name
    )
    SELECT
        COUNT(*),
        MIN(period_number),
        MAX(period_number),
        REGR_INTERCEPT(actual_value, period_number),
        REGR_SLOPE(actual_value, period_number),
        SQRT(
            SUM(
                POWER(
                    actual_value -
                    (
                        REGR_INTERCEPT(actual_value, period_number)
                        OVER ()
                        +
                        REGR_SLOPE(actual_value, period_number)
                        OVER () * period_number
                    ),
                    2
                )
            ) / GREATEST(COUNT(*) - 2, 1)
        )
    INTO
        v_training_count,
        v_start_period,
        v_end_period,
        v_intercept,
        v_slope,
        v_residual_std
    FROM ranked
    WHERE reverse_rank > p_test_size;

    IF v_slope IS NULL OR v_intercept IS NULL THEN
        RAISE EXCEPTION 'Regression training failed.';
    END IF;

    -- Evaluate predictions on observations excluded from training.
    WITH ranked AS (
        SELECT
            period_number,
            actual_value,
            ROW_NUMBER() OVER (
                ORDER BY period_number DESC
            ) AS reverse_rank
        FROM historical_observations
        WHERE series_name = p_series_name
    ),
    errors AS (
        SELECT
            actual_value,
            GREATEST(
                0,
                v_intercept + v_slope * period_number
            ) AS predicted
        FROM ranked
        WHERE reverse_rank <= p_test_size
    )
    SELECT
        AVG(ABS(actual_value - predicted)),
        SQRT(AVG(POWER(actual_value - predicted, 2))),
        AVG(
            CASE
                WHEN actual_value <> 0
                THEN ABS(actual_value - predicted) /
                     ABS(actual_value) * 100
                ELSE NULL
            END
        )
    INTO
        v_mae,
        v_rmse,
        v_mape
    FROM errors;

    v_status := CASE
        WHEN v_training_count >= v_minimum_training
         AND v_mae IS NOT NULL
         AND v_rmse <= v_maximum_rmse
         AND v_mape IS NOT NULL
         AND v_mape <= v_maximum_mape
        THEN 'APPROVED'
        ELSE 'REJECTED'
    END;

    INSERT INTO model_runs (
        series_name,
        algorithm,
        model_version,
        training_observations,
        training_start_period,
        training_end_period,
        intercept,
        slope,
        residual_std,
        mae,
        rmse,
        mape,
        model_status
    )
    VALUES (
        p_series_name,
        'ORDINARY_LEAST_SQUARES',
        '1.0',
        v_training_count,
        v_start_period,
        v_end_period,
        v_intercept,
        v_slope,
        v_residual_std,
        v_mae,
        v_rmse,
        v_mape,
        v_status
    )
    RETURNING model_run_id INTO v_run_id;

    -- Persist holdout predictions separately from future predictions.
    INSERT INTO forecast_results (
        model_run_id,
        period_number,
        predicted_value,
        lower_bound,
        upper_bound,
        forecast_type
    )
    SELECT
        v_run_id,
        period_number,
        GREATEST(0, v_intercept + v_slope * period_number),
        GREATEST(
            0,
            v_intercept + v_slope * period_number
            - 1.96 * v_residual_std
        ),
        GREATEST(
            0,
            v_intercept + v_slope * period_number
            + 1.96 * v_residual_std
        ),
        'VALIDATION'
    FROM historical_observations
    WHERE series_name = p_series_name
      AND period_number > v_end_period;

    RETURN v_run_id;
END;
$$;

-- ------------------------------------------------------------
-- 6. FUTURE FORECAST PROCEDURE
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE generate_future_forecasts(
    p_model_run_id BIGINT,
    p_horizon INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_intercept NUMERIC;
    v_slope NUMERIC;
    v_residual_std NUMERIC;
    v_end_period INTEGER;
    v_series_name VARCHAR(100);
    v_status VARCHAR(20);
BEGIN
    IF p_horizon < 1 OR p_horizon > 120 THEN
        RAISE EXCEPTION 'Forecast horizon must be between 1 and 120.';
    END IF;

    SELECT
        intercept,
        slope,
        residual_std,
        training_end_period,
        series_name,
        model_status
    INTO
        v_intercept,
        v_slope,
        v_residual_std,
        v_end_period,
        v_series_name,
        v_status
    FROM model_runs
    WHERE model_run_id = p_model_run_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Model run not found.';
    END IF;

    IF v_status <> 'APPROVED' THEN
        RAISE EXCEPTION 'Model has not passed deployment policy.';
    END IF;

    -- Prevent future predictions from overlapping existing periods.
    SELECT COALESCE(MAX(period_number), v_end_period)
    INTO v_end_period
    FROM historical_observations
    WHERE series_name = v_series_name;

    INSERT INTO forecast_results (
        model_run_id,
        period_number,
        predicted_value,
        lower_bound,
        upper_bound,
        forecast_type
    )
    SELECT
        p_model_run_id,
        generated.period_number,
        GREATEST(
            0,
            v_intercept + v_slope * generated.period_number
        ),
        GREATEST(
            0,
            v_intercept + v_slope * generated.period_number
            - 1.96 * v_residual_std
        ),
        GREATEST(
            0,
            v_intercept + v_slope * generated.period_number
            + 1.96 * v_residual_std
        ),
        'FUTURE'
    FROM generate_series(
        v_end_period + 1,
        v_end_period + p_horizon
    ) AS generated(period_number)
    ON CONFLICT (model_run_id, period_number)
    DO NOTHING;
END;
$$;

-- ------------------------------------------------------------
-- 7. TRAIN AND EVALUATE
-- ------------------------------------------------------------

SAVEPOINT before_model_training;

DO $$
DECLARE
    v_run_id BIGINT;
BEGIN
    v_run_id := train_linear_forecast(
        'MONTHLY_PRODUCT_DEMAND',
        4,
        'STANDARD_DEMAND_FORECAST'
    );

    RAISE NOTICE 'Created model run: %', v_run_id;

    CALL generate_future_forecasts(v_run_id, 6);

EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Forecast workflow failed: %', SQLERRM;
        RAISE;
END;
$$;

RELEASE SAVEPOINT before_model_training;

-- ------------------------------------------------------------
-- 8. MODEL EVALUATION REPORT
-- ------------------------------------------------------------

SELECT
    model_run_id,
    series_name,
    algorithm,
    model_version,
    training_observations,
    intercept,
    slope,
    mae,
    rmse,
    mape,
    model_status,
    created_at
FROM model_runs
ORDER BY model_run_id DESC;

-- ------------------------------------------------------------
-- 9. FORECAST RETRIEVAL
-- ------------------------------------------------------------

SELECT
    f.forecast_id,
    m.series_name,
    f.period_number,
    f.forecast_type,
    f.predicted_value,
    f.lower_bound,
    f.upper_bound
FROM forecast_results f
JOIN model_runs m
    ON m.model_run_id = f.model_run_id
ORDER BY f.model_run_id, f.period_number;

-- ------------------------------------------------------------
-- 10. ACTUAL VS PREDICTED COMPARISON
-- ------------------------------------------------------------

SELECT
    h.series_name,
    h.period_number,
    h.actual_value,
    f.predicted_value,
    h.actual_value - f.predicted_value AS prediction_error,
    ABS(h.actual_value - f.predicted_value) AS absolute_error
FROM forecast_results f
JOIN model_runs m
    ON m.model_run_id = f.model_run_id
JOIN historical_observations h
    ON h.series_name = m.series_name
   AND h.period_number = f.period_number
WHERE f.forecast_type = 'VALIDATION'
ORDER BY h.period_number;

-- ------------------------------------------------------------
-- 11. AGGREGATED FORECAST REPORT
-- ------------------------------------------------------------

SELECT
    m.series_name,
    m.model_run_id,
    COUNT(f.forecast_id) AS forecast_count,
    AVG(f.predicted_value) AS average_forecast,
    MIN(f.predicted_value) AS minimum_forecast,
    MAX(f.predicted_value) AS maximum_forecast,
    SUM(f.predicted_value) AS total_forecast
FROM model_runs m
JOIN forecast_results f
    ON f.model_run_id = m.model_run_id
WHERE f.forecast_type = 'FUTURE'
GROUP BY m.series_name, m.model_run_id;

-- ------------------------------------------------------------
-- 12. MODEL ELIGIBILITY REPORT
-- ------------------------------------------------------------

SELECT
    m.model_run_id,
    m.series_name,
    m.model_status,
    p.policy_name,
    m.training_observations,
    m.mape,
    m.rmse,
    CASE
        WHEN m.model_status = 'APPROVED'
         AND m.training_observations >= p.minimum_training_size
         AND m.mape <= p.maximum_mape
         AND m.rmse <= p.maximum_rmse
        THEN TRUE
        ELSE FALSE
    END AS deployment_eligible
FROM model_runs m
CROSS JOIN model_policies p
WHERE p.active = TRUE
ORDER BY m.model_run_id;

-- ------------------------------------------------------------
-- 13. INPUT VALIDATION EXAMPLE
-- ------------------------------------------------------------

DO $$
BEGIN
    BEGIN
        INSERT INTO historical_observations (
            series_name,
            period_number,
            observation_date,
            actual_value
        )
        VALUES (
            'INVALID_TEST',
            -1,
            DATE '2026-01-01',
            100
        );
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Negative period correctly rejected.';
    END;

    BEGIN
        INSERT INTO historical_observations (
            series_name,
            period_number,
            observation_date,
            actual_value
        )
        VALUES (
            'INVALID_TEST',
            0,
            DATE '2026-01-01',
            -100
        );
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'Negative actual value correctly rejected.';
    END;
END;
$$;

COMMIT;
