// Stable snapshots, version checks, and pending mutations. Local data never sent by guest.
const sort=(arr,fn)=>arr.sort((a,b)=>{const x=fn(a),y=fn(b);return x<y?-1:x>y?1:0});
export function snapshot(state){
 const reviews=[];for(const [key,v] of Object.entries(state.reviews||{})){const parts=key.split(":");if(parts.length!==3)continue;const [packId,itemId,mode]=parts;if(!Number.isFinite(v.due)||!Number.isFinite(v.last)||!Number.isInteger(v.level))continue;reviews.push({packId,itemId,mode,level:v.level,due:Math.floor(v.due),last:Math.floor(v.last)});}
 const pins=(state.pins||[]).map(p=>({packId:p.packId,topicId:p.topicId,note:p.note||""}));
 const plans=Object.entries(state.plans||{}).map(([packId,p])=>({packId,examDate:p.examDate||"",minutes:Number(p.minutes)}));
 return {reviews:sort(reviews,r=>[r.packId,r.itemId,r.mode].join(":")),pins:sort(pins,p=>p.packId+":"+p.topicId),plans:sort(plans,p=>p.packId)};
}
export function normalizedRemote(p){if(!Number.isSafeInteger(Number(p.revision))||Number(p.revision)<0||!["reviews","pins","plans"].every(k=>Array.isArray(p[k])))throw Error("Ungültiges Cloud-Profil.");const state={reviews:{},pins:p.pins,plans:{}};for(const r of p.reviews)state.reviews[[r.packId,r.itemId,r.mode].join(":")]={level:Number(r.level),due:Number(r.due),last:Number(r.last)};for(const plan of p.plans)state.plans[plan.packId]={examDate:plan.examDate,minutes:Number(plan.minutes)};return {revision:Number(p.revision),data:snapshot(state)};}
export const fingerprint=s=>JSON.stringify(s);
export const empty=s=>!s.reviews.length&&!s.pins.length&&!s.plans.length;
export function applySnapshot(state,data,rev){state.reviews=Object.fromEntries(data.reviews.map(r=>[[r.packId,r.itemId,r.mode].join(":"),{level:r.level,due:r.due,last:r.last}]));state.pins=data.pins.map(p=>({...p}));state.plans=Object.fromEntries(data.plans.map(p=>[p.packId,{examDate:p.examDate,minutes:p.minutes}]));state.profileMeta={revision:rev,base:fingerprint(data)};}
export function pendingMutation(state,id){const meta=state.profileMeta;if(!meta)return null;if(meta.pending)return meta.pending;const data=snapshot(state);if(fingerprint(data)===meta.base)return null;return {p_revision:meta.revision,p_mutation:id,p_state:data};}
export function mergeHistory(state,remote){if(!Array.isArray(remote.attempts)||!Array.isArray(remote.goals))throw Error("Ungültiger Cloud-Verlauf.");const attempts=new Map(remote.attempts.map(a=>[a.id,a])),goals=new Map(remote.goals.map(g=>[g.id,g]));for(const p of state.outbox||[]){const s=p.p_session;for(const a of p.p_attempts)if(!attempts.has(a.id))attempts.set(a.id,{id:a.id,packId:s.pack_id,topicId:a.topic_id,itemId:a.item_id,first:a.first_attempt,hint:a.hint_used,ok:a.correct,at:Date.parse(a.occurred_at)});if(!goals.has(s.id))goals.set(s.id,{id:s.id,packId:s.pack_id,kind:s.goal_kind,target:s.goal_target,met:s.goal_met,activeMinutes:s.active_seconds/60,at:Date.parse(s.ended_at)});}
 // Retain already identified local history beyond the server read window; no duplicates by ID.
 for(const a of state.attempts||[])if(a.id&&!attempts.has(a.id))attempts.set(a.id,a);
 for(const g of state.goals||[])if(g.id&&!goals.has(g.id))goals.set(g.id,g);
 state.attempts=[...attempts.values()].sort((a,b)=>a.at-b.at);state.goals=[...goals.values()].sort((a,b)=>a.at-b.at);
}
