/*
=========================================================
CUSTOMER CHURN PREDICTION
PostgreSQL 14+

Algorithm:
Logistic Regression with Batch Gradient Descent.

Features:
1. Tenure months
2. Monthly charges
3. Support tickets
4. Late payments
5. Usage decline percentage

Includes:
- Customer table
- Training dataset
- Model storage
- Training function
- Prediction function
- Risk classification
- Retention recommendations
=========================================================
*/

BEGIN;

-- -------------------------------------------------------
-- 1. Remove previous demonstration objects
-- -------------------------------------------------------

DROP TABLE IF EXISTS churn_predictions CASCADE;
DROP TABLE IF EXISTS churn_model CASCADE;
DROP TABLE IF EXISTS churn_training_data CASCADE;
DROP TABLE IF EXISTS churn_customers CASCADE;

DROP FUNCTION IF EXISTS train_churn_model(INTEGER, DOUBLE PRECISION, DOUBLE PRECISION);
DROP FUNCTION IF EXISTS predict_customer_churn(INTEGER, DOUBLE PRECISION);
DROP FUNCTION IF EXISTS churn_sigmoid(DOUBLE PRECISION);

-- -------------------------------------------------------
-- 2. Customer information
-- -------------------------------------------------------

CREATE TABLE churn_customers (
    customer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    tenure_months INTEGER NOT NULL
        CHECK (tenure_months BETWEEN 0 AND 600),

    monthly_charges NUMERIC(12, 2) NOT NULL
        CHECK (monthly_charges BETWEEN 0 AND 100000),

    support_tickets INTEGER NOT NULL
        CHECK (support_tickets BETWEEN 0 AND 10000),

    late_payments INTEGER NOT NULL
        CHECK (late_payments BETWEEN 0 AND 10000),

    usage_drop_pct NUMERIC(5, 2) NOT NULL
        CHECK (usage_drop_pct BETWEEN 0 AND 100),

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------
-- 3. Training dataset
-- -------------------------------------------------------

CREATE TABLE churn_training_data (
    training_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    tenure_months INTEGER NOT NULL
        CHECK (tenure_months BETWEEN 0 AND 600),

    monthly_charges NUMERIC(12, 2) NOT NULL
        CHECK (monthly_charges BETWEEN 0 AND 100000),

    support_tickets INTEGER NOT NULL
        CHECK (support_tickets BETWEEN 0 AND 10000),

    late_payments INTEGER NOT NULL
        CHECK (late_payments BETWEEN 0 AND 10000),

    usage_drop_pct NUMERIC(5, 2) NOT NULL
        CHECK (usage_drop_pct BETWEEN 0 AND 100),

    churn_label SMALLINT NOT NULL
        CHECK (churn_label IN (0, 1))
);

CREATE INDEX idx_churn_training_label
ON churn_training_data(churn_label);

-- -------------------------------------------------------
-- 4. Model storage
-- -------------------------------------------------------

CREATE TABLE churn_model (
    model_id SMALLINT PRIMARY KEY CHECK (model_id = 1),

    weights DOUBLE PRECISION[] NOT NULL
        CHECK (array_length(weights, 1) = 6),

    training_records INTEGER NOT NULL
        CHECK (training_records >= 2),

    learning_rate DOUBLE PRECISION NOT NULL,

    iterations INTEGER NOT NULL,

    l2 DOUBLE PRECISION NOT NULL,

    trained_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- -------------------------------------------------------
-- 5. Prediction history
-- -------------------------------------------------------

CREATE TABLE churn_predictions (
    prediction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    customer_id BIGINT NOT NULL
        REFERENCES churn_customers(customer_id),

    churn_probability DOUBLE PRECISION NOT NULL
        CHECK (churn_probability BETWEEN 0 AND 1),

    churn_prediction SMALLINT NOT NULL
        CHECK (churn_prediction IN (0, 1)),

    risk_level VARCHAR(10) NOT NULL
        CHECK (risk_level IN ('Low', 'Medium', 'High')),

    recommended_action TEXT NOT NULL,

    predicted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_churn_predictions_customer
ON churn_predictions(customer_id);

CREATE INDEX idx_churn_predictions_risk
ON churn_predictions(risk_level);

-- -------------------------------------------------------
-- 6. Insert training records
-- -------------------------------------------------------

INSERT INTO churn_training_data (
    tenure_months,
    monthly_charges,
    support_tickets,
    late_payments,
    usage_drop_pct,
    churn_label
)
VALUES
(48, 65, 0, 0, 5, 0),
(36, 80, 1, 0, 10, 0),
(60, 55, 0, 0, 5, 0),
(24, 95, 2, 1, 15, 0),
(12, 110, 3, 1, 30, 0),
(6, 150, 5, 3, 65, 1),
(3, 180, 8, 5, 90, 1),
(8, 140, 6, 4, 75, 1),
(4, 160, 7, 4, 85, 1),
(18, 120, 4, 2, 45, 1),
(50, 75, 1, 0, 10, 0),
(30, 90, 2, 1, 20, 0),
(2, 190, 9, 6, 95, 1),
(42, 70, 1, 0, 8, 0),
(10, 130, 5, 3, 60, 1),
(54, 60, 0, 0, 3, 0);

-- -------------------------------------------------------
-- 7. Insert demonstration customers
-- -------------------------------------------------------

INSERT INTO churn_customers (
    tenure_months,
    monthly_charges,
    support_tickets,
    late_payments,
    usage_drop_pct
)
VALUES
(5, 175, 8, 5, 90),
(36, 85, 1, 0, 10),
(15, 125, 4, 2, 50);

-- -------------------------------------------------------
-- 8. Numerically stable sigmoid function
-- -------------------------------------------------------

CREATE FUNCTION churn_sigmoid(x DOUBLE PRECISION)
RETURNS DOUBLE PRECISION
LANGUAGE SQL
IMMUTABLE
STRICT
PARALLEL SAFE
AS $$
    SELECT CASE
        WHEN x >= 0 THEN
            1.0 / (1.0 + EXP(-LEAST(x, 700.0)))
        ELSE
            EXP(GREATEST(x, -700.0)) /
            (1.0 + EXP(GREATEST(x, -700.0)))
    END;
$$;

-- -------------------------------------------------------
-- 9. Train logistic regression
--
-- Weight positions:
-- 1 = Bias
-- 2 = Tenure
-- 3 = Monthly charges
-- 4 = Support tickets
-- 5 = Late payments
-- 6 = Usage decline
-- -------------------------------------------------------

CREATE FUNCTION train_churn_model(
    p_iterations INTEGER DEFAULT 3000,
    p_learning_rate DOUBLE PRECISION DEFAULT 0.15,
    p_l2 DOUBLE PRECISION DEFAULT 0.01
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_weights DOUBLE PRECISION[] :=
        ARRAY[0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

    v_gradients DOUBLE PRECISION[];

    v_record RECORD;

    v_score DOUBLE PRECISION;
    v_probability DOUBLE PRECISION;
    v_error DOUBLE PRECISION;

    v_count INTEGER;
    v_iteration INTEGER;

    v_bias_gradient DOUBLE PRECISION;
BEGIN
    IF p_iterations IS NULL OR p_iterations <= 0 THEN
        RAISE EXCEPTION 'Iterations must be positive.';
    END IF;

    IF p_iterations > 100000 THEN
        RAISE EXCEPTION 'Iteration limit exceeded.';
    END IF;

    IF p_learning_rate IS NULL
       OR p_learning_rate <= 0
       OR p_learning_rate > 1 THEN
        RAISE EXCEPTION 'Learning rate must be between 0 and 1.';
    END IF;

    IF p_l2 IS NULL OR p_l2 < 0 OR p_l2 > 100 THEN
        RAISE EXCEPTION 'Invalid regularization parameter.';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM churn_training_data;

    IF v_count < 2 THEN
        RAISE EXCEPTION 'At least two training records required.';
    END IF;

    IF (
        SELECT COUNT(DISTINCT churn_label)
        FROM churn_training_data
    ) < 2 THEN
        RAISE EXCEPTION 'Both churn classes are required.';
    END IF;

    FOR v_iteration IN 1..p_iterations LOOP

        v_gradients :=
            ARRAY[0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

        v_bias_gradient := 0.0;

        FOR v_record IN
            SELECT
                tenure_months,
                monthly_charges,
                support_tickets,
                late_payments,
                usage_drop_pct,
                churn_label
            FROM churn_training_data
            ORDER BY training_id
        LOOP

            v_score :=
                v_weights[1]
                + v_weights[2] * v_record.tenure_months / 60.0
                + v_weights[3] * v_record.monthly_charges / 200.0
                + v_weights[4] * v_record.support_tickets / 10.0
                + v_weights[5] * v_record.late_payments / 6.0
                + v_weights[6] * v_record.usage_drop_pct / 100.0;

            v_probability := churn_sigmoid(v_score);

            v_error := v_probability - v_record.churn_label;

            v_bias_gradient :=
                v_bias_gradient + v_error;

            v_gradients[2] :=
                v_gradients[2]
                + v_error * v_record.tenure_months / 60.0;

            v_gradients[3] :=
                v_gradients[3]
                + v_error * v_record.monthly_charges / 200.0;

            v_gradients[4] :=
                v_gradients[4]
                + v_error * v_record.support_tickets / 10.0;

            v_gradients[5] :=
                v_gradients[5]
                + v_error * v_record.late_payments / 6.0;

            v_gradients[6] :=
                v_gradients[6]
                + v_error * v_record.usage_drop_pct / 100.0;

        END LOOP;

        -- Update bias.

        v_weights[1] :=
            v_weights[1]
            - p_learning_rate * v_bias_gradient / v_count;

        -- Update feature coefficients.

        FOR i IN 2..6 LOOP

            v_weights[i] :=
                v_weights[i]
                - p_learning_rate * (
                    v_gradients[i] / v_count
                    + p_l2 * v_weights[i]
                );

        END LOOP;

    END LOOP;

    INSERT INTO churn_model (
        model_id,
        weights,
        training_records,
        learning_rate,
        iterations,
        l2,
        trained_at
    )
    VALUES (
        1,
        v_weights,
        v_count,
        p_learning_rate,
        p_iterations,
        p_l2,
        CURRENT_TIMESTAMP
    )
    ON CONFLICT (model_id)
    DO UPDATE SET
        weights = EXCLUDED.weights,
        training_records = EXCLUDED.training_records,
        learning_rate = EXCLUDED.learning_rate,
        iterations = EXCLUDED.iterations,
        l2 = EXCLUDED.l2,
        trained_at = CURRENT_TIMESTAMP;

END;
$$;

-- -------------------------------------------------------
-- 10. Predict churn for a customer
-- -------------------------------------------------------

CREATE FUNCTION predict_customer_churn(
    p_customer_id BIGINT,
    p_threshold DOUBLE PRECISION DEFAULT 0.5
)
RETURNS TABLE (
    customer_id BIGINT,
    churn_probability DOUBLE PRECISION,
    churn_prediction INTEGER,
    risk_level TEXT,
    recommended_action TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_customer RECORD;
    v_weights DOUBLE PRECISION[];
    v_probability DOUBLE PRECISION;
    v_score DOUBLE PRECISION;
BEGIN
    IF p_customer_id IS NULL OR p_customer_id <= 0 THEN
        RAISE EXCEPTION 'Invalid customer ID.';
    END IF;

    IF p_threshold IS NULL
       OR p_threshold <= 0
       OR p_threshold >= 1 THEN
        RAISE EXCEPTION 'Threshold must be between 0 and 1.';
    END IF;

    SELECT *
    INTO v_customer
    FROM churn_customers
    WHERE churn_customers.customer_id = p_customer_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Customer not found.';
    END IF;

    SELECT weights
    INTO v_weights
    FROM churn_model
    WHERE model_id = 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Train the churn model first.';
    END IF;

    v_score :=
        v_weights[1]
        + v_weights[2] * v_customer.tenure_months / 60.0
        + v_weights[3] * v_customer.monthly_charges / 200.0
        + v_weights[4] * v_customer.support_tickets / 10.0
        + v_weights[5] * v_customer.late_payments / 6.0
        + v_weights[6] * v_customer.usage_drop_pct / 100.0;

    v_probability := churn_sigmoid(v_score);

    customer_id := p_customer_id;

    churn_probability := v_probability;

    churn_prediction :=
        CASE
            WHEN v_probability >= p_threshold THEN 1
            ELSE 0
        END;

    risk_level :=
        CASE
            WHEN v_probability >= 0.70 THEN 'High'
            WHEN v_probability >= 0.40 THEN 'Medium'
            ELSE 'Low'
        END;

    recommended_action :=
        CASE
            WHEN v_probability >= 0.70
                THEN 'Immediate retention intervention'
            WHEN v_probability >= 0.40
                THEN 'Targeted retention campaign'
            ELSE 'Continue regular engagement'
        END;

    RETURN NEXT;
END;
$$;

-- -------------------------------------------------------
-- 11. Train the model
-- -------------------------------------------------------

SELECT train_churn_model(
    3000,
    0.15,
    0.01
);

-- -------------------------------------------------------
-- 12. Generate and save predictions
-- -------------------------------------------------------

INSERT INTO churn_predictions (
    customer_id,
    churn_probability,
    churn_prediction,
    risk_level,
    recommended_action
)
SELECT
    p.customer_id,
    p.churn_probability,
    p.churn_prediction::SMALLINT,
    p.risk_level,
    p.recommended_action
FROM churn_customers c
CROSS JOIN LATERAL
    predict_customer_churn(c.customer_id, 0.5) p;

-- -------------------------------------------------------
-- 13. Display customer churn predictions
-- -------------------------------------------------------

SELECT
    c.customer_id,
    c.tenure_months,
    c.monthly_charges,
    c.support_tickets,
    c.late_payments,
    c.usage_drop_pct,
    ROUND(
        (p.churn_probability * 100)::NUMERIC,
        2
    ) AS churn_probability_percentage,
    p.churn_prediction,
    p.risk_level,
    p.recommended_action
FROM churn_customers c
JOIN churn_predictions p
    ON c.customer_id = p.customer_id
ORDER BY p.churn_probability DESC;

-- -------------------------------------------------------
-- 14. High-risk customer identification
-- -------------------------------------------------------

SELECT
    customer_id,
    churn_probability,
    risk_level,
    recommended_action
FROM churn_predictions
WHERE risk_level = 'High'
ORDER BY churn_probability DESC;

-- -------------------------------------------------------
-- 15. Risk distribution
-- -------------------------------------------------------

SELECT
    risk_level,
    COUNT(*) AS customer_count,
    ROUND(
        AVG(churn_probability) * 100,
        2
    ) AS average_churn_probability
FROM churn_predictions
GROUP BY risk_level
ORDER BY
    CASE risk_level
        WHEN 'High' THEN 1
        WHEN 'Medium' THEN 2
        ELSE 3
    END;

-- -------------------------------------------------------
-- 16. Model information
-- -------------------------------------------------------

SELECT
    model_id,
    weights,
    training_records,
    learning_rate,
    iterations,
    l2,
    trained_at
FROM churn_model;

COMMIT;
