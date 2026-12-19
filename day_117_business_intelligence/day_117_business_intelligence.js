#!/usr/bin/env node
"use strict";
// A BI scorecard must know whether a KPI should increase or decrease.
const kpis=[
 {name:"Revenue",dept:"Sales",actual:540,target:500,prior:470,higher:true,unit:"INR lakh"},
 {name:"On-time delivery",dept:"Operations",actual:92,target:95,prior:90,higher:true,unit:"%"},
 {name:"Customer satisfaction",dept:"Service",actual:4.3,target:4.5,prior:4.1,higher:true,unit:"score"},
 {name:"Operating cost",dept:"Finance",actual:390,target:400,prior:410,higher:false,unit:"INR lakh"}
];
console.log("BUSINESS INTELLIGENCE | KPI scorecard");
for(const k of kpis){
 if(k.target<=0||k.prior<=0||k.actual<0)throw new Error("Invalid KPI value.");
 const gap=k.higher?k.actual-k.target:k.target-k.actual;
 const attainment=k.higher?k.actual/k.target*100:(k.actual===0?Infinity:k.target/k.actual*100);
 const trend=(k.actual/k.prior-1)*100;
 const status=attainment>=100?"ON TARGET":attainment>=95?"WATCH":"GAP";
 console.log(`${k.dept} | ${k.name}: actual=${k.actual} ${k.unit} | attainment=${attainment.toFixed(1)}% | favorable_gap=${gap.toFixed(2)} | trend=${trend.toFixed(1)}% | ${status}`);
}
