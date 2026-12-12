/*
    FORECASTING MODELS
    PostgreSQL 14+

    Implements:
    1. Simple Moving Average
    2. Weighted Moving Average
    3. Simple Exponential Smoothing
    4. Holt's Linear Trend
    5. Forecast Accuracy Metrics

    Execute this complete script in PostgreSQL.
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS forecasting;

CREATE TABLE IF NOT EXISTS forecasting.observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    series_name VARCHAR(100) NOT NULL,
    period_number INTEGER NOT NULL CHECK (period_number > 0),
    actual_value DOUBLE PRECISION NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_series_name
        CHECK (length(trim(series_name)) > 0),

    CONSTRAINT finite_actual_value
        CHECK (
            actual_value > '-Infinity'::DOUBLE PRECISION
            AND actual_value < 'Infinity'::DOUBLE PRECISION
        ),

    CONSTRAINT unique_series_period
        UNIQUE (series_name, period_number)
);

CREATE TABLE IF NOT EXISTS forecasting.forecasts (
    forecast_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    series_name VARCHAR(100) NOT NULL,
    model_name VARCHAR(50) NOT NULL,
    forecast_period INTEGER NOT NULL CHECK (forecast_period > 0),
    forecast_value DOUBLE PRECISION NOT NULL,
    generated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT finite_forecast_value
        CHECK (
            forecast_value > '-Infinity'::DOUBLE PRECISION
            AND forecast_value < 'Infinity'::DOUBLE PRECISION
        )
);

CREATE INDEX IF NOT EXISTS idx_observations_series_period
ON forecasting.observations(series_name, period_number);

CREATE INDEX IF NOT EXISTS idx_forecasts_series_model
ON forecasting.forecasts(series_name, model_name);


-- Insert example historical observations.

INSERT INTO forecasting.observations (
    series_name,
    period_number,
    actual_value
)
VALUES
    ('SALES', 1, 120),
    ('SALES', 2, 125),
    ('SALES', 3, 130),
    ('SALES', 4, 128),
    ('SALES', 5, 135),
    ('SALES', 6, 140),
    ('SALES', 7, 145),
    ('SALES', 8, 150),
    ('SALES', 9, 148),
    ('SALES', 10, 155)
ON CONFLICT (series_name, period_number)
DO UPDATE SET actual_value = EXCLUDED.actual_value;


-- Simple Moving Average.

CREATE OR REPLACE FUNCTION forecasting.simple_moving_average(
    p_series VARCHAR,
    p_window INTEGER
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_count INTEGER;
    v_result DOUBLE PRECISION;
BEGIN
    IF p_window IS NULL OR p_window < 1 THEN
        RAISE EXCEPTION 'Window must be positive.';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM forecasting.observations
    WHERE series_name = p_series;

    IF v_count < p_window THEN
        RAISE EXCEPTION 'Insufficient observations for SMA.';
    END IF;

    SELECT AVG(actual_value)
    INTO v_result
    FROM (
        SELECT actual_value
        FROM forecasting.observations
        WHERE series_name = p_series
        ORDER BY period_number DESC
        LIMIT p_window
    ) recent;

    RETURN v_result;
END;
$$;


-- Weighted Moving Average.
-- The most recent observation receives the highest weight.

CREATE OR REPLACE FUNCTION forecasting.weighted_moving_average(
    p_series VARCHAR,
    p_window INTEGER
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_count INTEGER;
    v_result DOUBLE PRECISION;
BEGIN
    IF p_window IS NULL OR p_window < 1 THEN
        RAISE EXCEPTION 'Window must be positive.';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM forecasting.observations
    WHERE series_name = p_series;

    IF v_count < p_window THEN
        RAISE EXCEPTION 'Insufficient observations for WMA.';
    END IF;

    WITH recent AS (
        SELECT
            actual_value,
            ROW_NUMBER() OVER (
                ORDER BY period_number DESC
            ) AS weight
        FROM forecasting.observations
        WHERE series_name = p_series
        ORDER BY period_number DESC
        LIMIT p_window
    )
    SELECT
        SUM(actual_value * weight)
        / SUM(weight)
    INTO v_result
    FROM recent;

    RETURN v_result;
END;
$$;


-- Simple Exponential Smoothing.

CREATE OR REPLACE FUNCTION forecasting.simple_exponential_smoothing(
    p_series VARCHAR,
    p_alpha DOUBLE PRECISION,
    p_periods INTEGER
)
RETURNS TABLE (
    forecast_period INTEGER,
    forecast_value DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_level DOUBLE PRECISION;
    v_value DOUBLE PRECISION;
    v_period INTEGER;
BEGIN
    IF p_alpha IS NULL
       OR p_alpha <= 0
       OR p_alpha > 1
       OR p_alpha = 'Infinity'::DOUBLE PRECISION
    THEN
        RAISE EXCEPTION 'Alpha must be in (0, 1].';
    END IF;

    IF p_periods IS NULL OR p_periods < 1 OR p_periods > 10000 THEN
        RAISE EXCEPTION 'Invalid forecast horizon.';
    END IF;

    SELECT actual_value
    INTO v_level
    FROM forecasting.observations
    WHERE series_name = p_series
    ORDER BY period_number
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Series not found.';
    END IF;

    FOR v_value IN
        SELECT actual_value
        FROM forecasting.observations
        WHERE series_name = p_series
        ORDER BY period_number
        OFFSET 1
    LOOP
        v_level :=
            p_alpha * v_value
            + (1 - p_alpha) * v_level;
    END LOOP;

    FOR v_period IN 1..p_periods LOOP
        forecast_period := v_period;
        forecast_value := v_level;

        RETURN NEXT;
    END LOOP;
END;
$$;


-- Holt's Linear Trend Method.

CREATE OR REPLACE FUNCTION forecasting.holt_linear_forecast(
    p_series VARCHAR,
    p_alpha DOUBLE PRECISION,
    p_beta DOUBLE PRECISION,
    p_periods INTEGER
)
RETURNS TABLE (
    forecast_period INTEGER,
    forecast_value DOUBLE PRECISION
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_level DOUBLE PRECISION;
    v_previous_level DOUBLE PRECISION;
    v_trend DOUBLE PRECISION;
    v_value DOUBLE PRECISION;
    v_count INTEGER;
    v_step INTEGER;
BEGIN
    IF p_alpha IS NULL
       OR p_alpha <= 0
       OR p_alpha > 1
       OR p_alpha = 'Infinity'::DOUBLE PRECISION
    THEN
        RAISE EXCEPTION 'Alpha must be in (0, 1].';
    END IF;

    IF p_beta IS NULL
       OR p_beta < 0
       OR p_beta > 1
       OR p_beta = 'Infinity'::DOUBLE PRECISION
    THEN
        RAISE EXCEPTION 'Beta must be in [0, 1].';
    END IF;

    IF p_periods IS NULL OR p_periods < 1 OR p_periods > 10000 THEN
        RAISE EXCEPTION 'Invalid forecast horizon.';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM forecasting.observations
    WHERE series_name = p_series;

    IF v_count < 3 THEN
        RAISE EXCEPTION 'At least three observations are required.';
    END IF;

    SELECT actual_value
    INTO v_level
    FROM forecasting.observations
    WHERE series_name = p_series
    ORDER BY period_number
    LIMIT 1;

    SELECT actual_value - v_level
    INTO v_trend
    FROM forecasting.observations
    WHERE series_name = p_series
    ORDER BY period_number
    OFFSET 1
    LIMIT 1;

    FOR v_value IN
        SELECT actual_value
        FROM forecasting.observations
        WHERE series_name = p_series
        ORDER BY period_number
        OFFSET 2
    LOOP
        v_previous_level := v_level;

        v_level :=
            p_alpha * v_value
            + (1 - p_alpha) * (v_level + v_trend);

        v_trend :=
            p_beta * (v_level - v_previous_level)
            + (1 - p_beta) * v_trend;
    END LOOP;

    FOR v_step IN 1..p_periods LOOP
        forecast_period := v_step;
        forecast_value := v_level + v_step * v_trend;

        IF forecast_value IS NULL
           OR forecast_value = 'Infinity'::DOUBLE PRECISION
           OR forecast_value = '-Infinity'::DOUBLE PRECISION
           OR forecast_value = 'NaN'::DOUBLE PRECISION
        THEN
            RAISE EXCEPTION 'Forecast overflow.';
        END IF;

        RETURN NEXT;
    END LOOP;
END;
$$;


-- Forecast accuracy metrics.

CREATE OR REPLACE FUNCTION forecasting.accuracy_metrics(
    p_actual DOUBLE PRECISION[],
    p_predicted DOUBLE PRECISION[]
)
RETURNS TABLE (
    mae DOUBLE PRECISION,
    mse DOUBLE PRECISION,
    rmse DOUBLE PRECISION,
    mape DOUBLE PRECISION
)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_count INTEGER;
    v_percentage_count INTEGER;
    v_absolute DOUBLE PRECISION;
    v_squared DOUBLE PRECISION;
    v_percentage DOUBLE PRECISION;
BEGIN
    IF p_actual IS NULL
       OR p_predicted IS NULL
       OR cardinality(p_actual) = 0
       OR cardinality(p_actual) <> cardinality(p_predicted)
    THEN
        RAISE EXCEPTION 'Invalid actual or predicted arrays.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_actual || p_predicted) AS x(value)
        WHERE value IS NULL
           OR value = 'NaN'::DOUBLE PRECISION
           OR value = 'Infinity'::DOUBLE PRECISION
           OR value = '-Infinity'::DOUBLE PRECISION
    ) THEN
        RAISE EXCEPTION 'Metric inputs must be finite.';
    END IF;

    SELECT
        AVG(ABS(a - p)),
        AVG(POWER(a - p, 2)),
        AVG(
            CASE
                WHEN a <> 0
                THEN ABS((a - p) / a) * 100
            END
        ),
        COUNT(*),
        COUNT(*) FILTER (WHERE a <> 0)
    INTO
        v_absolute,
        v_squared,
        v_percentage,
        v_count,
        v_percentage_count
    FROM unnest(p_actual, p_predicted) AS values_table(a, p);

    mae := v_absolute;
    mse := v_squared;
    rmse := SQRT(v_squared);

    mape := CASE
        WHEN v_percentage_count = 0 THEN NULL
        ELSE v_percentage
    END;

    RETURN NEXT;
END;
$$;


-- Generate forecasts and store results.

DO $$
DECLARE
    v_series VARCHAR := 'SALES';
    v_periods INTEGER := 3;
    v_window INTEGER := 3;
    v_sma DOUBLE PRECISION;
    v_wma DOUBLE PRECISION;
BEGIN
    v_sma :=
        forecasting.simple_moving_average(v_series, v_window);

    v_wma :=
        forecasting.weighted_moving_average(v_series, v_window);

    INSERT INTO forecasting.forecasts (
        series_name,
        model_name,
        forecast_period,
        forecast_value
    )
    SELECT
        v_series,
        'SMA',
        n,
        v_sma
    FROM generate_series(1, v_periods) AS n;

    INSERT INTO forecasting.forecasts (
        series_name,
        model_name,
        forecast_period,
        forecast_value
    )
    SELECT
        v_series,
        'WMA',
        n,
        v_wma
    FROM generate_series(1, v_periods) AS n;

    INSERT INTO forecasting.forecasts (
        series_name,
        model_name,
        forecast_period,
        forecast_value
    )
    SELECT
        v_series,
        'SES',
        forecast_period,
        forecast_value
    FROM forecasting.simple_exponential_smoothing(
        v_series, 0.3, v_periods
    );

    INSERT INTO forecasting.forecasts (
        series_name,
        model_name,
        forecast_period,
        forecast_value
    )
    SELECT
        v_series,
        'HOLT',
        forecast_period,
        forecast_value
    FROM forecasting.holt_linear_forecast(
        v_series, 0.3, 0.2, v_periods
    );
END;
$$;


-- Display forecasts.

SELECT
    series_name,
    model_name,
    forecast_period,
    ROUND(forecast_value::NUMERIC, 4) AS forecast_value,
    generated_at
FROM forecasting.forecasts
WHERE series_name = 'SALES'
ORDER BY model_name, forecast_period;


-- Display historical observations.

SELECT
    series_name,
    period_number,
    actual_value
FROM forecasting.observations
WHERE series_name = 'SALES'
ORDER BY period_number;

COMMIT;
