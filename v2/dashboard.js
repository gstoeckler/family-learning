// Calendar-day countdown and transparent learning progress; never a grade prediction.
export function daysToExam(date,today=new Date()){
 if(!/^\d{4}-\d{2}-\d{2}$/.test(date||""))return null;
 const [y,m,d]=date.split("-").map(Number),utc=Date.UTC(y,m-1,d);
 const check=new Date(utc);if(check.getUTCFullYear()!==y||check.getUTCMonth()!==m-1||check.getUTCDate()!==d)return null;
 return Math.round((utc-Date.UTC(today.getFullYear(),today.getMonth(),today.getDate()))/86400000);
}
export function examLabel(days){return days===null?"Noch kein Termin":days===0?"Heute":days===1?"Morgen":days>1?"Noch "+days+" Tage":"Termin vorbei";}
export function learningProgress(pack,state,today=new Date()){
 const plan=state.plans?.[pack.id]||{},qids=new Set(pack.questions.map(q=>q.id)),vids=new Set(pack.vocabulary.map(v=>v.id));
 const completed=(state.goals||[]).filter(g=>g.packId===pack.id&&Number.isFinite(g.at)&&new Date(g.at).toDateString()===today.toDateString());
 const todayMinutes=Math.floor(completed.reduce((sum,g)=>sum+Math.max(0,Number(g.activeMinutes??g.elapsedMinutes??0)||0),0));
 const attempted=new Set((state.attempts||[]).filter(a=>a.packId===pack.id&&a.first&&qids.has(a.itemId)).map(a=>a.itemId));
 const vocab=new Set((state.attempts||[]).filter(a=>a.packId===pack.id&&vids.has(a.itemId)).map(a=>a.itemId));
 const goalMinutes=Number(plan.minutes)||25;
 return {examDate:plan.examDate||"",days:daysToExam(plan.examDate,today),todayMinutes,goalMinutes,todayPercent:Math.min(100,Math.round(todayMinutes/goalMinutes*100)),attempted:attempted.size,total:pack.questions.length,coverage:pack.questions.length?Math.round(attempted.size/pack.questions.length*100):0,vocab:vocab.size,vocabTotal:pack.vocabulary.length};
}
export function nextExam(packs,state,today=new Date(),preferredId=null){
 const rows=packs.map(p=>({pack:p,...learningProgress(p,state,today)}));
 const preferred=rows.find(r=>r.pack.id===preferredId&&r.days!==null&&r.days>=0);
 return preferred||rows.filter(r=>r.days!==null&&r.days>=0).sort((a,b)=>a.days-b.days)[0]||rows.find(r=>r.pack.id===preferredId)||null;
}
export function weeklyProgress(state,today=new Date()){
 const start=new Date(today.getFullYear(),today.getMonth(),today.getDate()-6).getTime(),end=new Date(today.getFullYear(),today.getMonth(),today.getDate()+1).getTime();
 const goals=(state.goals||[]).filter(g=>g.at>=start&&g.at<end);
 const attempts=(state.attempts||[]).filter(a=>a.at>=start&&a.at<end&&a.first&&!a.hint);
 return {minutes:Math.round(goals.reduce((sum,g)=>sum+Math.max(0,Number(g.activeMinutes??g.elapsedMinutes??0)||0),0)),missions:goals.length,met:goals.filter(g=>g.met).length,accuracy:attempts.length?Math.round(100*attempts.filter(a=>a.ok).length/attempts.length):null};
}
