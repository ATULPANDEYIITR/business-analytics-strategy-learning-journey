#!/usr/bin/env node
"use strict";
// The weighted score ranks options; readiness and funding gates prevent score-only approval.
const initiatives=[
 {name:"Regional distribution expansion",fit:5,impact:5,confidence:3,readiness:3,urgency:4,budget:70},
 {name:"Procurement workflow automation",fit:4,impact:4,confidence:4,readiness:5,urgency:4,budget:35},
 {name:"New product tier",fit:4,impact:5,confidence:3,readiness:2,urgency:3,budget:55},
 {name:"Customer retention program",fit:5,impact:4,confidence:4,readiness:4,urgency:5,budget:25}
];
const rows=initiatives.map(x=>{
 if([x.fit,x.impact,x.confidence,x.readiness,x.urgency].some(v=>!Number.isInteger(v)||v<1||v>5)||x.budget<0)throw new Error("Invalid initiative input.");
 const score=.30*x.fit+.25*x.impact+.20*x.confidence+.15*x.readiness+.10*x.urgency;
 const action=x.readiness<3||x.budget>50?"GATED: resolve readiness or funding":score>=4?"APPROVE FOR EXECUTION PLAN":score>=3.5?"PILOT / VALIDATE":"DEFER / REWORK";
 return {...x,score,action};
}).sort((a,b)=>b.score-a.score);
console.log("EXECUTIVE DECISION-MAKING | Initiative portfolio");
rows.forEach(x=>console.log(`${x.name}: score=${x.score.toFixed(2)} budget=${x.budget.toFixed(1)} lakh | ${x.action}`));
