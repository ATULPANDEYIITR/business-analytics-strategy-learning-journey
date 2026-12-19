#!/usr/bin/env node
"use strict";

/*
 * Day 108: Demand Forecasting
 * Estimate future product demand from historical observations using a transparent linear-trend forecast, then quantify in-sample forecast error.
 * This standalone Node.js program mirrors the business calculations in the
 * Python, C++17, Java 17, and PostgreSQL versions.
 */

function main() {
      const demand = [120, 125, 130, 128, 136, 142, 145, 151, 149, 158, 164, 170];
      if (demand.length < 3 || demand.some(v => !Number.isFinite(v) || v < 0)) {
        throw new Error("Demand must contain at least three non-negative finite values.");
      }
      const n = demand.length;
      const meanT = (n + 1) / 2;
      const meanY = demand.reduce((a, b) => a + b, 0) / n;
      let numerator = 0, denominator = 0;
      demand.forEach((y, i) => {
        const t = i + 1;
        numerator += (t - meanT) * (y - meanY);
        denominator += (t - meanT) ** 2;
      });
      if (denominator === 0) throw new Error("Historical periods must vary.");
      const slope = numerator / denominator;
      const intercept = meanY - slope * meanT;
      const fitted = demand.map((_, i) => intercept + slope * (i + 1));
      const mae = demand.reduce((s, y, i) => s + Math.abs(y - fitted[i]), 0) / n;
      const nonZero = demand.filter(y => y !== 0);
      const mape = nonZero.reduce((s, y, i) => {
        const originalIndex = demand.indexOf(y);
        return s + Math.abs(y - fitted[originalIndex]) / y;
      }, 0) / nonZero.length * 100;
      console.log("DEMAND FORECASTING | Linear trend");
      console.log(`Trend: demand = ${intercept.toFixed(2)} + ${slope.toFixed(2)} * period`);
      console.log(`MAE: ${mae.toFixed(2)} units | MAPE: ${mape.toFixed(2)}%`);
      for (let t = n + 1; t <= n + 3; t++) {
        console.log(`Month ${t}: ${Math.max(0, intercept + slope * t).toFixed(2)} units`);
      }
}

main();
