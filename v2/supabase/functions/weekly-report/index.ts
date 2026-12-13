import { buildReport } from "../_shared/report.js";
const topicNames={"es-indefinido-galicia:regular":"Spanisch – regelmäßige Verben","es-indefinido-galicia:irregular":"Spanisch – Stammwechsel","es-indefinido-galicia:detective":"Spanisch – Verwendung des Indefinido","es-indefinido-galicia:galicia":"Spanisch – Galicien","es-indefinido-galicia:vocab":"Spanisch – Wortschatz","es-indefinido-galicia:basics":"Spanisch – Grundlagen","bio-zelle-demo:cell":"Biologie – Zellbausteine"};
Deno.serve(async req=>{
 const reply=(status:number,data:unknown)=>new Response(JSON.stringify(data),{status,headers:{"Content-Type":"application/json","Cache-Control":"no-store"}});
 if(req.method!=="POST")return reply(405,{error:"Method not allowed"});
 const expected=Deno.env.get("MOONLIGHT_REPORT_TOKEN");
 if(!expected||expected.length<32||req.headers.get("x-report-token")!==expected)return reply(403,{error:"Forbidden"});
 if(Deno.env.get("MOONLIGHT_REPORT_ENABLED")!=="true")return reply(200,{enabled:false});
 const base=Deno.env.get("SUPABASE_URL"),key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),resend=Deno.env.get("RESEND_API_KEY"),from=Deno.env.get("MOONLIGHT_REPORT_FROM"),dashboard=Deno.env.get("MOONLIGHT_DASHBOARD_URL");
 if(!base||!key||!resend||!from||!dashboard||!dashboard.startsWith("https://"))return reply(503,{error:"Configuration incomplete"});
 async function rpc(name:string,body:unknown){const r=await fetch(base+"/rest/v1/rpc/"+name,{method:"POST",headers:{apikey:key!,Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify(body),signal:AbortSignal.timeout(8000)});if(!r.ok)throw Error("Database request failed");return r.json();}
 let accepted=0,failed=0;
 try{
  for(let i=0;i<5;i++){
   const job=await rpc("ml_claim_weekly_report",{});if(!job)break;
   let ok=false;
   try{const msg=buildReport(job.summary,topicNames,dashboard);const res=await fetch("https://api.resend.com/emails",{method:"POST",headers:{Authorization:"Bearer "+resend,"Content-Type":"application/json","Idempotency-Key":"moonlight/"+job.learner_id+"/"+job.guardian_id+"/"+job.week_start},body:JSON.stringify({from,to:[job.email],subject:msg.subject,text:msg.text}),signal:AbortSignal.timeout(8000)});ok=res.ok;if(ok)accepted++;else failed++;}catch{failed++;}
   // Do not resend a pending or failed claim automatically; review uncertain provider outcomes manually.
   if(await rpc("ml_finish_weekly_report",{p_learner:job.learner_id,p_guardian:job.guardian_id,p_week:job.week_start,p_accepted:ok})!==true)throw Error("Claim completion failed");
  }
  return reply(200,{accepted,failed});
 }catch{return reply(500,{accepted,failed,error:"Report job requires review"});}
});
