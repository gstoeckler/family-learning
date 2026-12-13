// Pure learning-experience helpers; no networking or personal data.
export function reviewKey(packId,itemId,mode){return [packId,itemId,mode].join(":")}
export function vocabModes(pack){const foreign=pack.language!=="de-DE";return ["cards","forward",...(foreign?["reverse","listen","dictation"]:[]),...(pack.vocabulary.some(v=>v.context)?["context"]:[]),...(!foreign?["explain"]:[])]}
export function modeItems(pack,mode){return pack.vocabulary.filter(v=>mode!=="context"||v.context)}
export function dueItems(pack,mode,reviews,now=Date.now()){return modeItems(pack,mode).filter(v=>(reviews[reviewKey(pack.id,v.id,mode)]?.due||0)<=now)}
export function dueCount(pack,reviews,now=Date.now()){return pack.vocabulary.filter(v=>vocabModes(pack).some(m=>modeItems(pack,m).includes(v)&&(reviews[reviewKey(pack.id,v.id,m)]?.due||0)<=now)).length}
export function assessConfidence(predicted,actual){if(predicted==null)return null;return actual>predicted?"Du hast mehr geschafft, als Du erwartet hast.":actual<predicted?"Jetzt weißt Du genauer, was Du noch üben kannst.":"Deine Einschätzung war genau richtig."}
export function dateKey(d){return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-")}
export function examSchedule({topics,attempts,minutes,energy="normal",examDate,today=new Date(),maxDays=14}){
 const day=new Date(today.getFullYear(),today.getMonth(),today.getDate(),12);const base=Math.max(0,Math.min(240,Math.floor(Number(minutes)||0)));
 const budget=Math.floor(base*({low:.5,normal:1,high:1}[energy]??1));const ranked=topics.map(t=>{const a=attempts.filter(x=>x.topicId===t.id&&x.first&&!x.hint);return {...t,priority:a.length?100*(1-a.filter(x=>x.ok).length/a.length):101};}).sort((a,b)=>b.priority-a.priority);
 const days=[];if(examDate&&examDate<=dateKey(day))return days;
 for(let d=0;d<(examDate?maxDays:1);d++){const date=new Date(day);date.setDate(day.getDate()+d);const key=dateKey(date);if(examDate&&key>=examDate)break;let left=d===0?budget:base;const tasks=[];const rotated=ranked.length?ranked.map((_,i)=>ranked[(i+d)%ranked.length]):[];for(const t of rotated){if(left<1)break;const mins=Math.min(15,Math.max(1,t.minutes||10),left);tasks.push({id:t.id,title:t.title,minutes:mins});left-=mins;if(left>=5&&tasks.length<rotated.length){tasks.push({id:"break",title:"Kurze Pause",minutes:5});left-=5;}}if(tasks.at(-1)?.id==="break")tasks.pop();days.push({date:key,budget:d===0?budget:base,tasks});}
 return days;
}
