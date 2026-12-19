#!/usr/bin/env node
"use strict";
// Funnel stages are cumulative; downstream counts cannot exceed upstream counts.
const visitors=10000,signups=2200,activated=1600,retained30=980;
const featureUsers=700,dau=750,mau=3000;
const rate=(n,d)=>d===0?0:n/d*100;
if(!(retained30<=activated&&activated<=signups&&signups<=visitors&&featureUsers<=mau&&dau<=mau))throw new Error("Inconsistent funnel or user counts.");
console.log("PRODUCT ANALYTICS | Adoption and engagement");
console.log(`Visitor to signup: ${rate(signups,visitors).toFixed(2)}%`);
console.log(`Signup to activation: ${rate(activated,signups).toFixed(2)}%`);
console.log(`Activation to 30-day retention: ${rate(retained30,activated).toFixed(2)}%`);
console.log(`Visitor to retained user: ${rate(retained30,visitors).toFixed(2)}%`);
console.log(`Feature adoption among MAU: ${rate(featureUsers,mau).toFixed(2)}%`);
console.log(`DAU/MAU stickiness: ${rate(dau,mau).toFixed(2)}%`);
