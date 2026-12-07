# Market Analysis: Market Size, Growth, Attractiveness and Trends

## 1. Market Analysis Framework

Market analysis evaluates the commercial structure, economic potential, development trajectory and competitive conditions of a defined market.

The implementation examines five interconnected dimensions:

1. Market size and addressable demand.
2. Historical performance and projected growth.
3. Customer and market segmentation.
4. Competitive conditions and market attractiveness.
5. Structural changes, emerging opportunities and risks.

The system uses an illustrative enterprise technology market with three customer segments: Enterprise, Mid-market and Small business.

All numerical observations, competitor information and forecasts are synthetic demonstration data. They must not be interpreted as actual market research findings.

## 2. Market Size

Market size represents the economic opportunity associated with a product, service or industry during a specified period.

The three principal measures are TAM, SAM and SOM.

### 2.1 Total Addressable Market

Total Addressable Market (TAM) estimates the total annual revenue opportunity if the entire relevant customer population purchased the product or service at the assumed annual expenditure.

The bottom-up calculation is:

TAM = Total Potential Customers × Annual Spending per Customer

For multiple segments:

TAM = Σ (Customer Count × Annual Spending per Customer)

The implementations calculate TAM independently for each segment before aggregating the results.

### 2.2 Serviceable Available Market

Serviceable Available Market (SAM) represents the portion of TAM that can be addressed within the defined geographical, regulatory, technological and product boundaries.

SAM = TAM × Addressable Percentage

The addressable percentage prevents the analysis from assuming that every potential customer can realistically purchase the offering.

### 2.3 Serviceable Market and Obtainable Market

The implementations use an additional serviceability adjustment to distinguish the market that can be served operationally from the market that is theoretically addressable.

Serviceable Market = SAM × Serviceable Percentage

Serviceable Obtainable Market (SOM) estimates the portion of this serviceable market that the organization could realistically capture.

SOM = Serviceable Market × Obtainable Percentage

SOM depends on competitive positioning, distribution, implementation capacity, customer acquisition and commercial execution.

These percentages are assumptions that require evidence and periodic revision.

### 2.4 Market Size Relationships

The analytical relationship is:

Potential Customers
    |
    v
TAM
    |
    v
SAM
    |
    v
Serviceable Market
    |
    v
SOM

For consistent segment definitions and percentages:

TAM ≥ SAM ≥ Serviceable Market ≥ SOM

The Python, JavaScript, C++ and Java implementations calculate these measures through segment-level domain objects. PostgreSQL stores the underlying assumptions and provides database functions for aggregated calculations.

## 3. Market Segmentation

Market segmentation divides a broad market into identifiable customer groups with different commercial requirements.

The demonstration market contains:

| Segment | Customers | Annual spending |
|---|---:|---:|
| Enterprise | 10,000 | 50,000 |
| Mid-market | 40,000 | 12,000 |
| Small business | 150,000 | 2,500 |

The spending figures are expressed in the demonstration currency, USD.

Each segment has independent assumptions for:

- Customer population.
- Annual customer expenditure.
- Addressable market percentage.
- Serviceable market percentage.
- Obtainable market percentage.
- Annual growth.
- Competitive intensity.

Segmentation improves analytical accuracy because customer groups can have substantially different purchasing behavior, acquisition costs, spending capacity and competitive conditions.

The implementations rank segments by SAM to identify the largest serviceable opportunities.

A segment with a smaller market size can still be attractive when it has stronger growth, lower competitive intensity or higher obtainable penetration.

## 4. Market Growth

Market growth measures changes in market revenue or demand over time.

Historical observations provide a quantitative foundation for evaluating market development.

### 4.1 Historical CAGR

Compound Annual Growth Rate (CAGR) represents the constant annual growth rate that connects an initial value to a final value over a specified period.

\[
CAGR =
\left(
\frac{V_f}{V_i}
\right)^{1/n}-1
\]

Where:

- \(V_i\) = Initial market value.
- \(V_f\) = Final market value.
- \(n\) = Number of elapsed years.

The demonstration dataset contains annual observations from 2021 through 2025.

| Year | Market revenue |
|---|---:|
| 2021 | 250,000,000 |
| 2022 | 280,000,000 |
| 2023 | 320,000,000 |
| 2024 | 360,000,000 |
| 2025 | 410,000,000 |

CAGR uses the elapsed interval between the first and final observations, rather than the number of observations.

The implementations reject zero or negative starting revenue because the standard CAGR calculation requires a positive initial value.

A final value of zero represents a complete decline and is handled separately.

CAGR does not describe annual volatility. A market can experience declining years and still have positive long-term CAGR.

### 4.2 Weighted Segment Growth

Different customer segments may grow at different rates.

The implementations calculate aggregate forecast growth using TAM-weighted segment growth:

\[
g =
\frac{
\sum_{i=1}^{k} TAM_i \times g_i
}{
\sum_{i=1}^{k} TAM_i
}
\]

Where:

- \(g_i\) = Growth assumption for segment \(i\).
- \(TAM_i\) = Segment market size.
- \(k\) = Number of segments.

This method gives greater influence to segments with larger economic exposure.

It assumes that the segment growth rates are comparable and that the segment mix remains sufficiently stable for the weighted estimate to be meaningful.

### 4.3 Revenue Forecasting

The baseline forecast uses compound growth:

\[
R_t = R_0(1+g)^t
\]

Where:

- \(R_0\) = Latest observed revenue.
- \(g\) = Assumed annual growth rate.
- \(t\) = Forecast period.

The Python and JavaScript implementations return structured annual forecasts.

The C++ implementation produces forecast records using STL containers.

The Java implementation uses immutable forecast records.

PostgreSQL stores individual forecast years and their corresponding scenarios.

This model is transparent and computationally efficient, but it does not independently model inflation, market saturation, pricing changes, customer churn or supply constraints.

## 5. Market Attractiveness

Market attractiveness evaluates whether a market offers favorable commercial conditions.

Market size alone is insufficient. A large market can be difficult to enter, highly competitive or commercially unprofitable.

The implementations use a weighted scoring framework.

| Evaluation criterion | Weight |
|---|---:|
| Market growth | 25% |
| Market size | 20% |
| Customer access | 20% |
| Competitive conditions | 20% |
| Market obtainability | 15% |
| Total | 100% |

Each criterion is normalized to a score between 0 and 100.

The final score is:

\[
A = \sum_{i=1}^{k} w_i s_i
\]

Where:

- \(A\) = Attractiveness score.
- \(w_i\) = Criterion weight.
- \(s_i\) = Normalized criterion score.

### 5.1 Growth Score

Higher projected growth increases the growth component of market attractiveness.

The implementation uses a capped normalization:

Growth Score = min(100, max(0, Forecast Growth × 1000))

The cap prevents unusually high growth assumptions from dominating the evaluation.

### 5.2 Market Size Score

Market size uses logarithmic normalization.

Size Score = min(100, 10 × log10(1 + SAM))

This reduces the influence of very large market values.

The score is dependent on the currency and measurement units used. Comparisons across different currencies require conversion to a common basis before evaluation.

### 5.3 Customer Access Score

Customer access considers the combined addressable and serviceable percentages.

Customer Access = Average(Addressable Percentage × Serviceable Percentage × 100)

This represents estimated market accessibility rather than a direct measure of customer acquisition cost.

### 5.4 Competitive Conditions

Competitive intensity is treated as an unfavorable factor.

Competitive Score = 100 − Average Competitive Intensity

A high score indicates relatively favorable competitive conditions.

Actual competitive analysis should also consider market concentration, pricing power, differentiation, switching costs, entry barriers and substitute products.

### 5.5 Obtainability

Obtainability measures the assumed achievable share of the serviceable market.

A high obtainable percentage increases the corresponding attractiveness component.

It should be supported by evidence concerning distribution capacity, sales productivity, implementation resources and expected market penetration.

### 5.6 Rating Classification

| Score | Classification |
|---|---|
| 75–100 | Highly attractive |
| 60–74.99 | Attractive |
| 40–59.99 | Moderately attractive |
| Below 40 | Low attractiveness |

The score is a decision-support indicator, not a universal measure of commercial success.

The weights and thresholds are explicit policy parameters and should be calibrated to the purpose of the analysis.

## 6. Competitive Analysis

Competitive analysis examines the organizations and alternatives competing for the same customer expenditure.

The PostgreSQL implementation maintains competitor records containing:

- Competitor identity.
- Estimated market share.
- Pricing position.
- Competitive strength.
- Competitive weaknesses.

The demonstration includes three synthetic competitors.

Market share is constrained between zero and one.

Competitor records can be aggregated to calculate concentration measures.

For example, the Herfindahl-Hirschman Index (HHI) is:

\[
HHI = \sum_{i=1}^{n}s_i^2
\]

Where \(s_i\) is the percentage market share of competitor \(i\).

The index can help assess market concentration, provided that market-share estimates cover a sufficiently complete and consistently defined competitive market.

The supplied implementations store the necessary market-share data, although they do not calculate HHI as part of the default attractiveness score.

Competitive strength and market share are distinct variables. A company can have a strong competitive position without having the largest market share.

## 7. Market Trends

Market trends represent changes in customer demand, technology, regulation, competition and economic conditions.

The implementation supports four trend directions:

| Direction | Meaning |
|---|---|
| Increasing | The measured phenomenon is expanding |
| Stable | The measured phenomenon is relatively unchanged |
| Decreasing | The measured phenomenon is contracting |
| Disruptive | A structural change may alter existing market conditions |

The synthetic dataset includes:

- Enterprise cloud adoption.
- Automation demand.
- Legacy infrastructure.
- Cybersecurity spending.

Each trend contains a category, estimated impact, confidence score, observation year and supporting evidence description.

### 7.1 Trend Interpretation

Trend analysis should distinguish between:

- Temporary fluctuations.
- Persistent changes.
- Emerging customer preferences.
- Technological substitution.
- Regulatory changes.
- Structural changes in industry economics.

A positive trend does not automatically imply an attractive investment opportunity.

For example, rising demand can attract additional competitors, increase customer acquisition costs or create capacity constraints.

Trend confidence and commercial impact should therefore be evaluated independently.

## 8. Scenario Analysis

Forecasts depend on uncertain assumptions.

The implementations use three scenarios:

| Scenario | Growth adjustment |
|---|---:|
| Pessimistic | Base growth − 5 percentage points |
| Base | Weighted segment growth |
| Optimistic | Base growth + 5 percentage points |

The adjustment is applied to the annual growth assumption.

Each scenario generates a separate projected revenue value.

This approach supports comparison of alternative market conditions without changing the underlying historical observations.

Scenario analysis is not a probability forecast. The scenarios are conditional outcomes rather than predictions with assigned likelihoods.

### 8.1 Sensitivity Analysis

Sensitivity analysis examines the effect of changing a selected assumption.

The Python implementation evaluates growth adjustments of:

- −10 percentage points.
- −5 percentage points.
- No adjustment.
- +5 percentage points.
- +10 percentage points.

This identifies how strongly the final forecast responds to changes in annual growth.

A more comprehensive model could separately vary pricing, customer penetration, retention, market share and customer expenditure.

## 9. Python Implementation

The Python file implements a complete market simulation engine.

Its main components are:

| Component | Responsibility |
|---|---|
| `MarketSegment` | Validates and calculates segment-level market size |
| `MarketObservation` | Represents historical revenue |
| `MarketAnalyzer` | Calculates market metrics and forecasts |
| `MarketMetrics` | Stores consolidated analytical results |
| `save_json` | Exports structured analytical results |
| `save_csv` | Exports segment information |

Dataclasses provide structured domain records, while enums represent market development stages.

Dictionaries and lists support reporting, aggregation and forecast generation.

The implementation includes assertions for market-size hierarchy, forecast length, invalid percentages and missing segment data.

Output files are written to `market_analysis_output`.

The JSON report contains market size, historical growth, forecasts, attractiveness, scenarios and trends.

The CSV file contains segment-level calculations.

The implementation uses standard-library components and does not require third-party packages.

## 10. JavaScript Implementation

The JavaScript implementation emphasizes asynchronous report processing and event-driven architecture.

Its components include:

| Component | Responsibility |
|---|---|
| `MarketSegment` | Immutable segment data and market calculations |
| `MarketDataset` | Historical observations and CAGR |
| `MarketEventBus` | Event publication and reporting |
| `MarketPolicy` | Weighted attractiveness evaluation |
| `MarketAnalyzer` | Market intelligence calculations |
| `MarketReportService` | Asynchronous report persistence |

The event system publishes `market.report.generated` when a report is created.

This separates analytical processing from downstream reporting activities.

The persistence service uses asynchronous filesystem operations and a temporary file before replacing the final report.

This reduces the risk of leaving a partially written report after a failed export.

JavaScript `Map` objects store scoring weights and components, while `Set` objects support uniqueness checks.

The implementation uses Node.js built-in modules and requires no npm dependencies.

## 11. C++17 Implementation

The C++ implementation focuses on domain modeling, validation and efficient analytical calculations.

Its principal structures are:

| Component | Responsibility |
|---|---|
| `Observation` | Historical market observation |
| `MarketSegment` | Segment-level market economics |
| `MarketSize` | Aggregated TAM, SAM and SOM |
| `AttractivenessResult` | Weighted evaluation result |
| `Scenario` | Conditional forecast |
| `MarketDataset` | Historical data validation |
| `MarketGovernanceEngine` | Analytical calculation and reporting |

The implementation uses STL containers, sorting algorithms and associative maps.

Market segments are ordered by SAM to support prioritization.

The attractiveness engine maintains explicit criterion weights and normalized scores.

Exceptions provide controlled failure handling for invalid inputs and unsupported analytical conditions.

The program uses C++17 standard-library functionality without external dependencies.

Its calculations are suitable for extension to larger market datasets, although production-scale analytical systems would require additional data-storage, precision and parallel-processing considerations.

## 12. Java 17 Implementation

The Java implementation follows an enterprise-oriented service architecture.

It separates domain records, analytical services, policy evaluation and report persistence.

| Component | Responsibility |
|---|---|
| `MarketSegment` | Immutable segment model |
| `Observation` | Validated historical data |
| `MarketDataset` | Historical observation management |
| `ScoringPolicy` | Evaluation policy contract |
| `StrategicAttractivenessPolicy` | Classification rules and weights |
| `MarketAnalysisService` | Market calculations and forecasting |
| `ReportRepository` | Report persistence |

Java records provide immutable data structures for segments, observations, scenarios, forecasts and consolidated reports.

The `ScoringPolicy` interface separates evaluation rules from analytical calculations.

The service layer coordinates market-size estimation, historical growth, forecasts and attractiveness scoring.

Custom exceptions distinguish validation failures from other market-analysis errors.

The report repository writes JSON output using temporary-file replacement.

The implementation uses Java 17 standard-library features without third-party dependencies.

## 13. PostgreSQL Implementation

The PostgreSQL script provides a relational foundation for persistent market intelligence.

The database schema is named `market_intelligence`.

### 13.1 Relational Model

The principal entities are:

| Table | Purpose |
|---|---|
| `markets` | Market master records |
| `market_segments` | Customer segments and size assumptions |
| `market_observations` | Historical revenue |
| `competitors` | Competitive intelligence |
| `market_trends` | Market trend observations |
| `attractiveness_policies` | Evaluation policies |
| `policy_criteria` | Scoring weights |
| `market_evaluations` | Consolidated evaluation results |
| `evaluation_scores` | Criterion-level evaluation results |
| `market_forecasts` | Forecasts and scenarios |
| `market_audit_log` | Analytical activity records |

Primary keys provide entity identity.

Foreign keys preserve relationships between markets, segments, observations, policies, evaluations and forecasts.

Unique constraints prevent duplicate market years, segment names and competitor names within the same market.

Check constraints enforce valid percentages, market-size relationships and non-negative revenue.

### 13.2 Database Functions

The SQL implementation includes:

- `calculate_market_size()`
- `calculate_historical_cagr()`
- `calculate_forecast_growth()`

These functions centralize calculations and reduce duplicated SQL logic.

### 13.3 Stored Procedures

`evaluate_market()` performs the following operations:

1. Validates market existence.
2. Checks whether the selected policy is active.
3. Validates the total scoring weight.
4. Calculates TAM, SAM and SOM.
5. Calculates historical CAGR.
6. Calculates weighted segment growth.
7. Evaluates the scoring criteria.
8. Assigns an attractiveness classification.
9. Saves the evaluation.
10. Saves criterion-level results and audit information.

`generate_market_forecasts()` creates pessimistic, base and optimistic projections.

Its upsert operation allows an existing forecast to be recalculated for the same evaluation, year and scenario.

### 13.4 Triggers

The timestamp trigger maintains the market's update time.

The audit trigger records market insertions and updates.

These mechanisms preserve operational history without requiring each application operation to manually create the corresponding audit record.

### 13.5 Reporting Views

`market_analysis_dashboard` presents the latest evaluation for each market.

`market_segment_dashboard` exposes segment-level TAM, SAM and SOM alongside growth and competition.

The SQL script also includes retrieval, aggregation, validation, competitor analysis, trend reporting and scenario comparison queries.

## 14. Relationships Between the Five Implementations

The five source implementations use the same core analytical domain but emphasize different engineering requirements.

| Implementation | Primary perspective | Main strength |
|---|---|---|
| Python | Analytical simulation | Flexible calculations and reporting |
| JavaScript | Event-driven processing | Asynchronous report generation |
| C++17 | Computational engine | Explicit domain modeling and STL |
| Java 17 | Enterprise architecture | Service and policy separation |
| PostgreSQL | Relational data management | Persistence, constraints and aggregation |

Their common analytical workflow is:

Market Definition
    |
    v
Customer Segmentation
    |
    v
TAM / SAM / SOM
    |
    v
Historical Market Data
    |
    v
Growth Estimation
    |
    v
Forecasting
    |
    v
Competitive Analysis
    |
    v
Attractiveness Evaluation
    |
    v
Trend and Scenario Analysis
    |
    v
Market Intelligence Report

The calculations are deliberately implemented in each language rather than requiring one implementation to call another.

The five implementations can therefore be executed independently.

## 15. Validation, Reliability and Security

Market analysis depends on the quality and consistency of its underlying assumptions.

The implementations enforce several validation rules:

- Customer counts cannot be negative.
- Annual spending cannot be negative.
- Addressable, serviceable and obtainable percentages must fall between zero and one.
- Competitive intensity must fall between zero and one.
- Annual growth must exceed negative 100%.
- Historical observation years must be unique.
- Historical CAGR requires a positive initial value.
- Forecast horizons must remain within defined limits.
- Market-size calculations must preserve the TAM, SAM and SOM hierarchy.
- Attractiveness weights must total 100%.

The database applies constraints directly to stored records, providing protection beyond application-level validation.

The database uses transactional processing for market evaluation and forecast generation.

The report-writing implementations use temporary-file replacement to reduce incomplete output risks.

For production deployment, market datasets should also include:

- Source identification.
- Collection dates.
- Geographic definitions.
- Currency conversion methodology.
- Inflation treatment.
- Evidence confidence.
- Historical revisions.
- Assumption ownership.
- Access-control policies.
- Data-retention requirements.

Market information may contain commercially sensitive information. Database access should follow least-privilege principles, and application services should use parameterized SQL rather than constructing queries from untrusted input.

The demonstration database uses a synthetic dataset and does not implement authentication or production role provisioning.

## 16. Performance and Analytical Limitations

The principal calculations operate in linear time relative to the number of market segments or observations.

| Operation | Expected complexity |
|---|---|
| Market-size aggregation | O(n) |
| Weighted growth | O(n) |
| Historical CAGR | O(1) after endpoint retrieval |
| Segment sorting | O(n log n) |
| Forecast generation | O(y) |
| Attractiveness evaluation | O(n) |
| Trend classification | O(t) |

Where:

- \(n\) = Number of market segments.
- \(y\) = Number of forecast years.
- \(t\) = Number of trend records.

Database indexes support market-based retrieval, historical observation access, segment filtering and forecast reporting.

The demonstration scoring model has several limitations:

1. It uses assumed customer counts and annual expenditure.
2. It assumes consistent growth rates within each segment.
3. It uses weighted average growth rather than a detailed market-mix model.
4. It does not independently estimate inflation or exchange-rate effects.
5. It does not model price elasticity or demand curves.
6. It does not calculate profitability or discounted cash flow.
7. It does not assign probability distributions to scenarios.
8. Its attractiveness thresholds are illustrative.
9. It does not independently verify market evidence.
10. It does not account for all regulatory, geopolitical or supply-side constraints.

These limitations distinguish an analytical demonstration from a validated commercial market study.

## 17. Execution Requirements

| File | Runtime | Execution |
|---|---|---|
| Python | Python 3.10+ | Run the Python script |
| JavaScript | Node.js 18+ | Run the JavaScript file |
| C++17 | C++17 compiler | Compile and execute the program |
| Java | Java 17 | Compile and execute `MarketAnalysis.java` |
| PostgreSQL | PostgreSQL 14+ | Execute the SQL script using a PostgreSQL client |

The Python and JavaScript programs generate JSON and CSV or JSON reports in `market_analysis_output`.

The C++ program prints its analytical report to standard output.

The Java program generates a JSON report in `market_analysis_output`.

The PostgreSQL implementation creates the `market_intelligence` schema, its associated objects, demonstration records and analytical results.

The implementations are independently executable and use synthetic data so that the calculations can be inspected without requiring access to an external commercial market database.
