// Shared formatter for preview and server-side reports; no names, raw answers or notes.
const number=(n)=>{const v=Number(n);if(!Number.isFinite(v)||v<0)throw Error("Invalid metric");return v;};
export function buildReport(data,topicNames={},dashboardUrl=""){
 const sessions=number(data.sessions),goals=number(data.goals_met),seconds=number(data.active_seconds),attempts=number(data.first_attempts),correct=number(data.first_correct),due=number(data.due_reviews);
 if(correct>attempts||goals>sessions)throw Error("Inconsistent report counts");
 const topics=Array.isArray(data.topics)?data.topics:[];
 const label=t=>Object.hasOwn(topicNames,t.pack_id+":"+t.topic_id)?topicNames[t.pack_id+":"+t.topic_id]:"Ein Lernthema";
 const weak=topics.filter(t=>number(t.attempts)>=5&&number(t.correct)/number(t.attempts)<.7).sort((a,b)=>a.correct/a.attempts-b.correct/b.attempts).slice(0,2);
 const date=x=>new Intl.DateTimeFormat("de-DE",{timeZone:"Europe/Berlin",day:"2-digit",month:"2-digit",year:"numeric",hour:"2-digit",minute:"2-digit"}).format(new Date(x));
 const lines=["Hallo!","","Hier ist der Lernrückblick von Moonlight Academy.","Zeitraum: "+date(data.from)+" bis "+date(data.to)+" Uhr (Deutschland).","","Lernmissionen: "+sessions,"Geschätzte aktive Lernzeit: "+Math.round(seconds/60)+" Minuten","Erreichte Ziele: "+goals+" von "+sessions,"Erste Antworten ohne Hilfe: "+(attempts?Math.round(correct/attempts*100)+" % ("+correct+" von "+attempts+")":"Noch keine Daten"),"Aktuell fällige Wiederholungen: "+due+" Trainingsmodi","","Impulse für die nächste Woche:"];
 if(!sessions&&!attempts)lines.push("Für diesen Zeitraum liegen noch keine abgeschlossenen Lernmissionen vor.");
 else if(weak.length)for(const t of weak)lines.push("• "+label(t)+" in einer kurzen Mission wiederholen.");
 else lines.push("• In kleinen Lernmissionen weiterüben. Es gibt noch keinen ausreichend belegten Wiederholungsschwerpunkt.");
 if(due)lines.push("• Fällige Vokabelwiederholungen im Vocabulary Studio bearbeiten.");
 if(dashboardUrl)lines.push("","Geschütztes Eltern-Dashboard: "+dashboardUrl);
 lines.push("","Der Bericht umfasst synchronisierte Lernmissionen. Lernzeit ist eine Schätzung, keine Notenprognose.","Viele Grüße","Moonlight Academy");
 return {subject:"Moonlight Academy – Dein Wochenrückblick",text:lines.join("\n")};
}
