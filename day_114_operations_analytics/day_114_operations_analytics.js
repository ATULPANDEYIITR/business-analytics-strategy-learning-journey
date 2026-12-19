#!/usr/bin/env node
"use strict";
// Keep capacity, actual production, defects, and labor hours separate.
const processes=[
 {name:"Receiving",capacity:500,output:420,defects:4,hours:28},
 {name:"Assembly",capacity:400,output:380,defects:19,hours:40},
 {name:"Packaging",capacity:450,output:360,defects:7,hours:24}
];
const metrics=processes.map(p=>{
 if(p.capacity<=0||p.output<0||p.output>p.capacity||p.defects<0||p.defects>p.output||p.hours<=0)throw new Error("Invalid process input.");
 const good=p.output-p.defects;
 return {...p,utilization:p.output/p.capacity*100,yieldPct:p.output===0?0:good/p.output*100,productivity:good/p.hours};
});
console.log("OPERATIONS ANALYTICS | Shift performance");
metrics.forEach(m=>console.log(`${m.name}: utilization=${m.utilization.toFixed(2)}% yield=${m.yieldPct.toFixed(2)}% good_units/labor_hour=${m.productivity.toFixed(2)}`));
console.log("Investigate highest utilization:",metrics.reduce((a,b)=>a.utilization>b.utilization?a:b).name);
