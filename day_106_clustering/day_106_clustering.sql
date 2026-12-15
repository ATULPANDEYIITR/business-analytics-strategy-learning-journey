/*
 * CUSTOMER AND MARKET SEGMENTATION
 * PostgreSQL 14+
 *
 * Implements:
 * 1. Customer data storage
 * 2. Feature normalization
 * 3. K-Means clustering
 * 4. Centroid calculation
 * 5. Customer segment assignment
 * 6. Segment profiling
 * 7. Inertia calculation
 * 8. New customer prediction
 *
 * Run this script inside a dedicated database or schema.
 */

BEGIN;

CREATE SCHEMA IF NOT EXISTS customer_analytics;

SET search_path TO customer_analytics, public;

-- Customer master data.

CREATE TABLE IF NOT EXISTS customers (
    customer_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    annual_income NUMERIC(15, 2) NOT NULL,
    spending_score NUMERIC(8, 2) NOT NULL,
    purchase_frequency NUMERIC(10, 2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_income CHECK (annual_income >= 0),
    CONSTRAINT valid_spending CHECK (
        spending_score BETWEEN 0 AND 100
    ),
    CONSTRAINT nonnegative_frequency CHECK (
        purchase_frequency >= 0
    )
);

-- Model configuration.

CREATE TABLE IF NOT EXISTS segmentation_models (
    model_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_name VARCHAR(150) NOT NULL,
    cluster_count INTEGER NOT NULL CHECK (cluster_count >= 2),
    max_iterations INTEGER NOT NULL DEFAULT 100
        CHECK (max_iterations > 0),
    tolerance DOUBLE PRECISION NOT NULL DEFAULT 0.000001
        CHECK (tolerance > 0),
    random_seed BIGINT NOT NULL DEFAULT 42,
    inertia DOUBLE PRECISION,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Customer cluster assignments.

CREATE TABLE IF NOT EXISTS customer_segments (
    model_id BIGINT NOT NULL
        REFERENCES segmentation_models(model_id) ON DELETE CASCADE,
    customer_id BIGINT NOT NULL
        REFERENCES customers(customer_id) ON DELETE CASCADE,
    cluster_id INTEGER NOT NULL CHECK (cluster_id >= 0),

    PRIMARY KEY (model_id, customer_id)
);

-- Cluster centroids in normalized feature space.

CREATE TABLE IF NOT EXISTS cluster_centroids (
    model_id BIGINT NOT NULL
        REFERENCES segmentation_models(model_id) ON DELETE CASCADE,
    cluster_id INTEGER NOT NULL,
    income_centroid DOUBLE PRECISION NOT NULL,
    spending_centroid DOUBLE PRECISION NOT NULL,
    frequency_centroid DOUBLE PRECISION NOT NULL,

    PRIMARY KEY (model_id, cluster_id)
);

CREATE INDEX IF NOT EXISTS idx_customer_segments_cluster
ON customer_segments(model_id, cluster_id);

CREATE INDEX IF NOT EXISTS idx_customer_income
ON customers(annual_income);

-- Insert reproducible demonstration data.

INSERT INTO customers (
    annual_income,
    spending_score,
    purchase_frequency
)
SELECT *
FROM (
    VALUES
        (25000, 20, 2),
        (28000, 25, 3),
        (32000, 30, 3),
        (90000, 90, 15),
        (95000, 85, 14),
        (85000, 95, 16),
        (55000, 50, 7),
        (60000, 55, 8),
        (58000, 45, 6)
) AS sample(income, spending, frequency)
WHERE NOT EXISTS (
    SELECT 1 FROM customers
);

-- Function: Fit K-Means model.

CREATE OR REPLACE FUNCTION fit_customer_segments(
    p_model_name VARCHAR DEFAULT 'Customer Segmentation',
    p_k INTEGER DEFAULT 3,
    p_max_iterations INTEGER DEFAULT 100,
    p_tolerance DOUBLE PRECISION DEFAULT 0.000001,
    p_seed BIGINT DEFAULT 42
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_model_id BIGINT;
    v_count INTEGER;
    v_iteration INTEGER;
    v_changed INTEGER;
    v_movement DOUBLE PRECISION;
    v_income_mean DOUBLE PRECISION;
    v_spending_mean DOUBLE PRECISION;
    v_frequency_mean DOUBLE PRECISION;
    v_income_std DOUBLE PRECISION;
    v_spending_std DOUBLE PRECISION;
    v_frequency_std DOUBLE PRECISION;
    v_customer_id BIGINT;
    v_cluster INTEGER;
    v_best_cluster INTEGER;
    v_distance DOUBLE PRECISION;
    v_min_distance DOUBLE PRECISION;
    v_old RECORD;
    v_centroid RECORD;
    v_row RECORD;
    v_empty INTEGER;
    v_farthest_id BIGINT;
    v_max_distance DOUBLE PRECISION;
    v_total_inertia DOUBLE PRECISION := 0;
BEGIN
    IF p_k < 2 OR p_max_iterations < 1 OR p_tolerance <= 0 THEN
        RAISE EXCEPTION 'Invalid K-Means configuration.';
    END IF;

    SELECT COUNT(*) INTO v_count FROM customers;

    IF v_count < p_k THEN
        RAISE EXCEPTION
            'Customer count (%) must be at least cluster count (%).',
            v_count, p_k;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM customers
        WHERE annual_income < 0
           OR spending_score NOT BETWEEN 0 AND 100
           OR purchase_frequency < 0
    ) THEN
        RAISE EXCEPTION 'Invalid customer features detected.';
    END IF;

    -- Feature means and population standard deviations.

    SELECT
        AVG(annual_income),
        AVG(spending_score),
        AVG(purchase_frequency),
        COALESCE(STDDEV_POP(annual_income), 0),
        COALESCE(STDDEV_POP(spending_score), 0),
        COALESCE(STDDEV_POP(purchase_frequency), 0)
    INTO
        v_income_mean,
        v_spending_mean,
        v_frequency_mean,
        v_income_std,
        v_spending_std,
        v_frequency_std
    FROM customers;

    v_income_std := NULLIF(v_income_std, 0);
    v_spending_std := NULLIF(v_spending_std, 0);
    v_frequency_std := NULLIF(v_frequency_std, 0);

    -- Constant features are normalized using scale 1.

    v_income_std := COALESCE(v_income_std, 1);
    v_spending_std := COALESCE(v_spending_std, 1);
    v_frequency_std := COALESCE(v_frequency_std, 1);

    INSERT INTO segmentation_models (
        model_name,
        cluster_count,
        max_iterations,
        tolerance,
        random_seed
    )
    VALUES (
        p_model_name,
        p_k,
        p_max_iterations,
        p_tolerance,
        p_seed
    )
    RETURNING model_id INTO v_model_id;

    CREATE TEMP TABLE IF NOT EXISTS normalized_customers (
        customer_id BIGINT PRIMARY KEY,
        x DOUBLE PRECISION,
        y DOUBLE PRECISION,
        z DOUBLE PRECISION,
        cluster_id INTEGER
    ) ON COMMIT DROP;

    TRUNCATE normalized_customers;

    INSERT INTO normalized_customers (
        customer_id,
        x,
        y,
        z
    )
    SELECT
        customer_id,
        (annual_income::DOUBLE PRECISION - v_income_mean)
            / v_income_std,
        (spending_score::DOUBLE PRECISION - v_spending_mean)
            / v_spending_std,
        (purchase_frequency::DOUBLE PRECISION - v_frequency_mean)
            / v_frequency_std
    FROM customers;

    CREATE TEMP TABLE IF NOT EXISTS working_centroids (
        cluster_id INTEGER PRIMARY KEY,
        x DOUBLE PRECISION,
        y DOUBLE PRECISION,
        z DOUBLE PRECISION
    ) ON COMMIT DROP;

    TRUNCATE working_centroids;

    -- Deterministic initial centroids using customer ID ordering.
    -- Subsequent assignments use nearest-centroid distance.

    INSERT INTO working_centroids (
        cluster_id,
        x,
        y,
        z
    )
    SELECT
        ROW_NUMBER() OVER (ORDER BY customer_id) - 1,
        x,
        y,
        z
    FROM (
        SELECT
            customer_id,
            x,
            y,
            z,
            ROW_NUMBER() OVER (
                ORDER BY customer_id
            ) AS position
        FROM normalized_customers
    ) selected
    WHERE position <= p_k;

    FOR v_iteration IN 1..p_max_iterations LOOP
        v_changed := 0;

        -- Assign each customer to its nearest centroid.

        FOR v_row IN
            SELECT customer_id, x, y, z
            FROM normalized_customers
            ORDER BY customer_id
        LOOP
            v_best_cluster := NULL;
            v_min_distance := 'Infinity'::DOUBLE PRECISION;

            FOR v_centroid IN
                SELECT *
                FROM working_centroids
                ORDER BY cluster_id
            LOOP
                v_distance :=
                    POWER(v_row.x - v_centroid.x, 2) +
                    POWER(v_row.y - v_centroid.y, 2) +
                    POWER(v_row.z - v_centroid.z, 2);

                IF v_distance < v_min_distance THEN
                    v_min_distance := v_distance;
                    v_best_cluster := v_centroid.cluster_id;
                END IF;
            END LOOP;

            IF (
                SELECT cluster_id
                FROM normalized_customers
                WHERE customer_id = v_row.customer_id
            ) IS DISTINCT FROM v_best_cluster THEN
                v_changed := v_changed + 1;
            END IF;

            UPDATE normalized_customers
            SET cluster_id = v_best_cluster
            WHERE customer_id = v_row.customer_id;
        END LOOP;

        -- Recalculate centroids.

        v_movement := 0;

        FOR v_cluster IN 0..p_k - 1 LOOP
            IF NOT EXISTS (
                SELECT 1
                FROM normalized_customers
                WHERE cluster_id = v_cluster
            ) THEN
                -- Recover empty clusters with the most distant point.

                SELECT customer_id
                INTO v_farthest_id
                FROM (
                    SELECT
                        n.customer_id,
                        MIN(
                            POWER(n.x - c.x, 2) +
                            POWER(n.y - c.y, 2) +
                            POWER(n.z - c.z, 2)
                        ) AS distance
                    FROM normalized_customers n
                    CROSS JOIN working_centroids c
                    GROUP BY n.customer_id
                ) distances
                ORDER BY distance DESC, customer_id
                LIMIT 1;

                UPDATE normalized_customers
                SET cluster_id = v_cluster
                WHERE customer_id = v_farthest_id;
            END IF;

            SELECT *
            INTO v_old
            FROM working_centroids
            WHERE cluster_id = v_cluster;

            SELECT
                AVG(x) AS x,
                AVG(y) AS y,
                AVG(z) AS z
            INTO v_row
            FROM normalized_customers
            WHERE cluster_id = v_cluster;

            v_movement := GREATEST(
                v_movement,
                SQRT(
                    POWER(v_old.x - v_row.x, 2) +
                    POWER(v_old.y - v_row.y, 2) +
                    POWER(v_old.z - v_row.z, 2)
                )
            );

            UPDATE working_centroids
            SET
                x = v_row.x,
                y = v_row.y,
                z = v_row.z
            WHERE cluster_id = v_cluster;
        END LOOP;

        EXIT WHEN
            v_changed = 0
            AND v_movement <= p_tolerance;
    END LOOP;

    -- Persist cluster assignments.

    INSERT INTO customer_segments (
        model_id,
        customer_id,
        cluster_id
    )
    SELECT
        v_model_id,
        customer_id,
        cluster_id
    FROM normalized_customers;

    -- Persist centroids.

    INSERT INTO cluster_centroids (
        model_id,
        cluster_id,
        income_centroid,
        spending_centroid,
        frequency_centroid
    )
    SELECT
        v_model_id,
        cluster_id,
        x,
        y,
        z
    FROM working_centroids;

    -- Calculate within-cluster sum of squares.

    SELECT SUM(
        POWER(n.x - c.x, 2) +
        POWER(n.y - c.y, 2) +
        POWER(n.z - c.z, 2)
    )
    INTO v_total_inertia
    FROM normalized_customers n
    JOIN working_centroids c
      ON c.cluster_id = n.cluster_id;

    UPDATE segmentation_models
    SET inertia = v_total_inertia
    WHERE model_id = v_model_id;

    RETURN v_model_id;
END;
$$;

-- Function: Predict the segment for a new customer.

CREATE OR REPLACE FUNCTION predict_customer_segment(
    p_model_id BIGINT,
    p_income NUMERIC,
    p_spending NUMERIC,
    p_frequency NUMERIC
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_cluster INTEGER;
    v_income_mean DOUBLE PRECISION;
    v_spending_mean DOUBLE PRECISION;
    v_frequency_mean DOUBLE PRECISION;
    v_income_std DOUBLE PRECISION;
    v_spending_std DOUBLE PRECISION;
    v_frequency_std DOUBLE PRECISION;
    v_x DOUBLE PRECISION;
    v_y DOUBLE PRECISION;
    v_z DOUBLE PRECISION;
BEGIN
    IF p_income IS NULL OR p_spending IS NULL OR p_frequency IS NULL
       OR p_income < 0
       OR p_spending NOT BETWEEN 0 AND 100
       OR p_frequency < 0 THEN
        RAISE EXCEPTION 'Invalid customer prediction features.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM segmentation_models
        WHERE model_id = p_model_id
    ) THEN
        RAISE EXCEPTION 'Model not found.';
    END IF;

    -- Reconstruct the normalization parameters from the
    -- customer population used for the demonstration model.
    -- Production deployments should persist model-specific
    -- normalization parameters separately.

    SELECT
        AVG(annual_income),
        AVG(spending_score),
        AVG(purchase_frequency),
        COALESCE(NULLIF(STDDEV_POP(annual_income), 0), 1),
        COALESCE(NULLIF(STDDEV_POP(spending_score), 0), 1),
        COALESCE(NULLIF(STDDEV_POP(purchase_frequency), 0), 1)
    INTO
        v_income_mean,
        v_spending_mean,
        v_frequency_mean,
        v_income_std,
        v_spending_std,
        v_frequency_std
    FROM customers;

    v_x := (p_income::DOUBLE PRECISION - v_income_mean) / v_income_std;
    v_y := (p_spending::DOUBLE PRECISION - v_spending_mean) / v_spending_std;
    v_z := (p_frequency::DOUBLE PRECISION - v_frequency_mean) / v_frequency_std;

    SELECT cluster_id
    INTO v_cluster
    FROM cluster_centroids
    WHERE model_id = p_model_id
    ORDER BY
        POWER(v_x - income_centroid, 2) +
        POWER(v_y - spending_centroid, 2) +
        POWER(v_z - frequency_centroid, 2)
    LIMIT 1;

    RETURN v_cluster;
END;
$$;

-- Execute clustering.

SELECT fit_customer_segments(
    'Retail Customer Segmentation',
    3,
    100,
    0.000001,
    42
) AS model_id
\gset

-- Display model quality.

SELECT
    model_id,
    model_name,
    cluster_count,
    inertia,
    created_at
FROM segmentation_models
WHERE model_id = :model_id;

-- Segment profiles in original feature units.

SELECT
    s.cluster_id,
    COUNT(*) AS customer_count,
    ROUND(
        COUNT(*) * 100.0 /
        SUM(COUNT(*)) OVER (),
        2
    ) AS customer_percentage,
    ROUND(AVG(c.annual_income), 2) AS average_income,
    ROUND(AVG(c.spending_score), 2) AS average_spending,
    ROUND(AVG(c.purchase_frequency), 2) AS average_frequency
FROM customer_segments s
JOIN customers c
    ON c.customer_id = s.customer_id
WHERE s.model_id = :model_id
GROUP BY s.cluster_id
ORDER BY s.cluster_id;

-- Predict the segment of a new customer.

SELECT predict_customer_segment(
    :model_id,
    62000,
    60,
    9
) AS predicted_cluster;

COMMIT;
