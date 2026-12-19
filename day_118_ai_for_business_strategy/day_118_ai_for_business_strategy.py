#!/usr/bin/env python3
"""Day 118: Prioritize AI business use cases with value, feasibility, data, and risk."""
def main():
    # Scores are management workshop ratings from 1 (low) to 5 (high).
    cases=[
      ("Predictive churn prevention","Predictive",5,4,4,2),
      ("Demand forecasting","Predictive",4,4,5,2),
      ("GenAI service assistant","Generative",4,5,3,4),
      ("Automated pricing","Predictive",5,3,2,5),
    ]
    results=[]
    for name,kind,impact,feasibility,data,risk in cases:
        if any(v<1 or v>5 for v in (impact,feasibility,data,risk)): raise ValueError("Scores must be between 1 and 5.")
        score=.35*impact+.25*feasibility+.25*data-.15*risk
        gate="PILOT ONLY / CONTROL GAPS" if data<3 or risk>=4 else ("PRIORITIZE CONTROLLED PILOT" if score>=3.5 else "REASSESS VALUE CASE")
        results.append((name,kind,score,gate))
    results.sort(key=lambda r:r[2],reverse=True)
    print("AI FOR BUSINESS STRATEGY | Use-case portfolio")
    for name,kind,score,gate in results: print(f"{name:26s} {kind:10s} score={score:.2f} | {gate}")
if __name__=="__main__":main()
