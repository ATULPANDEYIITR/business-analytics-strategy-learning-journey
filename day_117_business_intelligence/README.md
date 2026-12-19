# Day 117: Business Intelligence

## Project overview
Business Intelligence (BI) converts governed operational data into consistent reports and KPI scorecards. This project demonstrates a small direction-aware executive scorecard and a relational structure suitable for repeated reporting.

## Business problem
Different departments measure different outcomes. Revenue should generally increase, while operating cost should generally decrease. A BI dashboard that applies the same formula to every metric can mislabel performance. KPI definitions, targets, units, and desired direction must be stored with the data.

## Learning objectives
1. Explain the purpose of a BI data pipeline and reporting layer.
2. Define a KPI with owner, unit, target, and direction.
3. Calculate target attainment and period change.
4. Apply different logic to higher-is-better and lower-is-better measures.
5. Produce a consistent scorecard for management review.

## BI architecture
A typical BI flow has five layers:
1. **Sources:** ERP, CRM, finance, service, operations, and product systems.
2. **Ingestion:** scheduled or event-driven extraction with source timestamps.
3. **Storage and modeling:** validated staging data, shared dimensions, and fact tables.
4. **Semantic/KPI layer:** approved metric definitions, business rules, filters, and security.
5. **Presentation:** dashboards, management reports, alerts, and drill-down analysis.

This exercise implements the final KPI-calculation layer with a small demonstration snapshot. A production warehouse would normally separate date, department, and metric dimensions from periodic KPI facts.

## Formulas
- Higher-is-better favorable gap = actual - target.
- Lower-is-better favorable gap = target - actual.
- Higher-is-better attainment = actual / target * 100.
- Lower-is-better attainment = target / actual * 100.
- Period change = (actual / prior - 1) * 100.
- Status: On target at 100% attainment, Watch at 95–99.9%, and Gap below 95%.

The thresholds are examples. A company should define thresholds and escalation rules per KPI.

## Demonstration KPI data
| Department | KPI | Actual | Target | Prior | Direction |
|---|---|---:|---:|---:|---|
| Sales | Revenue (INR lakh) | 540 | 500 | 470 | Higher is better |
| Operations | On-time delivery (%) | 92 | 95 | 90 | Higher is better |
| Service | Customer satisfaction | 4.3 | 4.5 | 4.1 | Higher is better |
| Finance | Operating cost (INR lakh) | 390 | 400 | 410 | Lower is better |

All values are synthetic and are not actual organizational performance.

## Files and run instructions
```bash
python day_117_business_intelligence.py
node day_117_business_intelligence.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_117_business_intelligence.cpp -o business_intelligence
./business_intelligence
javac Day117BusinessIntelligence.java
java Day117BusinessIntelligence
psql -d your_database -f day_117_business_intelligence.sql
```

## Interpretation and management use
The scorecard identifies which metrics meet target and which need attention. Drill down from the KPI to the business process, segment, location, and time period before assigning corrective action. A status color is not an explanation: the report should show the actual value, target, prior value, unit, owner, and trend together.

## Data governance and quality
- Maintain a metric dictionary with a named owner and approved definition.
- Keep currency, time period, and aggregation rules consistent.
- Store data refresh time and source lineage.
- Prevent double counting across systems.
- Apply row-level access and protect confidential business information.
- Reconcile dashboard totals with the official source system.

## Exercises
1. Add KPI owner, refresh frequency, and source-system fields.
2. Add a reporting month and a history table.
3. Add a target threshold specific to each KPI.
4. Design a star schema with date, department, and metric dimensions.
5. Add a drill-down for one department's KPI.

## Limitations
This is an in-memory/static KPI snapshot, not a deployed BI platform. It does not implement ETL orchestration, incremental refresh, data lineage tooling, row-level security, semantic model management, or interactive visualization. Those controls are essential in a production environment.

## Key takeaway
BI is a governed decision system, not just a chart: metric definitions, data quality, refresh discipline, security, and accountable ownership make the reports trustworthy.
