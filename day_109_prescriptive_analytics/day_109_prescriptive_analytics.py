#!/usr/bin/env python3
"""
Day 109: Prescriptive Analytics
Turn analytical estimates into an action recommendation by finding the most profitable feasible product mix under labor, material, and demand constraints.

Standard-library-only implementation. The comments explain the business logic,
assumptions, validation checks, calculations, and interpretation.
"""

import math


def main():
        # Contribution and resource requirements for each product.
        products = {"A": {"profit": 40, "labor": 2, "material": 3, "max_demand": 50},
                    "B": {"profit": 30, "labor": 1, "material": 2, "max_demand": 70}}
        labor_capacity, material_capacity = 100, 140
        best = None
        # Enumerate integer production quantities; each candidate is checked against both constraints.
        for qty_a in range(products["A"]["max_demand"] + 1):
            for qty_b in range(products["B"]["max_demand"] + 1):
                labor = qty_a * products["A"]["labor"] + qty_b * products["B"]["labor"]
                material = qty_a * products["A"]["material"] + qty_b * products["B"]["material"]
                if labor <= labor_capacity and material <= material_capacity:
                    contribution = qty_a * products["A"]["profit"] + qty_b * products["B"]["profit"]
                    if best is None or contribution > best["contribution"]:
                        best = {"A": qty_a, "B": qty_b, "labor": labor,
                                "material": material, "contribution": contribution}
        if best is None:
            raise RuntimeError("No feasible production plan was found.")
        print("PRESCRIPTIVE ANALYTICS | Optimal product mix")
        print(f"Product A: {best['A']} units | Product B: {best['B']} units")
        print(f"Contribution: {best['contribution']} | Labor used: {best['labor']}/{labor_capacity}")
        print(f"Material used: {best['material']}/{material_capacity}")
        print(f"Unused labor: {labor_capacity - best['labor']} | Unused material: {material_capacity - best['material']}")
    
if __name__ == "__main__":
    main()
