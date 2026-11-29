# Marketing Strategy Analytics

## 1. Project Overview

Marketing Strategy Analytics is a data-driven decision-making system for evaluating marketing campaigns, measuring channel performance, controlling advertising expenditure, and determining budget allocation.

The project models a marketing department managing campaigns across:

- Search advertising
- Social media advertising
- Email marketing
- Display advertising
- Affiliate marketing

It transforms campaign-level observations into operational metrics and management decisions.

The implementations distinguish between descriptive analytics, diagnostic analysis, performance evaluation, and budget optimization.

## 2. Marketing Analytics Concepts

### 2.1 Marketing Strategy Analytics

Marketing strategy analytics combines marketing data, performance measurement, and analytical decision rules to assess whether marketing investments are achieving business objectives.

The analytical workflow is:

Data Collection → Data Validation → Metric Calculation → Channel Analysis → Campaign Evaluation → Budget Allocation → Performance Reporting

The principal objectives are:

- Measure campaign effectiveness.
- Compare marketing channels.
- Identify inefficient expenditure.
- Evaluate acquisition and retention performance.
- Determine campaign scaling eligibility.
- Support evidence-based budget decisions.

### 2.2 Campaign Performance Metrics

| Metric | Formula | Interpretation |
|---|---|---|
| CTR | Clicks / Impressions × 100 | Percentage of impressions generating clicks |
| Conversion Rate | Conversions / Clicks × 100 | Percentage of clicks generating conversions |
| CPC | Spend / Clicks | Average cost per click |
| CPA | Spend / Conversions | Average acquisition cost |
| ROAS | Revenue / Advertising Spend | Revenue generated per unit of advertising expenditure |
| ROI | (Revenue - Spend) / Spend × 100 | Return relative to advertising expenditure |
| Budget Utilization | Spend / Budget × 100 | Percentage of allocated budget consumed |

Zero denominators are handled explicitly. Undefined ratios are represented as zero in the application-level reporting model and as NULL in the SQL performance views.

### 2.3 Important Distinctions

**CTR and conversion rate**

CTR measures the effectiveness of generating clicks from impressions. Conversion rate measures the effectiveness of converting clicks into desired actions.

A campaign can have a high CTR but a low conversion rate. This may indicate poor landing-page performance, inappropriate audience targeting, or a mismatch between advertising content and customer expectations.

**CPC and CPA**

CPC measures the cost of acquiring a click. CPA measures the cost of acquiring a conversion.

Low CPC does not necessarily indicate profitable customer acquisition.

**ROAS and ROI**

ROAS evaluates advertising revenue relative to advertising spend. ROI evaluates the net return relative to that spend.

The implementations use advertising spend as the investment denominator. They do not include all operating costs, product costs, taxes, or overhead. Consequently, the calculated ROI is an advertising-level measure rather than complete company profitability.

## 3. Marketing Decision-Making Framework

The system uses four analytical stages.

| Stage | Analytical activity | Management decision |
|---|---|---|
| Descriptive | Calculate campaign and channel metrics | Understand performance |
| Diagnostic | Compare conversion rates, CPA, and ROAS | Identify performance problems |
| Predictive | Examine historical patterns and experiment outcomes | Estimate potential outcomes |
| Prescriptive | Apply eligibility rules and allocate budgets | Select operational actions |

The current implementations execute descriptive analytics, diagnostic comparisons, policy-based evaluation, and proportional budget allocation.

Predictive forecasting and statistically validated causal inference are not assumed to exist merely because historical metrics are available.

## 4. Campaign Lifecycle and Data Model

A campaign contains:

- Unique campaign identifier
- Campaign name
- Marketing channel
- Approved budget
- Actual expenditure
- Impressions
- Clicks
- Conversions
- Revenue
- Campaign status

The campaign lifecycle is:

Created → Active → Paused → Active → Completed

Not every campaign must pass through every state.

A campaign's status is separate from its measured performance. A completed campaign can have excellent historical results without being eligible for additional budget allocation.

### Campaign Data Relationships

Repository-level analytical model:

Marketing Campaign
    |
    +-- Channel
    |
    +-- Budget
    |
    +-- Performance Metrics
    |      |
    |      +-- Impressions
    |      +-- Clicks
    |      +-- Conversions
    |      +-- Spend
    |      +-- Revenue
    |
    +-- Policy Evaluation
    |
    +-- Budget Allocation
    |
    +-- Executive Reporting

## 5. Implementation Architecture

### 5.1 Python Implementation

The Python application provides a domain-oriented analytical model.

Its principal components are:

| Component | Responsibility |
|---|---|
| Channel | Defines marketing channel categories |
| CampaignStatus | Represents campaign operational states |
| Campaign | Stores and validates campaign data |
| MarketingThresholds | Defines evaluation criteria |
| MarketingAnalytics | Calculates metrics and analytical decisions |

Python-specific implementation mechanisms include:

- Dataclasses for structured campaign records.
- Enums for controlled channel and status values.
- Properties for reusable metric calculations.
- Dictionaries for channel grouping.
- Sets for duplicate identifier detection.
- Type annotations for clearer interfaces.
- Assertions for validating analytical results.
- JSON serialization for executive reporting.
- Standard-library file operations for report export.

The `channel_analysis()` method aggregates campaign observations by marketing channel.

The `evaluate_campaign()` method determines whether a campaign satisfies the configured performance thresholds.

The `budget_reallocation()` method distributes available funding proportionally to the ROAS of eligible campaigns.

This allocation is a rule-based heuristic, not an optimization model that establishes future incremental revenue.

### 5.2 JavaScript Implementation

The JavaScript implementation emphasizes event-driven processing and application-level state management.

Its main components are:

| Component | Responsibility |
|---|---|
| Campaign | Validates and represents campaign data |
| CampaignRepository | Maintains campaign records |
| MarketingEventBus | Publishes analytical events |
| MarketingAnalytics | Evaluates campaign performance |
| exportReport | Persists analytical output |

JavaScript-specific design decisions include:

- Private class fields for repository encapsulation.
- Maps for campaign indexing and channel aggregation.
- Sets for event subscriber management.
- Frozen campaign records to prevent accidental modification.
- Promises for asynchronous event processing.
- `Promise.allSettled()` for independent subscriber failure handling.
- Node.js filesystem APIs for report persistence.

The event-driven workflow separates analytical evaluation from downstream consumers.

A campaign evaluation publishes a `campaign.analyzed` event. Subscribers can independently process the result without coupling their implementation to the analytical service.

The event bus reports individual subscriber failures without preventing other subscribers from executing.

### 5.3 C++17 Implementation

The C++ implementation provides a repository governance and analytical processing perspective using standard-library structures.

Its domain components include:

- `Campaign`
- `Channel`
- `CampaignStatus`
- `ChannelMetrics`
- `MarketingPolicy`
- `Evaluation`
- `MarketingGovernanceEngine`

The governance engine validates incoming campaign records, rejects duplicate identifiers, aggregates channel performance, evaluates policy conditions, and calculates budget allocation.

A `std::map` provides ordered grouping and deterministic channel reporting.

A `std::vector` stores campaign records and evaluation results.

The implementation uses:

- Strongly typed enums.
- Structures for domain records.
- Classes for analytical services.
- STL algorithms for sorting.
- Exceptions for invalid input.
- References for avoiding unnecessary campaign copies.
- Standard input/output streams for reporting.

The engine is deliberately self-contained and does not require external libraries.

### 5.4 Java 17 Implementation

The Java implementation uses an enterprise-oriented service architecture.

Its components are separated by responsibility.

| Component | Responsibility |
|---|---|
| Campaign | Immutable campaign domain record |
| MarketingPolicy | Immutable analytical policy |
| CampaignRepository | Campaign persistence abstraction |
| InMemoryCampaignRepository | Repository implementation |
| MarketingPolicyService | Campaign eligibility evaluation |
| ChannelAnalyticsService | Channel-level aggregation |
| BudgetAllocationService | Budget distribution |
| ExecutiveReportingService | Management reporting |

Java records represent immutable domain data.

The repository interface separates data access from business logic. An alternative implementation can use a relational database without changing the policy evaluation interface.

Enums provide controlled values for campaign channels, statuses, decisions, and review reasons.

The reporting service calculates aggregate performance separately from individual campaign measurements.

This distinction prevents incorrect aggregation of ratios.

## 6. Marketing Channel Analytics

Marketing channel analytics compares performance across acquisition and retention channels.

The sample dataset includes five principal channels.

| Channel | Campaign | Spend | Revenue |
|---|---|---:|---:|
| Search | Search Acquisition | 75,000 | 300,000 |
| Social | Social Awareness | 60,000 | 120,000 |
| Email | Email Retention | 20,000 | 180,000 |
| Display | Display Retargeting | 45,000 | 135,000 |
| Affiliate | Affiliate Acquisition | 30,000 | 150,000 |

All financial values are expressed in the same illustrative currency unit.

The channel-level ROAS calculation uses aggregate revenue divided by aggregate spend.

For example:

Email ROAS = 180,000 / 20,000 = 9.00

Search ROAS = 300,000 / 75,000 = 4.00

These results indicate that email has the strongest observed revenue-to-advertising-spend ratio in the sample.

They do not establish that email can absorb unlimited additional expenditure.

Channel comparisons should also consider audience size, acquisition volume, customer lifetime value, attribution quality, and incremental performance.

## 7. Marketing Policy and Campaign Evaluation

The applications use the following configurable policy:

| Policy | Threshold |
|---|---:|
| Minimum ROAS | 2.0 |
| Maximum CPA | 500 |
| Minimum conversion rate | 2% |
| Minimum impressions | 1,000 |

A campaign is classified as `ELIGIBLE_FOR_SCALING` when all configured conditions are satisfied.

Otherwise, it receives `REVIEW_OR_OPTIMIZE`.

The evaluation considers:

1. Whether the campaign is active.
2. Whether the impression volume is sufficient.
3. Whether ROAS meets the minimum target.
4. Whether CPA remains within the configured maximum.
5. Whether conversion rate meets the minimum requirement.

A campaign with zero conversions does not produce an infinite CPA. It receives a low-conversion-rate assessment and cannot qualify for scaling.

Policy evaluation is a management control mechanism. It does not establish statistical significance or prove that an observed result will continue.

## 8. Budget Allocation

The implementations distribute an available budget according to eligible campaign ROAS.

For campaign i:

Allocation Weight = Campaign ROAS / Total Eligible ROAS

Allocated Budget = Available Budget × Allocation Weight

Suppose the eligible campaigns have ROAS values of 4, 9, 3, and 5.

Their combined weight is 21.

For an available budget of 100,000:

| Campaign | ROAS | Approximate Allocation |
|---|---:|---:|
| Search | 4 | 19,047.62 |
| Email | 9 | 42,857.14 |
| Display | 3 | 14,285.71 |
| Affiliate | 5 | 23,809.52 |

The exact allocation depends on which campaigns satisfy the configured policy.

The algorithm has linear time complexity, O(n), where n is the number of campaigns.

This allocation method is transparent and easy to implement. Its limitation is that historical ROAS does not measure marginal returns.

A more advanced budget optimizer would require:

- Channel-specific response curves.
- Marginal acquisition costs.
- Campaign capacity constraints.
- Minimum and maximum spending limits.
- Customer lifetime value.
- Incremental conversion estimates.
- Business-level financial constraints.

## 9. PostgreSQL Database Architecture

The PostgreSQL implementation uses the `marketing` schema.

### 9.1 Relational Entities

| Table | Purpose |
|---|---|
| marketing_channels | Controlled marketing channel records |
| campaigns | Campaign definitions and aggregate metrics |
| marketing_policies | Configurable evaluation thresholds |
| campaign_daily_metrics | Time-series performance observations |
| budget_allocations | Budget allocation history |
| marketing_experiments | Control and variant observations |
| marketing_decisions | Recorded campaign evaluations |
| campaign_audit | Campaign modification history |

### 9.2 Referential Integrity

Foreign keys maintain relationships between campaigns, channels, policies, experiments, and allocation records.

Unique constraints prevent duplicate campaign codes and duplicate daily metric records for the same campaign and date.

Check constraints enforce:

- Non-negative expenditure.
- Positive campaign budgets.
- Clicks not exceeding impressions.
- Conversions not exceeding clicks.
- Non-negative revenue.
- Valid campaign status.
- Valid campaign date ranges.

These database controls protect stored data even when records are inserted through different applications.

### 9.3 Views

`campaign_performance` provides calculated campaign metrics.

`channel_performance` aggregates performance by channel.

`experiment_performance` compares control and variant conversion rates.

Views centralize reusable analytical calculations and reduce duplicated SQL.

### 9.4 Functions and Procedures

`evaluate_campaigns()` evaluates campaigns against an active marketing policy and records the resulting decisions.

`allocate_marketing_budget()` calculates proportional allocations for qualifying campaigns.

`record_budget_allocation()` validates and persists an individual allocation.

The distinction is important: calculating an allocation does not automatically authorize or record a financial commitment.

### 9.5 Triggers and Audit History

The campaign timestamp trigger updates the modification timestamp whenever a campaign changes.

The audit trigger records selected campaign attributes before and after updates.

Audit records support operational accountability and historical investigation.

The implementation does not claim to provide tamper-proof auditing. Production deployments should restrict audit-table permissions and consider immutable external audit storage.

### 9.6 Indexing

The SQL implementation creates indexes for:

- Channel and campaign status filtering.
- Campaign creation-time retrieval.
- Daily campaign performance.
- Recent campaign decisions.
- Experiment status filtering.

Indexes improve retrieval efficiency for the selected access patterns but increase storage requirements and write overhead.

## 10. A/B Testing and Experimental Analytics

A/B testing compares a control experience with an alternative variant.

The database records:

- Control visitors.
- Control conversions.
- Variant visitors.
- Variant conversions.
- Experiment status.

Conversion rates are calculated independently:

Control Conversion Rate = Control Conversions / Control Visitors

Variant Conversion Rate = Variant Conversions / Variant Visitors

Absolute Lift = Variant Conversion Rate - Control Conversion Rate

The database view reports the difference in percentage points.

An observed positive lift does not independently establish statistical significance.

A production experiment should also account for:

- Random assignment.
- Sample size.
- Statistical power.
- Confidence intervals.
- Multiple comparisons.
- Experiment duration.
- Sample-ratio mismatch.
- External campaign changes.
- Customer contamination between groups.

A two-proportion statistical test or an appropriately specified Bayesian model can be introduced as a separate analytical component.

## 11. Executive Reporting

The executive reporting layer provides:

- Total advertising expenditure.
- Total attributed revenue.
- Total conversions.
- Aggregate CTR.
- Aggregate conversion rate.
- Aggregate ROAS.
- Aggregate advertising ROI.
- Channel-level performance.
- Campaign-level policy decisions.

A critical analytical distinction is the difference between averaging campaign ratios and calculating ratios from aggregated observations.

For aggregate CTR:

Aggregate CTR = Total Clicks / Total Impressions

It is not necessarily equal to the arithmetic mean of individual campaign CTR values.

The same principle applies to conversion rates, CPA, and ROAS.

Weighted aggregate metrics provide a more appropriate representation of overall campaign activity.

## 12. Data Quality and Security

Marketing data can be inaccurate because of duplicate events, tracking failures, invalid attribution, delayed conversion reporting, or inconsistent reporting periods.

The implementations enforce basic validation at the application and database levels.

Production systems should also implement:

- Input validation at ingestion boundaries.
- Idempotent event processing.
- Duplicate conversion detection.
- Time-zone normalization.
- Consistent attribution windows.
- Data retention policies.
- Role-based database access.
- Encryption in transit and at rest.
- Restricted access to customer identifiers.
- Parameterized SQL statements.
- Secure report storage.
- Audit-log access controls.

Customer-level identifiers and personally identifiable information should not be included in general campaign reporting unless there is a documented business and legal requirement.

## 13. Performance and Scalability

The analytical implementations use in-memory campaign collections.

For n campaigns:

| Operation | Expected Complexity |
|---|---|
| Campaign validation | O(1) per campaign |
| Campaign metric calculation | O(1) |
| Channel aggregation | O(n) |
| Campaign policy evaluation | O(n) |
| Budget allocation | O(n) |
| Channel sorting | O(k log k) |
| Executive aggregation | O(n) |

Here, k represents the number of distinct marketing channels.

For larger marketing environments, the database should perform aggregation close to the stored data.

Daily partitions, incremental aggregation, materialized views, and asynchronous ingestion can support larger datasets.

The JavaScript event model can be extended with durable messaging, retries, idempotency keys, and dead-letter handling.

The current event bus is in-memory and does not guarantee delivery after application termination.

## 14. Limitations and Analytical Assumptions

The project uses a controlled sample dataset to demonstrate campaign evaluation and management reporting.

The following limitations should be considered:

1. Revenue is treated as attributed campaign revenue.
2. Advertising expenditure is used as the investment denominator.
3. Customer lifetime value is not calculated.
4. Marketing attribution is not independently verified.
5. Budget allocation uses historical ROAS as a weighting mechanism.
6. No future revenue forecasting is performed.
7. No causal relationship between advertising spend and conversions is established.
8. A/B experiment results are descriptive rather than statistically validated.
9. Campaign-level revenue does not necessarily represent incremental revenue.
10. The sample data does not model refunds, cancellations, or delayed conversions.

These limitations matter because marketing performance metrics are useful decision inputs, not automatic proof of business causality.

## 15. Execution and File Structure

The six deliverables correspond to the following files:

| File | Runtime | Purpose |
|---|---|---|
| `marketing_analytics.py` | Python 3.10+ | Campaign analytics and reporting |
| `marketing_analytics.js` | Node.js 18+ | Event-driven analytics |
| `marketing_analytics.cpp` | C++17 compiler | Governance and evaluation engine |
| `MarketingStrategyAnalytics.java` | Java 17 | Enterprise service architecture |
| `marketing_analytics.sql` | PostgreSQL 14+ | Relational database and analytical workflow |
| `README.md` | Markdown | Technical and analytical documentation |

The Python application produces `marketing_analytics_report.json`.

The JavaScript application produces `marketing_analytics_report.json` in its working directory.

The C++17 and Java implementations print analytical results to the console.

The PostgreSQL script creates its schema, tables, sample records, indexes, views, functions, procedures, and triggers, then executes demonstration queries.

## 16. Practical Interpretation

A marketing manager should not allocate expenditure solely to the channel with the highest historical ROAS.

A sound decision considers revenue efficiency, conversion volume, acquisition costs, customer quality, available audience capacity, and incremental returns.

The analytical workflow therefore separates three important questions:

- **Performance:** What results did the campaign produce?
- **Evaluation:** Does the campaign satisfy the organization's performance policy?
- **Allocation:** How should available resources be distributed under the current decision rules?

Keeping these questions separate makes marketing reporting more transparent, reproducible, and suitable for management review.
