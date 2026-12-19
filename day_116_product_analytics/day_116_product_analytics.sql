-- Day 116: Product Analytics
BEGIN;
DROP TABLE IF EXISTS product_metrics_snapshot;
CREATE TABLE product_metrics_snapshot(
 snapshot_date DATE PRIMARY KEY,
 visitors INTEGER NOT NULL CHECK(visitors>=0),
 signups INTEGER NOT NULL CHECK(signups BETWEEN 0 AND visitors),
 activated_users INTEGER NOT NULL CHECK(activated_users BETWEEN 0 AND signups),
 retained_30d INTEGER NOT NULL CHECK(retained_30d BETWEEN 0 AND activated_users),
 feature_users INTEGER NOT NULL CHECK(feature_users>=0),
 daily_active_users INTEGER NOT NULL CHECK(daily_active_users>=0),
 monthly_active_users INTEGER NOT NULL CHECK(monthly_active_users>=daily_active_users)
);
INSERT INTO product_metrics_snapshot VALUES('2026-12-01',10000,2200,1600,980,700,750,3000);
SELECT snapshot_date,
 ROUND(signups::numeric/NULLIF(visitors,0)*100,2) AS visitor_to_signup_pct,
 ROUND(activated_users::numeric/NULLIF(signups,0)*100,2) AS signup_to_activation_pct,
 ROUND(retained_30d::numeric/NULLIF(activated_users,0)*100,2) AS activated_to_30d_retention_pct,
 ROUND(retained_30d::numeric/NULLIF(visitors,0)*100,2) AS visitor_to_retained_pct,
 ROUND(feature_users::numeric/NULLIF(monthly_active_users,0)*100,2) AS feature_adoption_pct,
 ROUND(daily_active_users::numeric/NULLIF(monthly_active_users,0)*100,2) AS dau_mau_stickiness_pct
FROM product_metrics_snapshot;
COMMIT;