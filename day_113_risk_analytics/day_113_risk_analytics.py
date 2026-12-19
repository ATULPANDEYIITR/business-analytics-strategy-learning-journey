#!/usr/bin/env python3
"""Day 113: Quantify inherent and residual expected loss in a risk register."""
def main():
    # Likelihood is an illustrative 1-5 scale; controls are expressed from 0 to 1.
    risks=[("Cyber incident",4,500000,0.40),("Supplier disruption",3,300000,0.50),
           ("Demand shock",2,250000,0.20),("Compliance failure",2,600000,0.30)]
    results=[]
    for name,likelihood,impact,control in risks:
        if likelihood not in range(1,6) or impact<0 or not 0<=control<=1:
            raise ValueError("Risk input outside allowed range.")
        inherent=likelihood/5*impact
        residual=inherent*(1-control)
        results.append((name,inherent,residual,control))
    results.sort(key=lambda row:row[2],reverse=True)
    print("RISK ANALYTICS | Prioritize residual exposure")
    for name,inherent,residual,control in results:
        print(f"{name:22s} inherent={inherent:,.0f} residual={residual:,.0f} control={control:.0%}")
if __name__=="__main__": main()
