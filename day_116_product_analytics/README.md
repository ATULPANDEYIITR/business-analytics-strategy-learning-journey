# Day 116: Product Analytics

## Project overview
Product analytics measures whether users discover, adopt, activate, and continue using a product. This example combines a conversion funnel with feature adoption and DAU/MAU stickiness metrics.

## Business problem
A product may attract visitors but fail to convert them into active users. Another product may activate users but lose them before they experience lasting value. Product analytics locates where behavior changes so product teams can prioritize onboarding, reliability, feature design, and retention improvements.

## Learning objectives
1. Define consistent funnel stages.
2. Calculate stage-to-stage and end-to-end conversion.
3. Measure 30-day retention from an activated cohort.
4. Calculate feature adoption among monthly active users.
5. Explain DAU/MAU as a simple engagement indicator.
6. Validate that cumulative funnel counts are logically consistent.

## Metrics and formulas
- Visitor-to-signup rate = signups / visitors * 100.
- Signup-to-activation rate = activated users / signups * 100.
- 30-day retention = users retained at day 30 / activated users * 100.
- Visitor-to-retained rate = 30-day retained users / visitors * 100.
- Feature adoption = feature users / MAU * 100.
- Stickiness = DAU / MAU * 100.

DAU means daily active users; MAU means monthly active users. The date window and definition of an active user must be consistent.

## Demonstration data
| Metric | Count |
|---|---:|
| Visitors | 10,000 |
| Signups | 2,200 |
| Activated users | 1,600 |
| Retained after 30 days | 980 |
| Users of selected feature | 700 |
| Daily active users | 750 |
| Monthly active users | 3,000 |

Values are synthetic. The 30-day retention count is assumed to come from the activated user cohort.

## Files and run commands
```bash
python day_116_product_analytics.py
node day_116_product_analytics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_116_product_analytics.cpp -o product_analytics
./product_analytics
javac Day116ProductAnalytics.java
java Day116ProductAnalytics
psql -d your_database -f day_116_product_analytics.sql
```

The SQL table uses CHECK constraints to prevent downstream funnel counts from exceeding upstream counts.

## Interpretation
The largest funnel drop-off is often a useful starting point, but the cause must be investigated. Break results down by acquisition channel, device, geography, customer segment, and cohort where permitted. Feature adoption may be low because the feature is hard to find or is not valuable to the relevant users. DAU/MAU is a broad engagement measure, not proof of satisfaction or product-market fit.

## Data quality and privacy
- Define an activation event that represents meaningful product value.
- Avoid mixing unique users with sessions or event counts.
- Use fixed cohort windows and account for late-arriving events.
- Deduplicate identities and define treatment of shared accounts.
- Minimize personal data and apply access and retention controls.

## Exercises
1. Add a paid conversion stage and measure its rate.
2. Compare two acquisition channels using the same funnel definitions.
3. Calculate retention for 7, 30, and 90 days.
4. Compare DAU/MAU across months and investigate seasonality.
5. Add feature adoption by customer segment.

## Limitations
The snapshot does not represent event-level behavior or distinguish cohort periods by signup date. DAU/MAU can be distorted by product category and usage frequency. Retention should be analyzed with cohort curves and meaningful activity definitions before making roadmap decisions.

## Key takeaway
Product analytics is about finding where users receive value, where they stop, and which product change is most likely to improve the experience.
