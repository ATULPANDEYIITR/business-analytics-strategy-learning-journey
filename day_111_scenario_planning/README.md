# Day 111: Scenario Planning

## Project overview
Scenario planning builds several plausible futures by changing a small number of important business assumptions. It helps management prepare actions for different conditions instead of relying on a single-point budget.

## Business problem
Sales volume, selling price, unit cost, and fixed costs can change at the same time. A plan that works in a strong market may create cash pressure in a weak market. This exercise calculates the financial consequence of three clearly named operating cases.

## Learning objectives
1. Define downside, base, and upside cases.
2. Separate assumptions from calculated outcomes.
3. Calculate revenue, variable cost, EBITDA proxy, and margin.
4. Identify indicators that show which scenario is emerging.
5. Link each scenario to a management response.

## Method and formulas
- Revenue = units * selling price.
- Variable cost = units * variable cost per unit.
- EBITDA proxy = revenue - variable cost - fixed cost.
- EBITDA margin = EBITDA proxy / revenue * 100, when revenue is non-zero.

The three cases are not probability-weighted. They are conditional planning views. Do not call them forecasts unless the assumptions have been supported by evidence.

## Demonstration assumptions
| Case | Units | Price | Variable cost/unit | Fixed cost |
|---|---:|---:|---:|---:|
| Downside | 850 | 95 | 60 | 22,000 |
| Base | 1,000 | 100 | 58 | 22,000 |
| Upside | 1,150 | 103 | 57 | 22,500 |

All values are synthetic and denominated in illustrative currency units.

## Files
- `day_111_scenario_planning.py`: Python calculation and input checks.
- `day_111_scenario_planning.js`: Node.js equivalent.
- `day_111_scenario_planning.cpp`: C++17 equivalent.
- `day_111_scenario_planning.java`: Java 17 equivalent.
- `day_111_scenario_planning.sql`: scenario table, constraints, and result query.
- `README.md`: business explanation and exercises.

## Run
```bash
python day_111_scenario_planning.py
node day_111_scenario_planning.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_111_scenario_planning.cpp -o scenario_planning
./scenario_planning
javac Day111ScenarioPlanning.java
java Day111ScenarioPlanning
psql -d your_database -f day_111_scenario_planning.sql
```

## Interpret the result
Use the downside case to assess liquidity and cost action, the base case to coordinate the normal operating plan, and the upside case to test supplier and capacity readiness. Select leading indicators such as order intake, discount rate, supplier quotation, labor availability, and utilization. Define a trigger threshold, response, owner, and review date for each case.

## Controls and quality checks
- Use the same currency, time period, and accounting definitions in every case.
- Check that volume and cost assumptions are non-negative.
- Explain why an assumption changes between cases.
- Reconcile model outputs with the approved budget before management use.
- Record the source, date, and owner for each assumption.

## Exercises
1. Add a severe downside case with a 20% volume reduction.
2. Add a price increase that also lowers volume and compare the combined result.
3. Define three early-warning triggers and assign a manager to each.
4. Explain which actions can be taken immediately and which require approval.

## Limitations
This is a static operating model. It omits working capital, tax, depreciation, financing, cash timing, and dependencies between assumptions. A real scenario plan should include operational capacity, competitor behavior, regulation, and a review process.

## Key takeaway
A scenario is valuable when management can recognize it early and has a practical response ready.
