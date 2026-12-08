# TAM, SAM & SOM: Market Sizing and Opportunity Estimation

## Project Description

This project implements a market sizing and opportunity estimation system using five independent technical implementations:

- Python market sizing and analytical simulation.
- JavaScript event-driven market model.
- C++17 market calculation engine.
- Java 17 enterprise market opportunity system.
- PostgreSQL relational market intelligence database.

The central objective is to estimate the commercial opportunity associated with a product, service, technology, or business model.

The system distinguishes the total theoretical market from the portion a business can serve and the portion it can realistically obtain.

The illustrative business case concerns enterprise cybersecurity software in India. All customer counts, revenues, penetration rates, competitive capture values, and industry market figures are demonstration assumptions rather than verified industry statistics.

## 1. Fundamental Market Sizing Concepts

### 1.1 Total Addressable Market (TAM)

Total Addressable Market represents the total annual revenue opportunity if the relevant product or service could serve the entire defined market.

TAM is based on a clearly specified market definition, product category, customer population, geographic scope, and measurement period.

The bottom-up calculation is:

TAM = Total Eligible Market Customers × Annual Revenue per Customer

For multiple customer segments:

TAM = Σ (Customers in Segment × Annual Revenue per Customer)

Example:

| Customer segment | Customers | Annual revenue per customer | TAM |
|---|---:|---:|---:|
| Large enterprises | 5,000 | $24,000 | $120,000,000 |
| Mid-market | 25,000 | $6,000 | $150,000,000 |
| Small businesses | 80,000 | $1,200 | $96,000,000 |
| Consumers | 500,000 | $60 | $30,000,000 |
| Total | 610,000 | | $396,000,000 |

This example assumes the segments are mutually exclusive and use consistent annual revenue definitions.

TAM describes the market boundary. It does not imply that every customer can purchase the product or that one company can capture the entire market.

### 1.2 Serviceable Available Market (SAM)

Serviceable Available Market represents the portion of TAM that a particular business can serve through its actual product capabilities, geographical coverage, customer eligibility, distribution arrangements, and operating constraints.

A simplified calculation is:

SAM = TAM × Geographic Share × Product Eligibility Share

For example:

- TAM: $2,000,000,000
- Geographic serviceability: 60%
- Product eligibility: 75%

SAM = $2,000,000,000 × 0.60 × 0.75

SAM = $900,000,000

SAM must reflect actual serviceability rather than an arbitrary reduction in TAM.

Product restrictions, regulatory requirements, language support, technical compatibility, customer size, and distribution capacity can influence serviceability.

### 1.3 Serviceable Obtainable Market (SOM)

Serviceable Obtainable Market represents the portion of SAM that a company can realistically acquire within a specified period.

It incorporates factors such as:

- Customer adoption.
- Sales capacity.
- Competitive positioning.
- Distribution effectiveness.
- Pricing.
- Customer acquisition.
- Market penetration.
- Implementation capacity.

A simplified formula is:

SOM = SAM × Expected Penetration Rate × Competitive Capture Share

For example:

- SAM: $900,000,000
- Expected annual penetration: 8%
- Competitive capture: 25%

SOM = $900,000,000 × 0.08 × 0.25

SOM = $18,000,000

This is a modeled annual obtainable revenue opportunity, not guaranteed revenue.

The period represented by penetration must be stated explicitly. A one-year SOM should not be presented as a five-year cumulative revenue figure.

## 2. Relationship Between TAM, SAM and SOM

The relationship is hierarchical.

TAM
 |
 | Geographic and product restrictions
 v
SAM
 |
 | Adoption, competition and execution constraints
 v
SOM

The fundamental validation rule is:

`0 <= SOM <= SAM <= TAM`

| Measure | Main question | Primary constraints |
|---|---|---|
| TAM | How large is the defined market? | Market definition and customer spending |
| SAM | Which part can the business serve? | Geography, product and eligibility |
| SOM | Which part can the business realistically capture? | Adoption, competition and execution |

These measures are related but are not interchangeable.

## 3. Market Sizing Methodologies

### 3.1 Top-Down Market Sizing

Top-down estimation begins with an externally measured market size.

The external market figure is reduced using serviceability and product eligibility assumptions.

Calculation:

TAM = External Industry Market Revenue

SAM = TAM × Geographic Share × Product Eligibility Share

SOM = SAM × Penetration Rate × Competitive Capture

Typical evidence includes:

- Industry revenue reports.
- Government economic statistics.
- Regulatory publications.
- Industry association datasets.
- Published company reports.
- Market research datasets.

The principal limitation is dependence on the quality and definition of the external market figure.

A broad industry report may include products, customer categories, or geographies that are outside the actual business opportunity.

### 3.2 Bottom-Up Market Sizing

Bottom-up estimation starts with identifiable customer populations and their expected spending.

Calculation:

TAM = Σ (Segment Customer Count × Annual Revenue per Customer)

For SAM, each segment is adjusted according to serviceability and product eligibility.

For SOM, additional adoption and competitive capture assumptions are applied.

The method is useful when customer counts, pricing, annual contract values, and target segments can be estimated independently.

Its main limitation is incomplete customer data, inaccurate revenue assumptions, and potential double counting.

### 3.3 Hybrid Market Sizing

Hybrid estimation reconciles top-down and bottom-up estimates.

The implementation uses a weighted calculation:

Hybrid TAM = (Top-Down TAM × Weight) + (Bottom-Up TAM × Remaining Weight)

The same reconciliation approach is applied to SAM and SOM.

For example, a 50% top-down weight gives equal numerical contribution to both methods.

A weighted estimate is not automatically more accurate. Both approaches must use compatible market definitions, currencies, periods, and customer populations.

## 4. Customer Segmentation

The implementations use four distinct customer segments.

| Segment | Typical characteristics | Commercial considerations |
|---|---|---|
| Enterprise | Large organizations | High contract value, longer sales cycles |
| Mid-market | Medium-sized organizations | Moderate contract value and implementation requirements |
| Small business | Smaller commercial entities | Lower contract value and scalable acquisition |
| Consumer | Individual purchasers | Large populations and potentially lower revenue per customer |

Segmentation improves estimation because different customers have different:

- Annual spending.
- Adoption rates.
- Purchasing cycles.
- Regulatory requirements.
- Product requirements.
- Competitive alternatives.
- Acquisition costs.

The implementation stores segment-specific adoption and competitive capture values.

A segment that is excluded from the product definition contributes no SAM or SOM.

### Double-Counting Prevention

Customer categories must be mutually exclusive when their values are aggregated.

For example, an enterprise counted in a general business population must not be counted again in a separate enterprise population.

The same principle applies to:

- Geographic populations.
- Product categories.
- Subsidiaries.
- Individual users.
- Corporate accounts.
- Multiple industry classifications.

Customer-level identifiers, segment ownership rules, and documented classification criteria improve data integrity.

## 5. Market Assumptions and Eligibility

Market estimates depend on explicit assumptions.

| Assumption | Meaning | Valid range |
|---|---|---|
| Geographic share | Proportion of TAM within the serviceable geography | 0 to 1 |
| Product eligibility | Proportion suitable for the product | 0 to 1 |
| Penetration rate | Proportion expected to be acquired during the period | 0 to 1 |
| Competitive capture | Expected share of obtainable demand | 0 to 1 |
| Adoption rate | Expected segment-level customer adoption | 0 to 1 |
| Growth rate | Annual market growth or contraction | -1 to 10 |
| Confidence score | Assessment of supporting evidence quality | 0 to 1 |

These are modeling assumptions rather than universal industry constants.

A confidence score describes the quality of evidence supporting an estimate. It is not equivalent to a probability that the estimate will occur.

### Geographic Serviceability

A business may have access to some countries but not others.

Relevant restrictions include:

- Licensing.
- Regulatory requirements.
- Data residency.
- Local distribution.
- Language support.
- Infrastructure availability.
- Tax and legal requirements.

The PostgreSQL implementation maintains a separate geography table for this purpose.

### Product Eligibility

A customer may exist within the market but may not be able to use the product.

For example, a cybersecurity product designed for large organizations may not be commercially or technically suitable for individual consumers.

Product eligibility prevents irrelevant populations from inflating SAM.

## 6. Growth Forecasting

Market forecasts estimate future market values using an annual compound growth assumption.

The calculation is:

Future Market Size = Current Market Size × (1 + Annual Growth Rate)^Number of Years

For example:

- Initial market: $396,000,000
- Annual growth: 12%
- Forecast period: 5 years

The same compound growth calculation is implemented in all four programming languages.

The forecast assumes a constant growth rate. Actual market growth may vary because of:

- Economic conditions.
- New regulations.
- Technology adoption.
- Price changes.
- Market saturation.
- New competitors.
- Changes in customer demand.

A constant compound growth rate is therefore a forecasting assumption rather than a guarantee.

## 7. Scenario Analysis

Scenario analysis evaluates how market opportunity changes under different operating conditions.

The three implemented scenarios are:

| Scenario | Multiplier | Interpretation |
|---|---:|---|
| Conservative | 0.70 | Lower estimated opportunity |
| Base | 1.00 | Reference estimate |
| Optimistic | 1.15 | Higher estimated opportunity |

Scenario analysis supports strategic planning where market information is incomplete.

The scenario multipliers are illustrative and should be replaced with independently justified assumptions.

A valid scenario must maintain:

`SOM <= SAM <= TAM`

When changing assumptions independently, the same underlying market definition must be retained.

## 8. Sensitivity Analysis

Sensitivity analysis identifies assumptions that have the greatest influence on market opportunity.

The implementations evaluate changes to:

- Geographic serviceability.
- Product eligibility.
- Penetration.
- Competitive capture.

For example, penetration values of 4%, 6%, 8%, 10%, and 12% can be evaluated while keeping other assumptions constant.

The resulting SOM values reveal the effect of penetration uncertainty.

Sensitivity analysis is useful for identifying:

- Critical assumptions.
- Commercial constraints.
- Data gaps.
- High-impact market risks.
- Variables requiring better research.

The analysis changes one assumption at a time. It does not automatically account for correlations between assumptions.

## 9. Uncertainty and Monte Carlo Simulation

The Python implementation includes a Monte Carlo simulation.

The simulation repeatedly samples geographic serviceability, product eligibility, penetration, and competitive capture from bounded uniform distributions.

Each iteration calculates:

`SOM = TAM × Geographic Share × Eligibility Share × Penetration × Competitive Capture`

The output includes:

- Mean SOM.
- Median SOM.
- Minimum SOM.
- Maximum SOM.
- 10th percentile.
- 90th percentile.
- Standard deviation.

The percentile range illustrates the distribution produced by the selected assumptions.

The uniform distributions are illustrative. They should not be interpreted as empirically established probability distributions.

A production probabilistic model should use evidence-based distributions, documented dependencies, and appropriate validation.

## 10. Python Implementation

The Python implementation provides the main analytical model.

### Domain Structures

`MarketAssumptions` stores market-level assumptions.

`CustomerSegmentData` defines individual customer populations and their commercial characteristics.

`MarketEstimate` stores the resulting TAM, SAM, SOM, eligible customer count, and obtainable customer estimate.

`MarketModel` coordinates market data and calculations.

### Calculation Methods

| Method | Purpose |
|---|---|
| `top_down()` | Uses externally measured market revenue |
| `bottom_up()` | Calculates market value from customer segments |
| `hybrid()` | Reconciles both estimation methods |
| `segment_report()` | Calculates segment-level opportunity |
| `forecast()` | Projects market growth |
| `scenario_analysis()` | Evaluates alternative market conditions |
| `sensitivity_analysis()` | Tests individual assumption changes |
| `monte_carlo_simulation()` | Evaluates bounded assumption uncertainty |
| `export_report()` | Produces a JSON report |

The implementation uses dataclasses, enums, type annotations, custom exceptions, dictionaries, lists, and standard-library functionality.

The model validates duplicate segment identifiers, invalid customer counts, non-finite revenues, and assumption ranges.

The Monte Carlo process uses a fixed random seed for reproducibility.

### Execution

Requirements:

- Python 3.10 or newer.
- No external packages.

The script calculates all three market estimates, displays customer segment contributions, evaluates scenarios, performs sensitivity analysis, executes a Monte Carlo simulation, generates a five-year forecast, and exports a JSON report.

## 11. JavaScript Implementation

The JavaScript implementation provides an event-driven market management architecture.

### Main Components

| Component | Responsibility |
|---|---|
| `MarketSegment` | Validates and stores customer segments |
| `MarketAssumptions` | Stores immutable market assumptions |
| `MarketRepository` | Manages market state |
| `MarketCalculator` | Performs market calculations |
| `MarketDataProvider` | Retrieves external market information |
| `MarketReport` | Exports market analysis |

### Event-Driven Processing

The repository extends Node.js `EventEmitter`.

It publishes events when:

- A customer segment is registered.
- Market assumptions change.

This separates market state management from event consumers.

### Optimistic Concurrency

The repository maintains a model version.

An assumption update must supply the expected version. If another update has changed the market model, the operation is rejected.

This prevents stale updates from silently overwriting newer market assumptions.

### Asynchronous Market Data

`MarketDataProvider` accepts an asynchronous data acquisition function.

It validates the returned market revenue before the information enters the estimation workflow.

The reporting component uses exclusive file creation to prevent accidental replacement of an existing report.

### Execution

Requirements:

- Node.js 18 or newer.
- No npm dependencies.

The program demonstrates asynchronous data acquisition, event handling, segment analysis, market estimation, sensitivity analysis, forecasting, and JSON reporting.

## 12. C++17 Implementation

The C++ implementation provides a structured calculation engine using strongly typed domain models and STL containers.

### Main Structures

| Structure or class | Responsibility |
|---|---|
| `Segment` | Customer segment representation |
| `Assumptions` | Market assumption validation |
| `MarketEstimate` | Market estimation results |
| `MarketModel` | Market state and calculation engine |
| `ScenarioType` | Scenario classification |
| `SegmentType` | Customer classification |

### Engineering Decisions

The implementation uses:

- `enum class` for explicit domain types.
- `struct` for market data.
- `std::vector` for customer segments.
- `std::map` for identifier indexing and scenario ordering.
- `std::find` for validation.
- `std::pow` for compound growth calculations.
- Exceptions for invalid states.

The market model maintains an identifier index to reject duplicate customer segments.

The hybrid estimation method operates on independent top-down and bottom-up results.

Sensitivity analysis creates temporary market models rather than mutating the original model.

This avoids accidental changes to the reference assumptions.

### Complexity

Let:

- N represent the number of customer segments.
- K represent the number of sensitivity values.
- Y represent the forecast period.

| Operation | Approximate complexity |
|---|---|
| Register segment | O(log N) for map lookup, excluding vector growth |
| Bottom-up calculation | O(N) |
| Top-down calculation | O(N) for eligible customer counting |
| Segment reporting | O(N) |
| Sensitivity analysis | O(K × N) |
| Growth forecasting | O(Y) |

The implementation uses double-precision floating-point values. Financial applications requiring exact decimal arithmetic should use an appropriate decimal representation or scaled integer currency values.

### Compilation

The source requires a C++17-compatible compiler.

Compilation command:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic market_sizing.cpp -o market_sizing`

Execution:

`./market_sizing`

## 13. Java 17 Implementation

The Java implementation models market opportunity estimation as an enterprise application.

### Domain Types

Java records represent immutable data structures:

- `MarketAssumptions`
- `CustomerSegment`
- `MarketEstimate`
- `SegmentReport`
- `Forecast`
- `AuditEvent`

Enums provide controlled classification for:

- Customer segments.
- Estimation methods.
- Market scenarios.

### Enterprise Components

`MarketRegistry` manages market data and model versions.

`MarketEstimator` implements the estimation algorithms.

`MarketPolicy` defines customer eligibility.

`ProductMarketPolicy` determines whether a segment qualifies for the modeled product.

`ScenarioManager` evaluates alternative commercial scenarios.

### Auditability

Market registration and assumption changes produce audit events containing:

- Event timestamp.
- Event type.
- Model version.
- Event details.

The model uses synchronized methods to protect registry updates within a shared Java process.

The registry returns immutable snapshots of its collections.

### Policy Separation

Eligibility is implemented independently from estimation.

This allows product qualification rules to be changed without rewriting the mathematical calculation methods.

For example, an enterprise-only product could use a different market policy from a product intended for both enterprises and mid-market customers.

### Compilation

Requirements:

- Java 17.
- No third-party libraries.

Compilation:

`javac MarketOpportunitySystem.java`

Execution:

`java MarketOpportunitySystem`

## 14. PostgreSQL Database Architecture

The PostgreSQL implementation provides a relational data model for persistent market intelligence.

### Database Schema

All application objects are contained in the `market_intelligence` schema.

| Table | Purpose |
|---|---|
| `markets` | Market master information |
| `market_geographies` | Geographic serviceability |
| `customer_segments` | Customer populations and revenue assumptions |
| `market_assumptions` | Versioned market assumptions |
| `market_estimates` | TAM, SAM and SOM results |
| `segment_estimates` | Segment-level calculations |
| `scenario_estimates` | Scenario-specific market values |
| `market_forecasts` | Future market projections |
| `market_audit_log` | Market change history |

### Relational Structure

Markets
  |
  +-- Market Geographies
  |       |
  |       +-- Customer Segments
  |
  +-- Market Assumptions
  |       |
  |       +-- Market Estimates
  |               |
  |               +-- Segment Estimates
  |               |
  |               +-- Scenario Estimates
  |               |
  |               +-- Market Forecasts
  |
  +-- Audit Log

### Data Integrity

The database uses:

- Primary keys.
- Foreign keys.
- Unique constraints.
- Check constraints.
- Indexes.
- Enum types.
- Trigger functions.
- Stored procedures.
- Transaction management.

Important constraints ensure that:

- Customer counts are nonnegative.
- Annual revenue is nonnegative.
- Adoption rates remain between zero and one.
- Market shares remain within valid ranges.
- SOM does not exceed SAM.
- SAM does not exceed TAM.
- Forecast periods remain within defined limits.

### Assumption Versioning

Each assumption record has a version number.

A new assumption set can be added without overwriting the historical baseline.

Every estimate references the exact assumption record used during its calculation.

This allows historical estimates to remain reproducible after market assumptions change.

### Market Estimation Function

`calculate_market_estimate()` accepts:

- Market identifier.
- Assumption identifier.
- Estimation method.
- External TAM.
- Top-down weighting.

It calculates the selected market estimate and persists both the overall result and segment-level results.

### Scenario Procedure

`generate_market_scenarios()` creates conservative, base, and optimistic projections.

It uses conflict handling to update an existing scenario rather than creating duplicate scenario records.

### Forecast Procedure

`generate_market_forecast()` generates annual market projections.

It stores TAM, SAM, and SOM for each forecast year.

### Reporting Views

`market_opportunity_report` combines market estimates with their underlying market and assumption records.

`segment_opportunity_report` provides segment-level commercial information.

### Performance Considerations

Indexes support:

- Market-based retrieval.
- Segment classification.
- Geographic filtering.
- Assumption version retrieval.
- Estimate history.
- Audit history.

For large datasets, query plans should be examined using `EXPLAIN ANALYZE`.

The schema uses numeric columns for financial values to avoid relying on binary floating-point arithmetic for persisted currency calculations.

## 15. Cross-Language Implementation Comparison

| Technical capability | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Domain modeling | Dataclasses | Classes | Structs and classes | Records and classes | Relational tables |
| Segmentation | Lists and enums | Maps and objects | STL containers | Collections | Relational queries |
| Market calculations | Functions and methods | Calculator class | Market engine | Estimation service | PL/pgSQL function |
| Validation | Exceptions | Custom errors | Exceptions | Custom exceptions | Constraints |
| State management | Market model | Versioned repository | Market model | Market registry | Transactions |
| Scenario analysis | Scenario method | Scenario evaluation | Scenario map | Scenario manager | Stored procedure |
| Sensitivity | Parameter variation | Parameter evaluation | Temporary models | Temporary registries | Query-based analysis |
| Forecasting | Compound growth | Compound growth | Compound growth | Compound growth | Stored procedure |
| Reporting | JSON | JSON | Console | Console and audit | Views and queries |
| Persistence | JSON file | JSON file | In-memory | In-memory | Relational database |

## 16. Practical Market Sizing Workflow

A defensible market sizing exercise follows this sequence:

1. Define the product and its commercial use case.
2. Specify the market boundary.
3. Select the measurement period and currency.
4. Identify target geographies.
5. Identify mutually exclusive customer segments.
6. Estimate customer populations.
7. Establish annual revenue per customer.
8. Calculate bottom-up TAM.
9. Obtain and validate external market data.
10. Calculate top-down TAM.
11. Define geographic serviceability.
12. Establish product eligibility.
13. Calculate SAM.
14. Estimate penetration and competitive capture.
15. Calculate SOM.
16. Evaluate conservative, base, and optimistic scenarios.
17. Test sensitivity to major assumptions.
18. Forecast future market values.
19. Record data sources and confidence assessments.
20. Preserve the assumptions and results for future comparison.

## 17. Data Quality and Research Requirements

Market sizing is only as reliable as its underlying evidence.

Each input should have a traceable source and a defined measurement date.

A useful market evidence register contains:

| Field | Description |
|---|---|
| Source identifier | Unique evidence record |
| Source name | Publication or dataset name |
| Publication date | Date of source publication |
| Observation period | Period represented by the data |
| Geographic scope | Country or region |
| Industry definition | Market category covered |
| Customer definition | Population represented |
| Revenue metric | Annual spending or contract value |
| Currency | Currency used |
| Collection method | Survey, administrative data, or reported revenue |
| Confidence | Evidence quality assessment |
| Limitations | Coverage and measurement limitations |

Important research risks include:

- Outdated industry reports.
- Inconsistent market definitions.
- Overlapping customer populations.
- Revenue and transaction-value confusion.
- Currency inconsistencies.
- Double counting.
- Unverified adoption assumptions.
- Incorrect competitive share estimates.
- Confusion between annual and cumulative revenue.
- Treating forecast values as actual market revenue.

## 18. Limitations and Interpretation

The five implementations are analytical learning systems rather than verified market research databases.

Their sample values are illustrative.

The simplified estimation models assume that serviceability and eligibility factors can be applied consistently to the relevant market population.

In reality, these factors may differ substantially between customer segments and geographies.

The hybrid model combines two estimates numerically. It does not independently resolve differences in market definitions or eliminate errors in the underlying data.

The scenario models use predefined multipliers rather than statistically estimated probabilities.

The Python Monte Carlo simulation uses bounded uniform distributions and does not model correlation between market assumptions.

The JavaScript and Java repositories maintain application-level state rather than providing distributed, multi-user persistence.

The C++ implementation uses floating-point arithmetic and in-memory data structures.

The PostgreSQL implementation provides persistent relational calculations, but its sample records are not independently verified market observations. Production deployment also requires database roles, controlled permissions, source documentation, currency conversion rules, and operational backup policies.

A market sizing result should always be interpreted alongside its assumptions, measurement period, evidence quality, customer definition, and calculation methodology.

## 19. Core Analytical Distinctions

| Concept | Meaning |
|---|---|
| Market size | Total value of a defined market |
| TAM | Entire defined addressable market |
| SAM | Portion serviceable by the business |
| SOM | Portion realistically obtainable |
| Market share | Company's realized proportion of market activity or revenue |
| Penetration | Proportion of the relevant market population or opportunity acquired |
| Adoption rate | Expected customer uptake |
| Competitive capture | Share expected to be captured against competitors |
| CAGR | Compound annual growth rate |
| Top-down estimation | Starts with external market measurements |
| Bottom-up estimation | Starts with customer-level or segment-level economics |
| Hybrid estimation | Reconciles independently developed estimates |
| Sensitivity analysis | Measures the effect of changing assumptions |
| Scenario analysis | Compares alternative sets of market conditions |
| Forecasting | Projects market values into future periods |

The essential distinction is that TAM defines the market, SAM defines the serviceable opportunity, and SOM estimates the realistically obtainable opportunity within a specified period.
