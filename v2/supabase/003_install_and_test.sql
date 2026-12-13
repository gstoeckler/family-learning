-- Run once in Supabase SQL Editor. Migration commits before the synthetic rollback test. If test fails, migration remains installed; do not rerun without review.
-- Connected Family: optimistic, atomic profile sync. No real identities created.
begin;
create table public.ml_profile_versions (
 learner_id uuid primary key references moonlight_private.learners(user_id) on delete cascade,
 revision bigint not null default 0 check(revision>=0),
 last_mutation uuid,
 last_payload jsonb
);
alter table public.ml_profile_versions enable row level security;
revoke all on public.ml_profile_versions from public,anon,authenticated;
grant select,insert,update on public.ml_profile_versions to authenticated;
create policy own_select on public.ml_profile_versions for select to authenticated using(moonlight_private.is_learner(learner_id));
create policy own_insert on public.ml_profile_versions for insert to authenticated with check(moonlight_private.is_learner(learner_id));
create policy own_update on public.ml_profile_versions for update to authenticated using(moonlight_private.is_learner(learner_id)) with check(moonlight_private.is_learner(learner_id));
alter table public.ml_exam_plans alter column exam_on drop not null;

create function public.ml_read_profile()
returns jsonb language plpgsql stable security invoker set search_path=''
as $$
declare uid uuid:=auth.uid();
begin
 if uid is null or not moonlight_private.is_learner(uid) then raise exception 'Not authorized' using errcode='42501';end if;
 return jsonb_build_object(
 'revision',coalesce((select revision from public.ml_profile_versions where learner_id=uid),0),
 'reviews',(select coalesce(jsonb_agg(jsonb_build_object('packId',pack_id,'itemId',item_id,'mode',mode,'level',level,'due',floor(extract(epoch from due_at)*1000),'last',floor(extract(epoch from reviewed_at)*1000))),'[]'::jsonb) from public.ml_reviews where learner_id=uid),
 'pins',(select coalesce(jsonb_agg(jsonb_build_object('packId',pack_id,'topicId',hook_id,'note',note)),'[]'::jsonb) from public.ml_pins where learner_id=uid),
 'plans',(select coalesce(jsonb_agg(jsonb_build_object('packId',pack_id,'examDate',coalesce(exam_on::text,''),'minutes',daily_minutes)),'[]'::jsonb) from public.ml_exam_plans where learner_id=uid));
end $$;
create function public.ml_write_profile(p_revision bigint,p_mutation uuid,p_state jsonb)
returns jsonb language plpgsql security invoker set search_path=''
as $$
declare uid uuid:=auth.uid(); ver public.ml_profile_versions%rowtype;
begin
 if uid is null or not moonlight_private.is_learner(uid) then raise exception 'Not authorized' using errcode='42501';end if;
 if p_revision is null or p_revision<0 or p_mutation is null or jsonb_typeof(p_state) is distinct from 'object'
 or jsonb_typeof(p_state->'reviews') is distinct from 'array' or jsonb_typeof(p_state->'pins') is distinct from 'array'
 or jsonb_typeof(p_state->'plans') is distinct from 'array' or octet_length(p_state::text)>1000000
 then raise exception 'Invalid profile';end if;
 if jsonb_array_length(p_state->'reviews')>5000 or jsonb_array_length(p_state->'pins')>500 or jsonb_array_length(p_state->'plans')>100 then raise exception 'Profile too large';end if;
 insert into public.ml_profile_versions(learner_id) values(uid) on conflict do nothing;
 select * into ver from public.ml_profile_versions where learner_id=uid for update;
 if ver.last_mutation=p_mutation then
   if ver.last_payload is distinct from p_state then raise exception 'Mutation payload mismatch';end if;
   return jsonb_build_object('saved',true,'revision',ver.revision);
 end if;
 if ver.revision<>p_revision then return jsonb_build_object('saved',false,'conflict',true,'revision',ver.revision);end if;
 -- All mutations occur in one transaction; failed constraints roll everything back.
 delete from public.ml_reviews where learner_id=uid;
 insert into public.ml_reviews(learner_id,pack_id,item_id,mode,level,due_at,reviewed_at)
 select uid,x."packId",x."itemId",x.mode,x.level,to_timestamp(x.due/1000.0),to_timestamp(x.last/1000.0)
 from jsonb_to_recordset(p_state->'reviews') as x("packId" text,"itemId" text,mode text,level smallint,due bigint,last bigint);
 delete from public.ml_pins where learner_id=uid;
 insert into public.ml_pins(learner_id,pack_id,hook_id,note)
 select uid,x."packId",x."topicId",coalesce(x.note,'') from jsonb_to_recordset(p_state->'pins') as x("packId" text,"topicId" text,note text);
 delete from public.ml_exam_plans where learner_id=uid;
 insert into public.ml_exam_plans(id,learner_id,pack_id,exam_on,daily_minutes)
 select gen_random_uuid(),uid,x."packId",nullif(x."examDate",'')::date,x.minutes from jsonb_to_recordset(p_state->'plans') as x("packId" text,"examDate" text,minutes int);
 update public.ml_profile_versions set revision=ver.revision+1,last_mutation=p_mutation,last_payload=p_state where learner_id=uid;
 return jsonb_build_object('saved',true,'revision',ver.revision+1);
end $$;
create function public.ml_read_history()
returns jsonb language plpgsql stable security invoker set search_path=''
as $$
declare uid uuid:=auth.uid();
begin
 if uid is null or not moonlight_private.is_learner(uid) then raise exception 'Not authorized' using errcode='42501';end if;
 return jsonb_build_object(
 'attempts',(select coalesce(jsonb_agg(to_jsonb(a)),'[]'::jsonb) from
  (select a.id,s.pack_id as "packId",a.topic_id as "topicId",a.item_id as "itemId",a.first_attempt as first,a.hint_used as hint,a.correct as ok,floor(extract(epoch from a.occurred_at)*1000) as at
  from public.ml_attempts a join public.ml_sessions s on s.id=a.session_id and s.learner_id=a.learner_id
  where a.learner_id=uid order by a.occurred_at desc,a.id limit 10000) a),
 'goals',(select coalesce(jsonb_agg(to_jsonb(s)),'[]'::jsonb) from
  (select id,pack_id as "packId",goal_kind as kind,goal_target as target,goal_met as met,active_seconds/60.0 as "activeMinutes",floor(extract(epoch from ended_at)*1000) as at
   from public.ml_sessions where learner_id=uid order by ended_at desc,id limit 1000) s));
end $$;
revoke all on function public.ml_read_profile(),public.ml_read_history(),public.ml_write_profile(bigint,uuid,jsonb) from public,anon,authenticated;
grant execute on function public.ml_read_profile(),public.ml_read_history(),public.ml_write_profile(bigint,uuid,jsonb) to authenticated;
commit;

-- Run after migration 003. Synthetic data only, rolled back.
begin;
insert into auth.users(id,aud,role,email) values
 ('c0000000-0000-4000-8000-000000000021','authenticated','authenticated','profile-test-a@example.invalid'),
 ('c0000000-0000-4000-8000-000000000022','authenticated','authenticated','profile-test-b@example.invalid'),
 ('c0000000-0000-4000-8000-000000000023','authenticated','authenticated','profile-test-parent@example.invalid');
insert into moonlight_private.learners(user_id) values
 ('c0000000-0000-4000-8000-000000000021'),('c0000000-0000-4000-8000-000000000022');
insert into moonlight_private.guardians(learner_id,guardian_id) values ('c0000000-0000-4000-8000-000000000021','c0000000-0000-4000-8000-000000000023');
set local role authenticated;
set local request.jwt.claim.sub='c0000000-0000-4000-8000-000000000021';
set local request.jwt.claims='{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000021"}';
do $$
declare p jsonb; r jsonb;
begin
 p:='{"reviews":[{"packId":"demo","itemId":"v1","mode":"cards","level":1,"due":1700000000000,"last":1699999999000}],"pins":[{"packId":"demo","topicId":"t1","note":"private"}],"plans":[{"packId":"demo","examDate":"","minutes":25}]}'::jsonb;
 r:=public.ml_write_profile(0,'d0000000-0000-4000-8000-000000000021',p);
 if r->>'revision' is distinct from '1' then raise exception 'FAIL first write';end if;
 r:=public.ml_write_profile(0,'d0000000-0000-4000-8000-000000000021',p);
 if r->>'revision' is distinct from '1' then raise exception 'FAIL retry';end if;
 r:=public.ml_write_profile(0,'d0000000-0000-4000-8000-000000000022','{"reviews":[],"pins":[],"plans":[]}');
 if r->>'conflict' is distinct from 'true' then raise exception 'FAIL stale overwrite';end if;
 r:=public.ml_read_profile();
 if jsonb_array_length(r->'reviews')<>1 or jsonb_array_length(r->'pins')<>1 or jsonb_array_length(r->'plans')<>1 then raise exception 'FAIL profile roundtrip';end if;
 if jsonb_array_length(public.ml_read_history()->'attempts')<>0 then raise exception 'FAIL history';end if;
end $$;
set local request.jwt.claim.sub='c0000000-0000-4000-8000-000000000022';
set local request.jwt.claims='{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000022"}';
do $$ begin
 if jsonb_array_length(public.ml_read_profile()->'pins')<>0 or exists(select 1 from public.ml_profile_versions) then raise exception 'FAIL cross learner';end if;
end $$;
set local request.jwt.claim.sub='c0000000-0000-4000-8000-000000000023';
set local request.jwt.claims='{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000023"}';
do $$ begin
 begin perform public.ml_read_profile();raise exception 'FAIL guardian profile';exception when insufficient_privilege then null;end;
 begin perform public.ml_read_history();raise exception 'FAIL guardian history';exception when insufficient_privilege then null;end;
 if exists(select 1 from public.ml_profile_versions) then raise exception 'FAIL guardian raw state';end if;
end $$;
reset role;
rollback;
select 'PASS: profile sync, retry, stale-write protection and privacy' as result;
