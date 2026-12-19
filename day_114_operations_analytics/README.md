# Day 114: Operations Analytics

## Project overview
Operations analytics uses process data to explain throughput, resource usage, quality loss, and productivity. This exercise measures three connected operating processes and identifies the process with the highest capacity utilization for further investigation.

## Business problem
A production total does not explain where capacity is constrained or where defects reduce usable output. Managers need separate measures for utilization, yield, and labor productivity before deciding whether to change staffing, equipment, scheduling, training, or process design.

## Learning objectives
1. Define available capacity, actual output, defective units, and labor hours.
2. Calculate capacity utilization.
3. Calculate first-pass yield and good output.
4. Calculate labor productivity.
5. Identify a possible bottleneck without assuming utilization alone proves the cause.

## Formulas
- Good output = actual output - defective units.
- Capacity utilization = actual output / available capacity * 100.
- First-pass yield = good output / actual output * 100, when output is non-zero.
- Labor productivity = good output / labor hours.

The highest-utilization process is flagged for investigation. It is not automatically the only bottleneck in the full process flow.

## Demonstration data
| Process | Capacity | Actual output | Defects | Labor hours |
|---|---:|---:|---:|---:|
| Receiving | 500 | 420 | 4 | 28 |
| Assembly | 400 | 380 | 19 | 40 |
| Packaging | 450 | 360 | 7 | 24 |

Values represent a synthetic single-shift example.

## Files and run instructions
```bash
python day_114_operations_analytics.py
node day_114_operations_analytics.js
g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_114_operations_analytics.cpp -o operations_analytics
./operations_analytics
javac Day114OperationsAnalytics.java
java Day114OperationsAnalytics
psql -d your_database -f day_114_operations_analytics.sql
```

Each programming file is a standalone implementation. The SQL file creates a constrained process table and returns process metrics with a utilization ranking.

## Interpret the output
High utilization can indicate limited capacity, but sustained maximum utilization can create queues and make the process vulnerable to disruptions. Low yield points to quality loss. Low good-units-per-labor-hour can point to process design, training, equipment, layout, or scheduling issues. Investigate cycle time, downtime, work-in-process, changeovers, and downstream constraints before selecting an intervention.

## Quality checks
- Actual output cannot exceed the defined capacity in this simple model.
- Defective units cannot exceed actual output.
- Labor hours must be greater than zero.
- Use consistent shift lengths and units when comparing processes.
- Separate rework from first-pass good output if the business records it.

## Exercises
1. Add planned and unplanned downtime and calculate availability.
2. Add customer demand and compare process output with required throughput.
3. Measure rework and distinguish first-pass yield from final yield.
4. Add a second shift and compare productivity after adjusting for hours.

## Limitations
The example is a one-shift snapshot. It does not model product mix, machine availability, cycle-time distributions, worker safety, rework, queues, or constraints across several facilities. Do not use utilization as a standalone performance target.

## Key takeaway
Good operations decisions use capacity, quality, and productivity together and confirm the cause before changing the process.
