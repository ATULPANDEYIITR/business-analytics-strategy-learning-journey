#!/usr/bin/env node
"use strict";

/*
 * Day 109: Prescriptive Analytics
 * Turn analytical estimates into an action recommendation by finding the most profitable feasible product mix under labor, material, and demand constraints.
 * This standalone Node.js program mirrors the business calculations in the
 * Python, C++17, Java 17, and PostgreSQL versions.
 */

function main() {
      const A = {profit: 40, labor: 2, material: 3, maxDemand: 50};
      const B = {profit: 30, labor: 1, material: 2, maxDemand: 70};
      const laborCapacity = 100, materialCapacity = 140;
      let best = null;
      // Exhaustive search makes the small integer optimization transparent and auditable.
      for (let a = 0; a <= A.maxDemand; a++) {
        for (let b = 0; b <= B.maxDemand; b++) {
          const labor = a * A.labor + b * B.labor;
          const material = a * A.material + b * B.material;
          if (labor <= laborCapacity && material <= materialCapacity) {
            const contribution = a * A.profit + b * B.profit;
            if (!best || contribution > best.contribution) best = {a, b, labor, material, contribution};
          }
        }
      }
      if (!best) throw new Error("No feasible production plan was found.");
      console.log("PRESCRIPTIVE ANALYTICS | Optimal product mix");
      console.log(`Product A: ${best.a} | Product B: ${best.b}`);
      console.log(`Contribution: ${best.contribution} | Labor: ${best.labor}/${laborCapacity}`);
      console.log(`Material: ${best.material}/${materialCapacity}`);
      console.log(`Unused labor: ${laborCapacity - best.labor} | Unused material: ${materialCapacity - best.material}`);
}

main();
