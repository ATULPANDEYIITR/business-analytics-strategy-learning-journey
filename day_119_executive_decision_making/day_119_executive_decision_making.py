#!/usr/bin/env python3
"""Day 119: Rank strategic initiatives and turn scores into gated executive actions."""
def main():
    # Scores are 1-5; budget is illustrative INR lakh.
    initiatives=[
      ("Regional distribution expansion",5,5,3,3,4,70),
      ("Procurement workflow automation",4,4,4,5,4,35),
      ("New product tier",4,5,3,2,3,55),
      ("Customer retention program",5,4,4,4,5,25),
    ]
    rows=[]
    for name,fit,impact,confidence,readiness,urgency,budget in initiatives:
        if any(v<1 or v>5 for v in (fit,impact,confidence,readiness,urgency)) or budget<0:
            raise ValueError("Ratings must be 1-5 and budget cannot be negative.")
        score=.30*fit+.25*impact+.20*confidence+.15*readiness+.10*urgency
        if readiness<3 or budget>50: action="GATED: resolve readiness or funding"
        elif score>=4.0: action="APPROVE FOR EXECUTION PLAN"
        elif score>=3.5: action="PILOT / VALIDATE"
        else: action="DEFER / REWORK"
        rows.append((name,score,budget,action))
    rows.sort(key=lambda r:r[1],reverse=True)
    print("EXECUTIVE DECISION-MAKING | Initiative portfolio")
    for name,score,budget,action in rows: print(f"{name:32s} score={score:.2f} budget={budget:.1f} lakh | {action}")
if __name__=="__main__":main()
