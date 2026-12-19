#!/usr/bin/env python3
"""Day 115: Inventory control using EOQ, safety stock, and reorder point."""
import math
def main():
    # D=annual demand, S=order cost, H=annual holding cost per unit.
    # z=1.65 is an illustrative service factor; lead time and demand are in days.
    items=[("A",12000,40,12,7,500,20,350),("B",6000,20,8,14,500,25,200)]
    z=1.65
    print("SUPPLY CHAIN ANALYTICS | Replenishment parameters")
    for sku,D,daily_mean,daily_sd,lead,S,H,stock in items:
        if min(D,daily_mean,daily_sd,lead,S,H,stock)<0 or H==0 or lead==0:
            raise ValueError("Demand, lead time, costs, and stock must be valid non-negative values.")
        eoq=math.sqrt(2*D*S/H)
        safety=z*daily_sd*math.sqrt(lead)
        rop=daily_mean*lead+safety
        cover=stock/daily_mean if daily_mean else float("inf")
        action="ORDER / REVIEW" if stock<=rop else "STOCK ABOVE REORDER POINT"
        print(f"SKU {sku}: EOQ={eoq:.1f} | safety_stock={safety:.1f} | ROP={rop:.1f} | cover={cover:.1f} days | {action}")
if __name__=="__main__": main()
