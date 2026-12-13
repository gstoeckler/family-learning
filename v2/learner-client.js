import {PROJECT_URL,PUBLISHABLE_KEY} from "./cloud-config.js";
// Test-only account. No real learner accounts accepted by this build.
export const TEST_EMAIL="moonlight-test-learner@example.invalid";
export function makeLearnerClient(fetcher=fetch,clock=Date.now){
 let token=null,uid=null,expires=0;
 const reset=()=>{token=null;uid=null;expires=0};
 async function request(path,body,authorized=true){
  if(authorized&&(!token||clock()>=expires)){reset();throw Error("Bitte erneut anmelden.");}
  const headers={apikey:PUBLISHABLE_KEY,"Content-Type":"application/json"};
  if(authorized)headers.Authorization="Bearer "+token;
  const r=await fetcher(PROJECT_URL+path,{method:"POST",headers,body:JSON.stringify(body),cache:"no-store",redirect:"error",referrerPolicy:"no-referrer"});
  if(!r.ok){if(r.status===401)reset();throw Error("Supabase-Anfrage fehlgeschlagen ("+r.status+").");}
  return r.status===204?null:r.json();
 }
 return {
  async login(email,password){reset();if(email.trim().toLowerCase()!==TEST_EMAIL)throw Error("Nur das temporäre Testkonto ist freigegeben.");const result=await request("/auth/v1/token?grant_type=password",{email:TEST_EMAIL,password},false);if(result?.user?.email?.toLowerCase()!==TEST_EMAIL||!result.user.id||!result.access_token||!Number.isFinite(result.expires_in))throw Error("Testkonto nicht bestätigt.");token=result.access_token;uid=result.user.id;expires=clock()+result.expires_in*1000;return uid;},
  async upload(owner,entry){if(owner!==uid)throw Error("Falsches Konto. Erneut anmelden.");const result=await request("/rest/v1/rpc/ml_sync_session",entry);if(result?.saved!==true||result.session_id!==entry.p_session.id||Number(result.attempts)!==entry.p_attempts.length)throw Error("Speicherung nicht bestätigt.");return result;},
  async readProfile(owner){if(owner!==uid)throw Error("Falsches Konto.");return request("/rest/v1/rpc/ml_read_profile",{});},
  async writeProfile(owner,pending){if(owner!==uid)throw Error("Falsches Konto.");return request("/rest/v1/rpc/ml_write_profile",pending);},
  async history(owner){if(owner!==uid)throw Error("Falsches Konto.");return request("/rest/v1/rpc/ml_read_history",{});},
  async logout(){try{if(token&&clock()<expires)await request("/auth/v1/logout?scope=local",{});}finally{reset();}}
 };
}
export function buildEntry(s,ended,activeMs,met){
 return {p_session:{id:s.id,pack_id:s.packId,started_at:new Date(s.start).toISOString(),ended_at:new Date(ended).toISOString(),active_seconds:Math.max(0,Math.floor(Math.min(activeMs,ended-s.start)/1000)),goal_kind:s.kind,goal_target:s.target,goal_met:met},p_attempts:s.events.map(a=>({...a}))};
}
export function scopedStorage(storage,uid){
 if(!/^[a-f0-9-]{36}$/i.test(uid))throw Error("Ungültiges Benutzerprofil.");
 return {getItem:k=>storage.getItem(k+":test:"+uid),setItem:(k,v)=>storage.setItem(k+":test:"+uid,v)};
}
