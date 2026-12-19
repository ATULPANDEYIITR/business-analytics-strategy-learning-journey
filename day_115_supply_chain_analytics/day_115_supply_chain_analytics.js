#!/usr/bin/env node
"use strict";
// Economic Order Quantity (EOQ) balances annual ordering and holding costs.
// Reorder point includes expected lead-time demand plus safety stock.
const items=[
 {sku:"A",annualDemand:12000,dailyMean:40,dailySd:12,leadDays:7,orderCost:500,holdingCost:20,stock:350},
 {sku:"B",annualDemand:6000,dailyMean:20,dailySd:8,leadDays:14,orderCost:500,holdingCost:25,stock:200}
], z=1.65;
for(const x of items){
 if([x.annualDemand,x.dailyMean,x.dailySd,x.leadDays,x.orderCost,x.holdingCost,x.stock].some(v=>!Number.isFinite(v)||v<0)||x.holdingCost===0||x.leadDays===0)throw new Error("Invalid inventory input.");
 const eoq=Math.sqrt(2*x.annualDemand*x.orderCost/x.holdingCost);
 const safety=z*x.dailySd*Math.sqrt(x.leadDays);
 const rop=x.dailyMean*x.leadDays+safety;
 const cover=x.dailyMean===0?Infinity:x.stock/x.dailyMean;
 console.log(`SKU ${x.sku}: EOQ=${eoq.toFixed(1)} safety_stock=${safety.toFixed(1)} ROP=${rop.toFixed(1)} cover=${cover.toFixed(1)} days | ${x.stock<=rop?"ORDER / REVIEW":"STOCK ABOVE REORDER POINT"}`);
}
