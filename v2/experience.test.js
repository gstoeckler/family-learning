import test from "node:test";import assert from "node:assert/strict";import {reviewKey,vocabModes,dueItems,dueCount,examSchedule,assessConfidence} from "./experience.js";
const pack={id:"p",language:"es-ES",vocabulary:[{id:"v",context:"___"}]};const topics=[{id:"a",title:"A",minutes:15},{id:"b",title:"B",minutes:15}];
test("review modes remain independent",()=>{const r={[reviewKey("p","v","cards")]:{due:100}};assert.equal(dueItems(pack,"cards",r,0).length,0);assert.equal(dueItems(pack,"dictation",r,0).length,1);assert.equal(dueCount(pack,r,0),1)});
test("context only where available",()=>assert.equal(vocabModes(pack).includes("context"),true));
test("plan respects budget, includes breaks, ends before exam",()=>{const p=examSchedule({topics,attempts:[],minutes:25,examDate:"2027-01-03",today:new Date(2027,0,1,12)});assert.equal(p.length,2);assert.ok(p.every(d=>d.tasks.reduce((s,t)=>s+t.minutes,0)<=d.budget));assert.ok(p[0].tasks.some(t=>t.id==="break"));});
test("low energy reduces only today's budget",()=>{const p=examSchedule({topics,attempts:[],minutes:30,energy:"low",examDate:"2027-01-03",today:new Date(2027,0,1,12)});assert.equal(p[0].budget,15);assert.equal(p[1].budget,30)});
test("past exam returns no plan",()=>assert.deepEqual(examSchedule({topics,attempts:[],minutes:30,examDate:"2027-01-01",today:new Date(2027,0,1,12)}),[]));
test("confidence comparison is optional",()=>assert.equal(assessConfidence(null,3),null));
