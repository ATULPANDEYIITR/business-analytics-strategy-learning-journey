# Day 112: Sensitivity Analysis

## Project overview
Sensitivity analysis tests how much an output changes when one assumption changes. It helps a manager identify which inputs deserve better estimates, stronger controls, or contingency plans.

## Business problem
A profit forecast can depend on volume, price, unit cost, and fixed cost. Small errors in one input may cause a large change in the result. This exercise ranks the four drivers by how far operating profit moves when each is changed independently.

## Learning objectives
1. Establish a baseline model and define its inputs.
2. Apply low, base, and high values to one driver at a time.
3. Calculate the effect on the business output.
4. Rank drivers by the absolute impact range.
5. Explain why sensitivity is not the same as probability or forecast confidence.

## Method and formulas
Operating profit = volume * (selling price - variable cost per unit) - fixed cost.
For each driver, low = base * 0.90, base = base * 1.00, and high = base * 1.10. All other drivers remain unchanged. Impact range = high-case profit - low-case profit.

## Demonstration data
| Driver | Baseline |
|---|---:|
| Volume | 1,000 units |
| Selling price | 100 per unit |
| Variable cost | 58 per unit |
| Fixed cost | 22,000 |

The values and 10% changes are synthetic teaching assumptions.

## Files
- `day_112_sensitivity_analysis.py`: Python analysis and impact ranking.
- `day_112_sensitivity_analysis.js`: Node.js equivalent.
- `day_112_sensitivity_analysis.cpp`: C++17 equivalent.
- `day_112_sensitivity_analysis.java`: Java 17 equivalent.
- `day_112_sensitivity_analysis.sql`: baseline table and relational sensitivity query.
- `README.md`: method, business meaning, and practice tasks.

## Run commands
```bash
python day_112_sensitivity_analysis.py
node day_112_sensitivity_analysis.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_112_sensitivity_analysis.cpp -o sensitivity
./sensitivity
javac Day112SensitivityAnalysis.java
java Day112SensitivityAnalysis
psql -d your_database -f day_112_sensitivity_analysis.sql
```

## Interpretation
A large absolute impact range means the business result is sensitive to that driver under the tested range. Review the direction as well as magnitude. In this model, price and volume changes affect profit differently from unit and fixed-cost changes. Prioritize obtaining reliable data for the largest drivers, but also consider whether each driver can actually be influenced by management.

## Quality checks
- Keep the baseline assumptions unchanged during each one-at-a-time test.
- Confirm that all values use the same time period and currency.
- Prevent negative baseline values where the business definition disallows them.
- Check the formula independently with a hand calculation.
- Keep the selected change range visible and justified.

## Exercises
1. Change the tested range from plus/minus 10% to plus/minus 5% and 20%.
2. Add tax or commission as another driver.
3. Model price and volume moving together to demonstrate interaction.
4. Create a tornado chart from the ranked impact table.

## Limitations
One-at-a-time analysis cannot show interactions between drivers and does not assign probabilities to changes. A business may need scenario analysis or Monte Carlo simulation when several uncertain inputs move together. The tested range may not represent realistic market variation.

## Key takeaway
Sensitivity analysis identifies where the model is most exposed, but the tested range and assumptions must always accompany the ranking.
