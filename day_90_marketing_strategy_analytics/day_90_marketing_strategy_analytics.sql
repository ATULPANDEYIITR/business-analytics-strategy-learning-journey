BEGIN;

CREATE SCHEMA IF NOT EXISTS marketing;

SET search_path TO marketing, public;

-- Campaign channels are controlled through a reference table.
CREATE TABLE IF NOT EXISTS marketing_channels (
    channel_id SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    channel_name VARCHAR(40) NOT NULL UNIQUE
        CHECK (channel_name = LOWER(channel_name))
);

INSERT INTO marketing_channels (channel_name)
VALUES
    ('search'),
    ('social'),
    ('email'),
    ('display'),
    ('affiliate')
ON CONFLICT (channel_name) DO NOTHING;

CREATE TABLE IF NOT EXISTS campaigns (
    campaign_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_code VARCHAR(30) NOT NULL UNIQUE,
    campaign_name VARCHAR(150) NOT NULL,
    channel_id SMALLINT NOT NULL
        REFERENCES marketing_channels(channel_id),
    budget NUMERIC(14,2) NOT NULL CHECK (budget > 0),
    spend NUMERIC(14,2) NOT NULL DEFAULT 0
        CHECK (spend >= 0 AND spend <= budget),
    impressions BIGINT NOT NULL DEFAULT 0 CHECK (impressions >= 0),
    clicks BIGINT NOT NULL DEFAULT 0 CHECK (clicks >= 0),
    conversions BIGINT NOT NULL DEFAULT 0 CHECK (conversions >= 0),
    revenue NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (revenue >= 0),
    campaign_status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (
            campaign_status IN ('active', 'paused', 'completed')
        ),
    start_date DATE NOT NULL,
    end_date DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CHECK (clicks <= impressions),
    CHECK (conversions <= clicks),
    CHECK (end_date IS NULL OR end_date >= start_date)
);

CREATE TABLE IF NOT EXISTS marketing_policies (
    policy_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    policy_name VARCHAR(100) NOT NULL UNIQUE,
    minimum_roas NUMERIC(10,4) NOT NULL DEFAULT 2
        CHECK (minimum_roas >= 0),
    maximum_cpa NUMERIC(14,2) NOT NULL DEFAULT 500
        CHECK (maximum_cpa > 0),
    minimum_conversion_rate NUMERIC(8,6) NOT NULL DEFAULT 0.02
        CHECK (
            minimum_conversion_rate BETWEEN 0 AND 1
        ),
    minimum_impressions BIGINT NOT NULL DEFAULT 1000
        CHECK (minimum_impressions >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS campaign_daily_metrics (
    metric_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_id BIGINT NOT NULL REFERENCES campaigns(campaign_id)
        ON DELETE CASCADE,
    metric_date DATE NOT NULL,
    impressions BIGINT NOT NULL DEFAULT 0 CHECK (impressions >= 0),
    clicks BIGINT NOT NULL DEFAULT 0 CHECK (clicks >= 0),
    conversions BIGINT NOT NULL DEFAULT 0 CHECK (conversions >= 0),
    spend NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (spend >= 0),
    revenue NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (revenue >= 0),
    UNIQUE (campaign_id, metric_date),
    CHECK (clicks <= impressions),
    CHECK (conversions <= clicks)
);

CREATE TABLE IF NOT EXISTS budget_allocations (
    allocation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_id BIGINT NOT NULL REFERENCES campaigns(campaign_id),
    allocated_budget NUMERIC(14,2) NOT NULL
        CHECK (allocated_budget >= 0),
    allocation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    allocation_reason TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS marketing_experiments (
    experiment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    experiment_name VARCHAR(150) NOT NULL,
    campaign_id BIGINT NOT NULL REFERENCES campaigns(campaign_id),
    control_visitors BIGINT NOT NULL CHECK (control_visitors >= 0),
    control_conversions BIGINT NOT NULL CHECK (control_conversions >= 0),
    variant_visitors BIGINT NOT NULL CHECK (variant_visitors >= 0),
    variant_conversions BIGINT NOT NULL CHECK (variant_conversions >= 0),
    experiment_status VARCHAR(20) NOT NULL DEFAULT 'running'
        CHECK (
            experiment_status IN ('running', 'completed', 'cancelled')
        ),
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CHECK (control_conversions <= control_visitors),
    CHECK (variant_conversions <= variant_visitors)
);

CREATE TABLE IF NOT EXISTS marketing_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_id BIGINT NOT NULL REFERENCES campaigns(campaign_id),
    policy_id BIGINT NOT NULL REFERENCES marketing_policies(policy_id),
    decision VARCHAR(30) NOT NULL
        CHECK (
            decision IN (
                'ELIGIBLE_FOR_SCALING',
                'REVIEW_OR_OPTIMIZE'
            )
        ),
    reasons JSONB NOT NULL DEFAULT '[]'::JSONB,
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS campaign_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    campaign_id BIGINT NOT NULL,
    operation VARCHAR(20) NOT NULL,
    old_values JSONB,
    new_values JSONB,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    database_user TEXT NOT NULL DEFAULT CURRENT_USER
);

-- Indexes support date-based analysis and campaign filtering.
CREATE INDEX IF NOT EXISTS idx_campaigns_channel_status
    ON campaigns(channel_id, campaign_status);

CREATE INDEX IF NOT EXISTS idx_campaigns_created
    ON campaigns(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_daily_metrics_campaign_date
    ON campaign_daily_metrics(campaign_id, metric_date DESC);

CREATE INDEX IF NOT EXISTS idx_decisions_campaign_evaluated
    ON marketing_decisions(campaign_id, evaluated_at DESC);

CREATE INDEX IF NOT EXISTS idx_experiments_status
    ON marketing_experiments(experiment_status);

-- Maintain campaign modification timestamps.
CREATE OR REPLACE FUNCTION update_campaign_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_campaign_timestamp ON campaigns;

CREATE TRIGGER trg_campaign_timestamp
BEFORE UPDATE ON campaigns
FOR EACH ROW
EXECUTE FUNCTION update_campaign_timestamp();

-- Audit campaign modifications without storing sensitive customer data.
CREATE OR REPLACE FUNCTION audit_campaign_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO campaign_audit (
            campaign_id, operation, new_values
        )
        VALUES (
            NEW.campaign_id,
            'INSERT',
            jsonb_build_object(
                'campaign_code', NEW.campaign_code,
                'campaign_status', NEW.campaign_status,
                'budget', NEW.budget,
                'spend', NEW.spend
            )
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO campaign_audit (
            campaign_id, operation, old_values, new_values
        )
        VALUES (
            NEW.campaign_id,
            'UPDATE',
            jsonb_build_object(
                'budget', OLD.budget,
                'spend', OLD.spend,
                'campaign_status', OLD.campaign_status
            ),
            jsonb_build_object(
                'budget', NEW.budget,
                'spend', NEW.spend,
                'campaign_status', NEW.campaign_status
            )
        );

        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_campaign_audit ON campaigns;

CREATE TRIGGER trg_campaign_audit
AFTER INSERT OR UPDATE ON campaigns
FOR EACH ROW
EXECUTE FUNCTION audit_campaign_changes();

-- Calculate metrics using safe division.
CREATE OR REPLACE VIEW campaign_performance AS
SELECT
    c.campaign_id,
    c.campaign_code,
    c.campaign_name,
    mc.channel_name,
    c.campaign_status,
    c.budget,
    c.spend,
    c.revenue,
    c.impressions,
    c.clicks,
    c.conversions,

    ROUND(
        100.0 * c.clicks / NULLIF(c.impressions, 0), 2
    ) AS ctr_percent,

    ROUND(
        100.0 * c.conversions / NULLIF(c.clicks, 0), 2
    ) AS conversion_rate_percent,

    ROUND(
        c.spend / NULLIF(c.clicks, 0), 2
    ) AS cpc,

    ROUND(
        c.spend / NULLIF(c.conversions, 0), 2
    ) AS cpa,

    ROUND(
        c.revenue / NULLIF(c.spend, 0), 2
    ) AS roas,

    ROUND(
        100.0 * (c.revenue - c.spend) /
        NULLIF(c.spend, 0), 2
    ) AS roi_percent,

    ROUND(
        100.0 * c.spend / NULLIF(c.budget, 0), 2
    ) AS budget_utilization_percent

FROM campaigns c
JOIN marketing_channels mc
    ON mc.channel_id = c.channel_id;

-- Aggregate channel metrics from campaign-level totals.
CREATE OR REPLACE VIEW channel_performance AS
SELECT
    channel_name,
    COUNT(*) AS campaign_count,
    SUM(budget) AS total_budget,
    SUM(spend) AS total_spend,
    SUM(revenue) AS total_revenue,
    SUM(impressions) AS total_impressions,
    SUM(clicks) AS total_clicks,
    SUM(conversions) AS total_conversions,

    ROUND(
        100.0 * SUM(clicks) /
        NULLIF(SUM(impressions), 0), 2
    ) AS aggregate_ctr_percent,

    ROUND(
        100.0 * SUM(conversions) /
        NULLIF(SUM(clicks), 0), 2
    ) AS aggregate_conversion_rate_percent,

    ROUND(
        SUM(spend) / NULLIF(SUM(conversions), 0), 2
    ) AS aggregate_cpa,

    ROUND(
        SUM(revenue) / NULLIF(SUM(spend), 0), 2
    ) AS aggregate_roas

FROM campaign_performance
GROUP BY channel_name;

INSERT INTO marketing_policies (
    policy_name,
    minimum_roas,
    maximum_cpa,
    minimum_conversion_rate,
    minimum_impressions,
    is_active
)
VALUES (
    'Standard Growth Policy',
    2.0,
    500,
    0.02,
    1000,
    TRUE
)
ON CONFLICT (policy_name) DO NOTHING;

INSERT INTO campaigns (
    campaign_code,
    campaign_name,
    channel_id,
    budget,
    spend,
    impressions,
    clicks,
    conversions,
    revenue,
    campaign_status,
    start_date
)
SELECT
    sample.campaign_code,
    sample.campaign_name,
    mc.channel_id,
    sample.budget,
    sample.spend,
    sample.impressions,
    sample.clicks,
    sample.conversions,
    sample.revenue,
    'active',
    DATE '2026-11-01'
FROM (
    VALUES
        (
            'C001', 'Search Acquisition', 'search',
            100000::NUMERIC, 75000::NUMERIC,
            500000::BIGINT, 25000::BIGINT,
            1500::BIGINT, 300000::NUMERIC
        ),
        (
            'C002', 'Social Awareness', 'social',
            80000::NUMERIC, 60000::NUMERIC,
            800000::BIGINT, 18000::BIGINT,
            500::BIGINT, 120000::NUMERIC
        ),
        (
            'C003', 'Email Retention', 'email',
            40000::NUMERIC, 20000::NUMERIC,
            200000::BIGINT, 30000::BIGINT,
            3000::BIGINT, 180000::NUMERIC
        ),
        (
            'C004', 'Display Retargeting', 'display',
            60000::NUMERIC, 45000::NUMERIC,
            400000::BIGINT, 10000::BIGINT,
            900::BIGINT, 135000::NUMERIC
        ),
        (
            'C005', 'Affiliate Acquisition', 'affiliate',
            50000::NUMERIC, 30000::NUMERIC,
            150000::BIGINT, 12000::BIGINT,
            1000::BIGINT, 150000::NUMERIC
        ),
        (
            'C006', 'Experimental Search', 'search',
            25000::NUMERIC, 5000::NUMERIC,
            500::BIGINT, 0::BIGINT,
            0::BIGINT, 0::NUMERIC
        )
) AS sample(
    campaign_code,
    campaign_name,
    channel_name,
    budget,
    spend,
    impressions,
    clicks,
    conversions,
    revenue
)
JOIN marketing_channels mc
    ON mc.channel_name = sample.channel_name
ON CONFLICT (campaign_code) DO NOTHING;

-- Daily metric records provide time-series analysis.
INSERT INTO campaign_daily_metrics (
    campaign_id,
    metric_date,
    impressions,
    clicks,
    conversions,
    spend,
    revenue
)
SELECT
    c.campaign_id,
    DATE '2026-11-28',
    c.impressions,
    c.clicks,
    c.conversions,
    c.spend,
    c.revenue
FROM campaigns c
WHERE NOT EXISTS (
    SELECT 1
    FROM campaign_daily_metrics d
    WHERE d.campaign_id = c.campaign_id
      AND d.metric_date = DATE '2026-11-28'
);

-- Evaluate campaigns against the active policy.
CREATE OR REPLACE FUNCTION evaluate_campaigns(
    p_policy_id BIGINT
)
RETURNS TABLE (
    result_campaign_id BIGINT,
    result_campaign_code VARCHAR,
    result_decision VARCHAR,
    result_reasons JSONB
)
LANGUAGE plpgsql
AS $$
DECLARE
    policy_record marketing_policies%ROWTYPE;
    campaign_record RECORD;
    reasons JSONB;
    decision_value VARCHAR(30);
BEGIN
    SELECT *
    INTO policy_record
    FROM marketing_policies
    WHERE policy_id = p_policy_id
      AND is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active marketing policy % not found',
            p_policy_id;
    END IF;

    FOR campaign_record IN
        SELECT *
        FROM campaign_performance
        ORDER BY campaign_id
    LOOP
        reasons := '[]'::JSONB;

        IF campaign_record.campaign_status <> 'active' THEN
            reasons := reasons ||
                '["Campaign is not active"]'::JSONB;
        END IF;

        IF campaign_record.impressions <
            policy_record.minimum_impressions THEN
            reasons := reasons ||
                '["Insufficient impressions"]'::JSONB;
        END IF;

        IF COALESCE(campaign_record.roas, 0) <
            policy_record.minimum_roas THEN
            reasons := reasons ||
                '["ROAS below target"]'::JSONB;
        END IF;

        IF campaign_record.conversions > 0
            AND campaign_record.cpa > policy_record.maximum_cpa THEN
            reasons := reasons ||
                '["CPA exceeds target"]'::JSONB;
        END IF;

        IF COALESCE(
            campaign_record.conversion_rate_percent, 0
        ) < policy_record.minimum_conversion_rate * 100 THEN
            reasons := reasons ||
                '["Conversion rate below target"]'::JSONB;
        END IF;

        decision_value := CASE
            WHEN jsonb_array_length(reasons) = 0
                THEN 'ELIGIBLE_FOR_SCALING'
            ELSE 'REVIEW_OR_OPTIMIZE'
        END;

        INSERT INTO marketing_decisions (
            campaign_id,
            policy_id,
            decision,
            reasons
        )
        VALUES (
            campaign_record.campaign_id,
            p_policy_id,
            decision_value,
            reasons
        );

        result_campaign_id := campaign_record.campaign_id;
        result_campaign_code := campaign_record.campaign_code;
        result_decision := decision_value;
        result_reasons := reasons;

        RETURN NEXT;
    END LOOP;
END;
$$;

-- Allocate an available budget proportionally to qualifying campaign ROAS.
CREATE OR REPLACE FUNCTION allocate_marketing_budget(
    p_available_budget NUMERIC,
    p_policy_id BIGINT
)
RETURNS TABLE (
    allocated_campaign_code VARCHAR,
    allocated_amount NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    policy_record marketing_policies%ROWTYPE;
    total_weight NUMERIC;
BEGIN
    IF p_available_budget IS NULL OR p_available_budget < 0 THEN
        RAISE EXCEPTION 'Available budget must be non-negative';
    END IF;

    SELECT *
    INTO policy_record
    FROM marketing_policies
    WHERE policy_id = p_policy_id
      AND is_active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active policy not found';
    END IF;

    SELECT SUM(roas)
    INTO total_weight
    FROM campaign_performance
    WHERE campaign_status = 'active'
      AND conversions > 0
      AND roas >= policy_record.minimum_roas;

    IF COALESCE(total_weight, 0) = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT
        cp.campaign_code,
        ROUND(
            p_available_budget * cp.roas / total_weight,
            2
        )
    FROM campaign_performance cp
    WHERE cp.campaign_status = 'active'
      AND cp.conversions > 0
      AND cp.roas >= policy_record.minimum_roas
    ORDER BY cp.campaign_code;
END;
$$;

-- Persist an allocation only after validating the campaign.
CREATE OR REPLACE PROCEDURE record_budget_allocation(
    p_campaign_code VARCHAR,
    p_amount NUMERIC,
    p_reason TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    target_campaign BIGINT;
BEGIN
    IF p_amount IS NULL OR p_amount < 0 THEN
        RAISE EXCEPTION 'Allocation cannot be negative';
    END IF;

    IF p_reason IS NULL OR LENGTH(TRIM(p_reason)) = 0 THEN
        RAISE EXCEPTION 'Allocation reason is required';
    END IF;

    SELECT campaign_id
    INTO target_campaign
    FROM campaigns
    WHERE campaign_code = p_campaign_code
      AND campaign_status = 'active';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active campaign % not found',
            p_campaign_code;
    END IF;

    INSERT INTO budget_allocations (
        campaign_id,
        allocated_budget,
        allocation_reason
    )
    VALUES (
        target_campaign,
        p_amount,
        p_reason
    );
END;
$$;

-- Experiment reporting compares observed conversion proportions.
CREATE OR REPLACE VIEW experiment_performance AS
SELECT
    experiment_id,
    experiment_name,
    campaign_id,
    control_visitors,
    control_conversions,
    variant_visitors,
    variant_conversions,

    ROUND(
        100.0 * control_conversions /
        NULLIF(control_visitors, 0), 2
    ) AS control_conversion_percent,

    ROUND(
        100.0 * variant_conversions /
        NULLIF(variant_visitors, 0), 2
    ) AS variant_conversion_percent,

    ROUND(
        100.0 * variant_conversions /
        NULLIF(variant_visitors, 0) -
        100.0 * control_conversions /
        NULLIF(control_visitors, 0), 2
    ) AS absolute_lift_percentage_points

FROM marketing_experiments;

-- Demonstration of transaction-safe evaluation.
DO $$
DECLARE
    selected_policy BIGINT;
BEGIN
    SELECT policy_id
    INTO selected_policy
    FROM marketing_policies
    WHERE policy_name = 'Standard Growth Policy'
      AND is_active = TRUE;

    PERFORM *
    FROM evaluate_campaigns(selected_policy);
END;
$$;

COMMIT;

-- RETRIEVAL: individual campaign metrics.
SELECT *
FROM campaign_performance
ORDER BY roas DESC NULLS LAST;

-- AGGREGATION: channel performance.
SELECT *
FROM channel_performance
ORDER BY aggregate_roas DESC NULLS LAST;

-- VALIDATION: identify campaign records with zero conversions.
SELECT
    campaign_code,
    campaign_name,
    spend,
    clicks,
    conversions,
    CASE
        WHEN clicks = 0 THEN 'NO CLICKS'
        WHEN conversions = 0 THEN 'NO CONVERSIONS'
        ELSE 'CONVERTING'
    END AS funnel_status
FROM campaign_performance
ORDER BY campaign_code;

-- EVALUATION: policy-based campaign decisions.
SELECT *
FROM marketing_decisions
ORDER BY evaluated_at DESC;

-- WORKFLOW: evaluate all campaigns under the active policy.
SELECT *
FROM evaluate_campaigns(
    (
        SELECT policy_id
        FROM marketing_policies
        WHERE policy_name = 'Standard Growth Policy'
          AND is_active = TRUE
    )
);

-- ELIGIBILITY: determine which campaigns qualify for scaling.
SELECT
    campaign_code,
    channel_name,
    roas,
    cpa,
    ctr_percent,
    conversion_rate_percent
FROM campaign_performance
WHERE campaign_status = 'active'
  AND roas >= (
      SELECT minimum_roas
      FROM marketing_policies
      WHERE policy_name = 'Standard Growth Policy'
  )
  AND conversions > 0
ORDER BY roas DESC;

-- REPORTING: calculate executive-level performance.
SELECT
    COUNT(*) AS campaign_count,
    SUM(spend) AS total_spend,
    SUM(revenue) AS total_revenue,
    SUM(conversions) AS total_conversions,
    ROUND(
        SUM(revenue) / NULLIF(SUM(spend), 0), 2
    ) AS aggregate_roas,
    ROUND(
        100.0 * (SUM(revenue) - SUM(spend)) /
        NULLIF(SUM(spend), 0), 2
    ) AS aggregate_roi_percent
FROM campaigns;

-- TIME SERIES: daily campaign performance.
SELECT
    c.campaign_code,
    d.metric_date,
    SUM(d.spend) AS daily_spend,
    SUM(d.revenue) AS daily_revenue,
    SUM(d.conversions) AS daily_conversions,
    ROUND(
        SUM(d.revenue) / NULLIF(SUM(d.spend), 0), 2
    ) AS daily_roas
FROM campaign_daily_metrics d
JOIN campaigns c
    ON c.campaign_id = d.campaign_id
GROUP BY c.campaign_code, d.metric_date
ORDER BY d.metric_date, c.campaign_code;

-- CTE: rank campaigns within their marketing channels.
WITH ranked_campaigns AS (
    SELECT
        campaign_code,
        campaign_name,
        channel_name,
        roas,
        cpa,
        DENSE_RANK() OVER (
            PARTITION BY channel_name
            ORDER BY roas DESC NULLS LAST
        ) AS channel_rank
    FROM campaign_performance
)
SELECT *
FROM ranked_campaigns
ORDER BY channel_name, channel_rank;

-- Budget allocation calculation.
SELECT *
FROM allocate_marketing_budget(
    100000,
    (
        SELECT policy_id
        FROM marketing_policies
        WHERE policy_name = 'Standard Growth Policy'
    )
);

-- Audit history.
SELECT *
FROM campaign_audit
ORDER BY changed_at DESC;

-- Experiment results.
SELECT *
FROM experiment_performance
ORDER BY experiment_id;
