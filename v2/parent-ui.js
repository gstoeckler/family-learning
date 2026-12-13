import {makeParentClient,summarize} from "./parent-client.js";
import {PROJECT_URL,PUBLISHABLE_KEY} from "./cloud-config.js";
const client=makeParentClient(PROJECT_URL,PUBLISHABLE_KEY);
const root=document.querySelector("#parent-app");
const add=(p,tag,text,cls)=>{const e=document.createElement(tag);if(text!==undefined)e.textContent=text;if(cls)e.className=cls;p.append(e);return e;};
const button=(p,text,action)=>{const b=add(p,"button",text);b.type="button";b.onclick=action;return b;};
function login(message=""){
 root.replaceChildren();const c=add(root,"section",undefined,"card");add(c,"h2","Eltern-Zugang");add(c,"p","Nur mit einem berechtigten Test-Elternkonto anmelden.");
 const form=add(c,"form");const em=add(add(form,"label","E-Mail"),"input");em.type="email";em.required=true;em.autocomplete="username";
 const pw=add(add(form,"label","Passwort"),"input");pw.type="password";pw.required=true;pw.autocomplete="current-password";
 const submit=add(form,"button","Anmelden");submit.type="submit";const status=add(c,"p",message,"muted");status.setAttribute("role","status");
 form.onsubmit=async e=>{e.preventDefault();submit.disabled=true;const secret=pw.value;pw.value="";try{await client.login(em.value.trim(),secret);const learners=await client.learners();if(!Array.isArray(learners)||!learners.length){await client.logout();login("Diesem Konto ist kein Lernprofil zugeordnet.");return;}await dashboard(learners);}catch{status.textContent="Anmeldung oder Zugriff fehlgeschlagen. Prüfe Dein Testkonto.";try{await client.logout()}catch{}submit.disabled=false;}};
}
async function dashboard(learners){
 root.replaceChildren();const bar=add(root,"div",undefined,"actions");const exit=button(bar,"Abmelden",async()=>{root.replaceChildren();try{await client.logout()}catch{}login("Abgemeldet.");});exit.className="secondary";
 const c=add(root,"section",undefined,"card");const label=add(c,"label","Lernprofil");const select=add(label,"select");learners.forEach((l,i)=>{const o=add(select,"option","Lernprofil "+(i+1));o.value=l.learner_id;});
 const content=add(root,"div");let seq=0;async function render(){const id=++seq;content.replaceChildren();add(content,"p","Lade geschützte Lerndaten …","muted");try{const to=new Date(),from=new Date(to.getTime()-7*86400000);const s=summarize(await client.summary(select.value,from.toISOString(),to.toISOString()));if(id!==seq||!content.isConnected)return;content.replaceChildren();add(content,"h2","Letzte 7 Tage");add(content,"p",from.toLocaleDateString("de-DE")+" – "+to.toLocaleDateString("de-DE"),"muted");const grid=add(content,"div",undefined,"grid");for(const [name,value] of [["Lernzeit (gemeldet)",s.minutes+" Min."],["Lerneinheiten",s.sessions],["Erreichte Ziele",s.goals+" / "+s.sessions],["Erste Antworten ohne Hilfe",s.accuracy===null?"Noch keine Daten":s.accuracy+" % ("+s.attempts+" Versuche)"],["Fällige Wiederholungen (Modi)",s.due]]){const box=add(grid,"section",undefined,"card");add(box,"small",name);add(box,"div",String(value),"stat");}const topics=add(content,"section",undefined,"card");add(topics,"h2","Themen");if(!s.topics.length)add(topics,"p","Noch keine bewerteten Aufgaben in diesem Zeitraum.");for(const t of s.topics)add(topics,"p",t.pack_id+" · "+t.topic_id+": "+t.correct+" / "+t.attempts+" richtig");add(content,"p","Keine Notenprognose. Nur gemeldete Lernaktivität und erste Antworten ohne Hilfe.","muted");}catch{if(content.isConnected){content.replaceChildren();add(content,"p","Daten konnten nicht geladen werden. Bitte erneut anmelden.","feedback");}}}
 select.onchange=render;await render();
}
login();
