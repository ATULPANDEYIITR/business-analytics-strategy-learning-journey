#!/usr/bin/env node
"use strict";
// Vary one driver at a time; other assumptions remain at their base values.
const base={volume:1000,price:100,variable_cost:58,fixed_cost:22000};
const profit=x=>x.volume*(x.price-x.variable_cost)-x.fixed_cost;
if(Object.values(base).some(v=>!Number.isFinite(v)||v<0)) throw new Error("Invalid baseline.");
const rows=Object.keys(base).map(driver=>{
 const profits=[0.9,1,1.1].map(factor=>profit({...base,[driver]:base[driver]*factor}));
 return {driver,low:profits[0],middle:profits[1],high:profits[2],range:profits[2]-profits[0]};
}).sort((a,b)=>Math.abs(b.range)-Math.abs(a.range));
console.log(`SENSITIVITY ANALYSIS | Base profit: ${profit(base).toFixed(2)}`);
rows.forEach(r=>console.log(`${r.driver}: low=${r.low.toFixed(2)} base=${r.middle.toFixed(2)} high=${r.high.toFixed(2)} range=${r.range.toFixed(2)}`));
