#!/usr/bin/env python3
"""Day 112: One-at-a-time sensitivity analysis for operating profit."""
def main():
    base={"volume":1000.0,"price":100.0,"variable_cost":58.0,"fixed_cost":22000.0}
    def profit(x): return x["volume"]*(x["price"]-x["variable_cost"])-x["fixed_cost"]
    if any(v<0 for v in base.values()): raise ValueError("Inputs must be non-negative.")
    rows=[]
    for driver in base:
        values=[]
        for factor in (0.90,1.00,1.10):
            case=base.copy(); case[driver]*=factor; values.append(profit(case))
        rows.append((driver,*values,values[2]-values[0]))
    rows.sort(key=lambda r:abs(r[4]),reverse=True)
    print(f"SENSITIVITY ANALYSIS | Base profit: {profit(base):,.2f}")
    for name,low,middle,high,impact in rows:
        print(f"{name:15s} low={low:10,.2f} base={middle:10,.2f} high={high:10,.2f} range={impact:10,.2f}")
if __name__=="__main__": main()
