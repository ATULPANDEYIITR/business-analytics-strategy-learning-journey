#!/usr/bin/env node
"use strict";
// Scoring is a screening aid. Risk and data-readiness gates can block deployment.
const cases=[
 {name:"Predictive churn prevention",type:"Predictive",impact:5,feasibility:4,data:4,risk:2},
 {name:"Demand forecasting",type:"Predictive",impact:4,feasibility:4,data:5,risk:2},
 {name:"GenAI service assistant",type:"Generative",impact:4,feasibility:5,data:3,risk:4},
 {name:"Automated pricing",type:"Predictive",impact:5,feasibility:3,data:2,risk:5}
];
const results=cases.map(x=>{
 if([x.impact,x.feasibility,x.data,x.risk].some(v=>!Number.isInteger(v)||v<1||v>5))throw new Error("Ratings must be integers from 1 to 5.");
 const score=.35*x.impact+.25*x.feasibility+.25*x.data-.15*x.risk;
 const gate=x.data<3||x.risk>=4?"PILOT ONLY / CONTROL GAPS":score>=3.5?"PRIORITIZE CONTROLLED PILOT":"REASSESS VALUE CASE";
 return {...x,score,gate};
}).sort((a,b)=>b.score-a.score);
console.log("AI FOR BUSINESS STRATEGY | Use-case portfolio");
results.forEach(x=>console.log(`${x.name} (${x.type}): score=${x.score.toFixed(2)} | ${x.gate}`));
