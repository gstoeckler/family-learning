// Minimal read-only dashboard adapter. Tokens stay in memory, not browser storage.
// No project key or family data is embedded in the repository.
export function makeParentClient(projectUrl,publishableKey,fetcher=fetch){
  const u=new URL(projectUrl);
  if(u.protocol!=="https:"||! /^[a-z0-9]+\.supabase\.co$/.test(u.hostname)||u.port||u.username||u.password||u.pathname!=="/"||u.search||u.hash)throw Error("Ungültige Supabase-Projektadresse.");
  if(!/^sb_publishable_[A-Za-z0-9_-]+$/.test(publishableKey))throw Error("Nur den öffentlichen Publishable Key verwenden.");
  let token=null,expiresAt=0;
  async function request(path,body,auth=true){
    if(auth&&(!token||Date.now()>=expiresAt)){token=null;throw Error("Bitte erneut anmelden.");}
    const headers={"apikey":publishableKey,"Content-Type":"application/json"};
    if(auth)headers.Authorization="Bearer "+token;
    const r=await fetcher(u.origin+path,{method:"POST",headers,body:JSON.stringify(body),cache:"no-store",redirect:"error",referrerPolicy:"no-referrer"});
    if(!r.ok){if(r.status===401)token=null;throw Error(r.status===403?"Kein Zugriff.":"Anfrage fehlgeschlagen ("+r.status+").");}
    if(r.status===204)return null;return r.json();
  }
  return {
    async login(email,password){token=null;expiresAt=0;const result=await request("/auth/v1/token?grant_type=password",{email,password},false);if(!result?.access_token||!Number.isFinite(result.expires_in))throw Error("Keine gültige Sitzung.");token=result.access_token;expiresAt=Date.now()+result.expires_in*1000;},
    async learners(){return request("/rest/v1/rpc/ml_my_learners",{});},
    async summary(learner,from,to){return request("/rest/v1/rpc/ml_parent_summary",{p_learner:learner,p_from:from,p_to:to});},
    async logout(){try{if(token&&Date.now()<expiresAt)await request("/auth/v1/logout?scope=local",{});}finally{token=null;expiresAt=0;}}
  };
}
export function summarize(data){
  const n=Number(data.first_attempts);
  return {sessions:Number(data.sessions),minutes:Math.round(Number(data.active_seconds)/60),goals:Number(data.goals_met),accuracy:n>0?Math.round(Number(data.first_correct)/n*100):null,attempts:n,due:Number(data.due_reviews),topics:Array.isArray(data.topics)?data.topics:[]};
}
