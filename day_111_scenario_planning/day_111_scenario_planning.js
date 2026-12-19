#!/usr/bin/env node
"use strict";
// Day 111: each scenario is a coherent set of assumptions, not a probability forecast.
const scenarios=[
  {name:"Downside",units:850,price:95,variableCost:60,fixedCost:22000},
  {name:"Base",units:1000,price:100,variableCost:58,fixedCost:22000},
  {name:"Upside",units:1150,price:103,variableCost:57,fixedCost:22500}
];
console.log("SCENARIO PLANNING | Revenue and EBITDA proxy");
for(const s of scenarios){
  if([s.units,s.price,s.variableCost,s.fixedCost].some(v=>!Number.isFinite(v)||v<0)) throw new Error("Invalid scenario input.");
  const revenue=s.units*s.price, ebitda=revenue-s.units*s.variableCost-s.fixedCost;
  const margin=revenue===0?0:ebitda/revenue*100;
  console.log(`${s.name}: revenue=${revenue.toFixed(0)} | EBITDA=${ebitda.toFixed(0)} | margin=${margin.toFixed(2)}%`);
}
console.log("Monitor order intake, realized price, supplier cost, and capacity.");
