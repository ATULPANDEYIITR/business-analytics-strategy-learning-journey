/*
 * PREDICTIVE BUSINESS REGRESSION MODEL
 * PostgreSQL 14+
 *
 * Business objective:
 * Predict revenue from marketing expenditure using
 * Ordinary Least Squares linear regression.
 *
 * No external extensions required.
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS business_analytics;

CREATE TABLE IF NOT EXISTS business_analytics.business_observations (
    observation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    marketing_spend NUMERIC(18, 4) NOT NULL,
    revenue NUMERIC(18, 4) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_marketing_spend
        CHECK (marketing_spend >= 0),

    CONSTRAINT nonnegative_revenue
        CHECK (revenue >= 0)
);

CREATE INDEX IF NOT EXISTS idx_business_observations_spend
ON business_analytics.business_observations(marketing_spend);

CREATE TABLE IF NOT EXISTS business_analytics.regression_results (
    model_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    intercept NUMERIC(24, 8) NOT NULL,
    slope NUMERIC(24, 12) NOT NULL,
    r_squared NUMERIC(18, 12) NOT NULL,
    rmse NUMERIC(24, 8) NOT NULL,
    mae NUMERIC(24, 8) NOT NULL,
    observations INTEGER NOT NULL,
    trained_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_r_squared
        CHECK (r_squared BETWEEN 0 AND 1),

    CONSTRAINT valid_observations
        CHECK (observations >= 3)
);

CREATE OR REPLACE FUNCTION business_analytics.train_regression()
RETURNS TABLE (
    trained_intercept NUMERIC,
    trained_slope NUMERIC,
    model_r_squared NUMERIC,
    model_rmse NUMERIC,
    model_mae NUMERIC,
    training_observations INTEGER
)
LANGUAGE plpgsql
AS $function$
DECLARE
    v_count INTEGER;
    v_mean_x NUMERIC;
    v_mean_y NUMERIC;
    v_variance_x NUMERIC;
    v_variance_y NUMERIC;
    v_covariance NUMERIC;
    v_intercept NUMERIC;
    v_slope NUMERIC;
    v_sse NUMERIC;
    v_r_squared NUMERIC;
    v_rmse NUMERIC;
    v_mae NUMERIC;
BEGIN
    SELECT
        COUNT(*)::INTEGER,
        AVG(marketing_spend),
        AVG(revenue),
        SUM(POWER(marketing_spend - avg_x.mean_x, 2)),
        SUM(
            (marketing_spend - avg_x.mean_x) *
            (revenue - avg_y.mean_y)
        ),
        SUM(POWER(revenue - avg_y.mean_y, 2))
    INTO
        v_count,
        v_mean_x,
        v_mean_y,
        v_variance_x,
        v_covariance,
        v_variance_y
    FROM business_analytics.business_observations
    CROSS JOIN (
        SELECT AVG(marketing_spend) AS mean_x
        FROM business_analytics.business_observations
    ) avg_x
    CROSS JOIN (
        SELECT AVG(revenue) AS mean_y
        FROM business_analytics.business_observations
    ) avg_y;

    IF v_count < 3 THEN
        RAISE EXCEPTION
            'At least three observations are required. Found %.',
            v_count;
    END IF;

    IF v_variance_x IS NULL OR v_variance_x <= 0 THEN
        RAISE EXCEPTION
            'Marketing expenditure must have variation.';
    END IF;

    v_slope := v_covariance / v_variance_x;
    v_intercept := v_mean_y - v_slope * v_mean_x;

    SELECT
        SUM(
            POWER(
                revenue -
                (v_intercept + v_slope * marketing_spend),
                2
            )
        ),
        AVG(
            ABS(
                revenue -
                (v_intercept + v_slope * marketing_spend)
            )
        )
    INTO v_sse, v_mae
    FROM business_analytics.business_observations;

    v_rmse := SQRT(v_sse / v_count);

    IF v_variance_y > 0 THEN
        v_r_squared := 1 - (v_sse / v_variance_y);
    ELSE
        v_r_squared := 1;
    END IF;

    -- Normalize floating-point style rounding and numerical boundaries.
    v_r_squared := GREATEST(
        0,
        LEAST(1, v_r_squared)
    );

    INSERT INTO business_analytics.regression_results (
        intercept,
        slope,
        r_squared,
        rmse,
        mae,
        observations
    )
    VALUES (
        v_intercept,
        v_slope,
        v_r_squared,
        v_rmse,
        v_mae,
        v_count
    );

    RETURN QUERY
    SELECT
        v_intercept,
        v_slope,
        v_r_squared,
        v_rmse,
        v_mae,
        v_count;
END;
$function$;


CREATE OR REPLACE FUNCTION business_analytics.predict_revenue(
    p_marketing_spend NUMERIC
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $function$
DECLARE
    v_intercept NUMERIC;
    v_slope NUMERIC;
BEGIN
    IF p_marketing_spend IS NULL OR p_marketing_spend < 0 THEN
        RAISE EXCEPTION
            'Marketing spend must be non-null and non-negative.';
    END IF;

    SELECT intercept, slope
    INTO v_intercept, v_slope
    FROM business_analytics.regression_results
    ORDER BY trained_at DESC, model_id DESC
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No trained regression model is available.';
    END IF;

    RETURN v_intercept + v_slope * p_marketing_spend;
END;
$function$;


-- Insert reproducible demonstration data only when the table is empty.
INSERT INTO business_analytics.business_observations (
    marketing_spend,
    revenue
)
SELECT x, y
FROM (
    VALUES
        (1000::NUMERIC, 12000::NUMERIC),
        (2000::NUMERIC, 18000::NUMERIC),
        (3000::NUMERIC, 22000::NUMERIC),
        (4000::NUMERIC, 28000::NUMERIC),
        (5000::NUMERIC, 31000::NUMERIC),
        (6000::NUMERIC, 39000::NUMERIC),
        (7000::NUMERIC, 42000::NUMERIC),
        (8000::NUMERIC, 48000::NUMERIC),
        (9000::NUMERIC, 52000::NUMERIC),
        (10000::NUMERIC, 57000::NUMERIC)
) AS sample(x, y)
WHERE NOT EXISTS (
    SELECT 1
    FROM business_analytics.business_observations
);

COMMIT;


-- Train the model.
SELECT *
FROM business_analytics.train_regression();


-- Predict revenue for a marketing expenditure of 15,000.
SELECT
    15000::NUMERIC AS marketing_spend,
    business_analytics.predict_revenue(15000) AS predicted_revenue;


-- Review historical training results.
SELECT
    model_id,
    intercept,
    slope,
    r_squared,
    rmse,
    mae,
    observations,
    trained_at
FROM business_analytics.regression_results
ORDER BY trained_at DESC, model_id DESC;
