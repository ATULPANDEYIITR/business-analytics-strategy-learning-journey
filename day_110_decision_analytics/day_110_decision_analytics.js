#!/usr/bin/env node
"use strict";
// Day 110: expected monetary value, outcome dispersion, and a transparent risk preference.
function main() {
  const probabilities = [0.25, 0.50, 0.25];
  const alternatives = {
    Conservative: [80, 100, 110],
    Balanced: [20, 110, 170],
    Aggressive: [-80, 120, 260]
  };
  if (probabilities.some(p => !Number.isFinite(p) || p < 0) ||
      Math.abs(probabilities.reduce((a,b) => a+b, 0) - 1) > 1e-9) {
    throw new Error("Probabilities must be finite, non-negative, and sum to one.");
  }
  const riskAversion = 0.25;
  const results = Object.entries(alternatives).map(([name, payoffs]) => {
    if (payoffs.length !== probabilities.length) throw new Error("Payoff/state count mismatch.");
    const emv = payoffs.reduce((s, x, i) => s + probabilities[i] * x, 0);
    const variance = payoffs.reduce((s, x, i) => s + probabilities[i] * (x-emv) ** 2, 0);
    const sd = Math.sqrt(variance);
    return {name, emv, sd, adjusted: emv - riskAversion * sd};
  });
  console.log("DECISION ANALYTICS | Expected payoff comparison");
  results.forEach(r => console.log(`${r.name}: EMV=${r.emv.toFixed(2)} | SD=${r.sd.toFixed(2)} | adjusted=${r.adjusted.toFixed(2)}`));
  results.sort((a,b) => b.adjusted-a.adjusted);
  console.log("Preferred under the stated risk preference:", results[0].name);
}
main();
