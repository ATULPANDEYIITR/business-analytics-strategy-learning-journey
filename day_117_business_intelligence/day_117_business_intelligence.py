#!/usr/bin/env python3
"""Day 117: Build a compact BI KPI scorecard with direction-aware status."""
def main():
    # name, department, actual, target, prior-period value, higher-is-better
    kpis=[
      ("Revenue","Sales",540,500,470,True,"INR lakh"),
      ("On-time delivery","Operations",92,95,90,True,"%"),
      ("Customer satisfaction","Service",4.3,4.5,4.1,True,"score"),
      ("Operating cost","Finance",390,400,410,False,"INR lakh"),
    ]
    print("BUSINESS INTELLIGENCE | KPI scorecard")
    for name,dept,actual,target,prior,higher,unit in kpis:
        if target<=0 or prior<=0 or actual<0: raise ValueError("KPI values require valid non-negative inputs and positive targets.")
        favorable=(actual-target) if higher else (target-actual)
        attainment=(actual/target*100) if higher else (target/actual*100 if actual else float("inf"))
        trend=(actual/prior-1)*100
        status="ON TARGET" if attainment>=100 else ("WATCH" if attainment>=95 else "GAP")
        print(f"{dept:10s} {name:22s} actual={actual:g} {unit} | attainment={attainment:.1f}% | favorable_gap={favorable:+.2f} | trend={trend:+.1f}% | {status}")
if __name__=="__main__":main()
