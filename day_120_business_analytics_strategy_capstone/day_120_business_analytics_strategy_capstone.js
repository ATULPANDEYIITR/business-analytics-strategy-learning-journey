#!/usr/bin/env node
"use strict";
/*
 * Day 120 Capstone: combine demand, product margin, inventory, and churn.
 * The 20% inventory buffer is a planning assumption, not a service-level guarantee.
 */
const products=[
 {sku:"Alpha",months:[100,110,120],price:50,unitCost:30,stock:260,lead:10,active:800,churned:40},
 {sku:"Beta",months:[80,75,90],price:80,unitCost:52,stock:130,lead:14,active:500,churned:30},
 {sku:"Gamma",months:[40,45,44],price:120,unitCost:90,stock:10,lead:8,active:300,churned:18}
];
let totalDemand=0,totalRevenue=0,totalGrossProfit=0,totalActive=0,totalChurned=0;
console.log("BUSINESS ANALYTICS & STRATEGY CAPSTONE");
console.log("SKU | forecast | revenue | gross profit | margin | stock cover | churn | recommendation");
for(const p of products){
 if(p.months.length!==3||p.months.some(v=>!Number.isFinite(v)||v<0)||
    [p.price,p.unitCost,p.stock,p.lead,p.active,p.churned].some(v=>!Number.isFinite(v)||v<0)||
    p.price===0||p.lead===0||p.active+p.churned===0)throw new Error("Invalid capstone input.");
 const forecast=p.months.reduce((a,b)=>a+b,0)/3;
 const revenue=forecast*p.price,grossProfit=forecast*(p.price-p.unitCost);
 const margin=grossProfit/revenue*100,daily=forecast/30;
 const reorderPoint=daily*p.lead*1.2,cover=daily===0?Infinity:p.stock/daily;
 const churn=p.churned/(p.active+p.churned)*100;
 const action=p.stock<=reorderPoint?"REORDER REVIEW":margin<25?"MARGIN REVIEW":churn>5?"RETENTION REVIEW":"MONITOR";
 totalDemand+=forecast;totalRevenue+=revenue;totalGrossProfit+=grossProfit;
 totalActive+=p.active;totalChurned+=p.churned;
 console.log(`${p.sku} | ${forecast.toFixed(1)} | ${revenue.toFixed(0)} | ${grossProfit.toFixed(0)} | ${margin.toFixed(1)}% | ${cover.toFixed(1)}d | ${churn.toFixed(1)}% | ${action}`);
}
console.log("\nPORTFOLIO SUMMARY");
console.log(`Forecast demand: ${totalDemand.toFixed(1)} | Revenue: ${totalRevenue.toFixed(0)} | Gross profit: ${totalGrossProfit.toFixed(0)}`);
console.log(`Weighted gross margin: ${(totalGrossProfit/totalRevenue*100).toFixed(2)}% | Churn: ${(totalChurned/(totalActive+totalChurned)*100).toFixed(2)}%`);
console.log("Management focus: review Gamma replenishment, investigate Beta/Gamma retention, and monitor Alpha.");
