/*
============================================================
CUSTOMER CHURN AND BUSINESS OUTCOME PREDICTION
PostgreSQL Implementation

Model: Logistic Regression
Model Version: 1.0.0
Classification: Binary Classification

Output:
    0 = RETAIN
    1 = CHURN

No external extensions required.
============================================================
*/

CREATE SCHEMA IF NOT EXISTS customer_analytics;

-- ---------------------------------------------------------
-- 1. Customer input table
-- ---------------------------------------------------------

CREATE TABLE IF NOT EXISTS customer_analytics.customers (
    customer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    tenure_months INTEGER NOT NULL
        CHECK (tenure_months BETWEEN 0 AND 600),

    monthly_charge NUMERIC(12, 2) NOT NULL
        CHECK (
            monthly_charge >= 0
            AND monthly_charge <= 1000000
        ),

    support_tickets INTEGER NOT NULL
        CHECK (support_tickets BETWEEN 0 AND 10000),

    late_payments INTEGER NOT NULL
        CHECK (late_payments BETWEEN 0 AND 10000),

    usage_decline DOUBLE PRECISION NOT NULL
        CHECK (
            usage_decline >= 0
            AND usage_decline <= 1
        ),

    month_to_month SMALLINT NOT NULL
        CHECK (month_to_month IN (0, 1)),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ---------------------------------------------------------
-- 2. Prediction results table
-- ---------------------------------------------------------

CREATE TABLE IF NOT EXISTS customer_analytics.predictions (
    prediction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    customer_id BIGINT NOT NULL
        REFERENCES customer_analytics.customers(customer_id)
        ON DELETE CASCADE,

    model_version VARCHAR(20) NOT NULL,

    churn_probability DOUBLE PRECISION NOT NULL
        CHECK (churn_probability BETWEEN 0 AND 1),

    prediction SMALLINT NOT NULL
        CHECK (prediction IN (0, 1)),

    risk_level VARCHAR(10) NOT NULL
        CHECK (risk_level IN ('LOW', 'MEDIUM', 'HIGH')),

    recommendation TEXT NOT NULL,

    predicted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_predictions_customer
ON customer_analytics.predictions(customer_id);

CREATE INDEX IF NOT EXISTS idx_predictions_risk
ON customer_analytics.predictions(risk_level);

CREATE INDEX IF NOT EXISTS idx_predictions_date
ON customer_analytics.predictions(predicted_at DESC);

-- ---------------------------------------------------------
-- 3. Logistic regression prediction function
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION customer_analytics.predict_churn(
    p_tenure_months INTEGER,
    p_monthly_charge NUMERIC,
    p_support_tickets INTEGER,
    p_late_payments INTEGER,
    p_usage_decline DOUBLE PRECISION,
    p_month_to_month SMALLINT
)
RETURNS TABLE (
    model_version TEXT,
    churn_probability DOUBLE PRECISION,
    churn_probability_percentage DOUBLE PRECISION,
    prediction INTEGER,
    prediction_label TEXT,
    risk_level TEXT,
    business_recommendation TEXT
)
LANGUAGE plpgsql
IMMUTABLE
STRICT
PARALLEL SAFE
AS $function$

DECLARE
    v_logit DOUBLE PRECISION;
    v_probability DOUBLE PRECISION;
    v_prediction INTEGER;
    v_risk_level TEXT;
    v_recommendation TEXT;

BEGIN

    -- Input validation

    IF p_tenure_months < 0 OR p_tenure_months > 600 THEN
        RAISE EXCEPTION
            'tenure_months must be between 0 and 600.';
    END IF;

    IF p_monthly_charge < 0 OR p_monthly_charge > 1000000 THEN
        RAISE EXCEPTION
            'monthly_charge must be between 0 and 1000000.';
    END IF;

    IF p_support_tickets < 0 OR p_support_tickets > 10000 THEN
        RAISE EXCEPTION
            'support_tickets must be between 0 and 10000.';
    END IF;

    IF p_late_payments < 0 OR p_late_payments > 10000 THEN
        RAISE EXCEPTION
            'late_payments must be between 0 and 10000.';
    END IF;

    IF p_usage_decline < 0 OR p_usage_decline > 1
       OR p_usage_decline IN (
           'NaN'::DOUBLE PRECISION,
           'Infinity'::DOUBLE PRECISION,
           '-Infinity'::DOUBLE PRECISION
       ) THEN
        RAISE EXCEPTION
            'usage_decline must be finite and between 0 and 1.';
    END IF;

    IF p_month_to_month NOT IN (0, 1) THEN
        RAISE EXCEPTION
            'month_to_month must be 0 or 1.';
    END IF;

    -- Logistic regression equation

    v_logit :=
        -2.4
        + (-0.035 * p_tenure_months)
        + (0.045 * p_monthly_charge::DOUBLE PRECISION)
        + (0.42 * p_support_tickets)
        + (0.65 * p_late_payments)
        + (1.10 * p_usage_decline)
        + (0.90 * p_month_to_month);

    -- Numerically stable sigmoid calculation

    IF v_logit >= 0 THEN
        v_probability :=
            1.0 / (1.0 + EXP(-v_logit));
    ELSE
        v_probability :=
            EXP(v_logit) / (1.0 + EXP(v_logit));
    END IF;

    -- Classification threshold

    v_prediction :=
        CASE
            WHEN v_probability >= 0.50 THEN 1
            ELSE 0
        END;

    -- Business risk segmentation

    IF v_probability >= 0.75 THEN

        v_risk_level := 'HIGH';

        v_recommendation :=
            'Immediate retention intervention. '
            || 'Contact customer and investigate service issues.';

    ELSIF v_probability >= 0.50 THEN

        v_risk_level := 'MEDIUM';

        v_recommendation :=
            'Launch a proactive retention campaign and '
            || 'review pricing and customer experience.';

    ELSE

        v_risk_level := 'LOW';

        v_recommendation :=
            'Maintain engagement and monitor customer activity.';

    END IF;

    RETURN QUERY
    SELECT
        '1.0.0'::TEXT,
        v_probability,
        ROUND((v_probability * 100)::NUMERIC, 2)::DOUBLE PRECISION,
        v_prediction,
        CASE
            WHEN v_prediction = 1 THEN 'CHURN'
            ELSE 'RETAIN'
        END::TEXT,
        v_risk_level,
        v_recommendation;

END;

$function$;

-- ---------------------------------------------------------
-- 4. Prediction storage procedure
-- ---------------------------------------------------------

CREATE OR REPLACE PROCEDURE customer_analytics.evaluate_customer(
    p_customer_id BIGINT
)
LANGUAGE plpgsql
AS $procedure$

DECLARE
    v_customer customer_analytics.customers%ROWTYPE;
    v_result RECORD;

BEGIN

    SELECT *
    INTO v_customer
    FROM customer_analytics.customers
    WHERE customer_id = p_customer_id
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Customer ID % does not exist.',
            p_customer_id;
    END IF;

    SELECT *
    INTO STRICT v_result
    FROM customer_analytics.predict_churn(
        v_customer.tenure_months,
        v_customer.monthly_charge,
        v_customer.support_tickets,
        v_customer.late_payments,
        v_customer.usage_decline,
        v_customer.month_to_month
    );

    INSERT INTO customer_analytics.predictions (
        customer_id,
        model_version,
        churn_probability,
        prediction,
        risk_level,
        recommendation
    )
    VALUES (
        p_customer_id,
        v_result.model_version,
        v_result.churn_probability,
        v_result.prediction,
        v_result.risk_level,
        v_result.business_recommendation
    );

END;

$procedure$;

-- ---------------------------------------------------------
-- 5. Example customer
-- ---------------------------------------------------------

INSERT INTO customer_analytics.customers (
    tenure_months,
    monthly_charge,
    support_tickets,
    late_payments,
    usage_decline,
    month_to_month
)
VALUES (
    8,
    85.00,
    4,
    2,
    0.8,
    1
);

-- ---------------------------------------------------------
-- 6. Execute prediction
-- ---------------------------------------------------------

SELECT *
FROM customer_analytics.predict_churn(
    8,
    85.00,
    4,
    2,
    0.8,
    1
);

-- ---------------------------------------------------------
-- 7. Persist prediction for customer ID 1
-- ---------------------------------------------------------

CALL customer_analytics.evaluate_customer(1);

-- ---------------------------------------------------------
-- 8. Business intelligence reporting
-- ---------------------------------------------------------

SELECT
    risk_level,
    COUNT(*) AS customer_count,
    ROUND(
        AVG(churn_probability)::NUMERIC * 100,
        2
    ) AS average_churn_probability_percentage
FROM customer_analytics.predictions
GROUP BY risk_level
ORDER BY
    CASE risk_level
        WHEN 'HIGH' THEN 1
        WHEN 'MEDIUM' THEN 2
        ELSE 3
    END;

-- ---------------------------------------------------------
-- 9. High-risk customer identification
-- ---------------------------------------------------------

SELECT
    c.customer_id,
    c.tenure_months,
    c.monthly_charge,
    p.churn_probability,
    p.risk_level,
    p.recommendation,
    p.predicted_at
FROM customer_analytics.customers AS c
JOIN customer_analytics.predictions AS p
    ON c.customer_id = p.customer_id
WHERE p.risk_level = 'HIGH'
ORDER BY
    p.churn_probability DESC,
    p.predicted_at DESC;

-- ---------------------------------------------------------
-- 10. Model performance monitoring
-- ---------------------------------------------------------

SELECT
    model_version,
    COUNT(*) AS total_predictions,
    ROUND(
        AVG(churn_probability)::NUMERIC * 100,
        2
    ) AS average_predicted_churn_percentage,
    COUNT(*) FILTER (
        WHERE prediction = 1
    ) AS predicted_churn_customers,
    COUNT(*) FILTER (
        WHERE prediction = 0
    ) AS predicted_retained_customers
FROM customer_analytics.predictions
GROUP BY model_version;
