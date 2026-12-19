#!/usr/bin/env node
"use strict";
// Expected-loss estimate makes likelihood, impact, and controls explicit.
const risks=[
 {name:"Cyber incident",likelihood:4,impact:500000,control:0.40},
 {name:"Supplier disruption",likelihood:3,impact:300000,control:0.50},
 {name:"Demand shock",likelihood:2,impact:250000,control:0.20},
 {name:"Compliance failure",likelihood:2,impact:600000,control:0.30}
];
const result=risks.map(r=>{
 if(!Number.isInteger(r.likelihood)||r.likelihood<1||r.likelihood>5||r.impact<0||r.control<0||r.control>1)throw new Error("Invalid risk data.");
 const inherent=r.likelihood/5*r.impact;
 return {...r,inherent,residual:inherent*(1-r.control)};
}).sort((a,b)=>b.residual-a.residual);
console.log("RISK ANALYTICS | Prioritize residual exposure");
result.forEach(r=>console.log(`${r.name}: inherent=${r.inherent.toFixed(0)} residual=${r.residual.toFixed(0)} control=${(r.control*100).toFixed(0)}%`));
