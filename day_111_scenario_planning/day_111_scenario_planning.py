#!/usr/bin/env python3
"""Day 111: Scenario Planning. Compare downside, base, and upside futures."""
def main():
    scenarios = [
        ("Downside",850,95.0,60.0,22000.0),
        ("Base",1000,100.0,58.0,22000.0),
        ("Upside",1150,103.0,57.0,22500.0),
    ]
    print("SCENARIO PLANNING | Revenue and EBITDA proxy")
    for name, units, price, variable_cost, fixed_cost in scenarios:
        if min(units,price,variable_cost,fixed_cost) < 0:
            raise ValueError("Scenario assumptions cannot be negative.")
        revenue = units * price
        ebitda = revenue - units * variable_cost - fixed_cost
        margin = 0.0 if revenue == 0 else ebitda / revenue * 100
        print(f"{name:9s} revenue={revenue:,.0f} | EBITDA={ebitda:,.0f} | margin={margin:.2f}%")
    print("Triggers to monitor: order intake, realized price, supplier cost, and capacity.")
if __name__ == "__main__": main()
