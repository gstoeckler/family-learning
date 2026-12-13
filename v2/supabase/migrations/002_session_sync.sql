-- Atomic session sync. Run once after 001_private_learning.sql.
-- Invoker rights: existing row-level security remains in force.
begin;
create function public.ml_sync_session(p_session jsonb,p_attempts jsonb)
returns jsonb language plpgsql security invoker set search_path=''
as $$
declare
  uid uuid := auth.uid();
  s public.ml_sessions%rowtype;
  a public.ml_attempts%rowtype;
  item jsonb;
  sid uuid;
  started timestamptz;
  ended timestamptz;
  n integer;
begin
  if uid is null or not moonlight_private.is_learner(uid) then
    raise exception 'Not authorized' using errcode='42501';
  end if;
  if jsonb_typeof(p_session) is distinct from 'object'
    or jsonb_typeof(p_attempts) is distinct from 'array' then
    raise exception 'Invalid session payload';
  end if;
  n:=jsonb_array_length(p_attempts);
  if n>500 then raise exception 'Too many attempts'; end if;
  sid:=(p_session->>'id')::uuid;
  started:=(p_session->>'started_at')::timestamptz;
  ended:=(p_session->>'ended_at')::timestamptz;
  if started is null or ended is null or ended<started or ended>now()+interval '5 minutes'
    or ended-started>interval '24 hours'
    or (p_session->>'active_seconds')::integer>extract(epoch from ended-started)
    then raise exception 'Invalid session timing'; end if;
  insert into public.ml_sessions(id,learner_id,pack_id,started_at,ended_at,active_seconds,goal_kind,goal_target,goal_met)
  values(sid,uid,p_session->>'pack_id',started,ended,(p_session->>'active_seconds')::integer,
    p_session->>'goal_kind',(p_session->>'goal_target')::integer,(p_session->>'goal_met')::boolean)
  on conflict(id) do nothing;
  select * into s from public.ml_sessions where id=sid and learner_id=uid;
  if not found or row(s.pack_id,s.started_at,s.ended_at,s.active_seconds,s.goal_kind,s.goal_target,s.goal_met)
    is distinct from row(p_session->>'pack_id',started,ended,(p_session->>'active_seconds')::integer,
      p_session->>'goal_kind',(p_session->>'goal_target')::integer,(p_session->>'goal_met')::boolean)
    then raise exception 'Session ID conflict'; end if;
  for item in select value from jsonb_array_elements(p_attempts) loop
    if (item->>'occurred_at')::timestamptz not between started and ended then
      raise exception 'Attempt outside session';
    end if;
    insert into public.ml_attempts(id,learner_id,session_id,topic_id,item_id,occurred_at,first_attempt,hint_used,correct)
    values((item->>'id')::uuid,uid,sid,item->>'topic_id',item->>'item_id',
      (item->>'occurred_at')::timestamptz,(item->>'first_attempt')::boolean,
      (item->>'hint_used')::boolean,(item->>'correct')::boolean)
    on conflict(id) do nothing;
    select * into a from public.ml_attempts where id=(item->>'id')::uuid and learner_id=uid;
    if not found or row(a.session_id,a.topic_id,a.item_id,a.occurred_at,a.first_attempt,a.hint_used,a.correct)
      is distinct from row(sid,item->>'topic_id',item->>'item_id',(item->>'occurred_at')::timestamptz,
        (item->>'first_attempt')::boolean,(item->>'hint_used')::boolean,(item->>'correct')::boolean)
      then raise exception 'Attempt ID conflict'; end if;
  end loop;
  if (select count(*) from public.ml_attempts where session_id=sid and learner_id=uid)<>n
    or (select count(distinct value->>'id') from jsonb_array_elements(p_attempts))<>n
    then raise exception 'Attempt count mismatch'; end if;
  return jsonb_build_object('session_id',sid,'attempts',n,'saved',true);
end $$;
revoke all on function public.ml_sync_session(jsonb,jsonb) from public,anon,authenticated;
grant execute on function public.ml_sync_session(jsonb,jsonb) to authenticated;
commit;
