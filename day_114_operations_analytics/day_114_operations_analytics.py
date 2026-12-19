#!/usr/bin/env python3
"""Day 114: Process capacity, quality, and labor productivity metrics."""
def main():
    processes=[("Receiving",500,420,4,28),("Assembly",400,380,19,40),("Packaging",450,360,7,24)]
    metrics=[]
    print("OPERATIONS ANALYTICS | Shift performance")
    for name,capacity,output,defects,hours in processes:
        if capacity<=0 or not 0<=output<=capacity or not 0<=defects<=output or hours<=0:
            raise ValueError(f"Invalid process inputs: {name}")
        good=output-defects
        utilization=output/capacity*100
        yield_pct=0 if output==0 else good/output*100
        productivity=good/hours
        metrics.append((name,utilization,yield_pct,productivity))
        print(f"{name:12s} utilization={utilization:.2f}% yield={yield_pct:.2f}% good_units/labor_hour={productivity:.2f}")
    print("Investigate highest utilization:",max(metrics,key=lambda r:r[1])[0])
if __name__=="__main__": main()
