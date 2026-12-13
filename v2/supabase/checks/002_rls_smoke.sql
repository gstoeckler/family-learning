-- Development-only authorization smoke test. Run the entire script in one SQL Editor query.
-- Synthetic auth rows are rolled back; no invitations, real records or emails.
-- Assumes initial migration is installed. On failure, stop and investigate; never load real data.
begin;
insert into auth.users(id,aud,role,email)
values
 ('c0000000-0000-4000-8000-000000000001','authenticated','authenticated','ml-test-learner-a@example.invalid'),
 ('c0000000-0000-4000-8000-000000000002','authenticated','authenticated','ml-test-learner-b@example.invalid'),
 ('c0000000-0000-4000-8000-000000000003','authenticated','authenticated','ml-test-guardian-a@example.invalid'),
 ('c0000000-0000-4000-8000-000000000004','authenticated','authenticated','ml-test-unassigned@example.invalid');
insert into moonlight_private.learners(user_id) values
 ('c0000000-0000-4000-8000-000000000001'),('c0000000-0000-4000-8000-000000000002');
insert into moonlight_private.guardians(learner_id,guardian_id) values
 ('c0000000-0000-4000-8000-000000000001','c0000000-0000-4000-8000-000000000003');
insert into public.ml_sessions(id,learner_id,pack_id,started_at,ended_at,active_seconds,goal_kind,goal_target,goal_met)
values
 ('d0000000-0000-4000-8000-000000000001','c0000000-0000-4000-8000-000000000001','demo',now()-interval '1 hour',now()-interval '45 minutes',900,'time',15,true),
 ('d0000000-0000-4000-8000-000000000002','c0000000-0000-4000-8000-000000000002','demo',now()-interval '1 hour',now()-interval '50 minutes',600,'time',15,false);
insert into public.ml_attempts(id,learner_id,session_id,topic_id,item_id,occurred_at,first_attempt,hint_used,correct)
values ('e0000000-0000-4000-8000-000000000001','c0000000-0000-4000-8000-000000000001','d0000000-0000-4000-8000-000000000001','demo','q1',now()-interval '50 minutes',true,false,true);
insert into public.ml_pins(learner_id,pack_id,hook_id,note)
values ('c0000000-0000-4000-8000-000000000001','demo','hook','synthetic private note');
set local role anon;
set local request.jwt.claim.sub = '';
set local request.jwt.claims = '{"role":"anon"}';
do $$ begin
  begin perform count(*) from public.ml_sessions; raise exception 'FAIL: anonymous raw access'; exception when insufficient_privilege then null; end;
  begin perform public.ml_my_learners(); raise exception 'FAIL: anonymous RPC'; exception when insufficient_privilege then null; end;
end $$;
reset role;
set local role authenticated;
set local request.jwt.claim.sub = 'c0000000-0000-4000-8000-000000000001';
set local request.jwt.claims = '{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000001"}';
do $$ begin
  if (select count(*) from public.ml_sessions)<>1 then raise exception 'FAIL: learner A read isolation'; end if;
  if (select count(*) from public.ml_pins)<>1 then raise exception 'FAIL: own note unreadable'; end if;
  insert into public.ml_reviews(learner_id,pack_id,item_id,mode,level,due_at,reviewed_at)
  values ('c0000000-0000-4000-8000-000000000001','demo','v1','cards',1,now(),now());
  begin
    insert into public.ml_pins(learner_id,pack_id,hook_id) values ('c0000000-0000-4000-8000-000000000002','demo','forged');
    raise exception 'FAIL: forged learner write';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.ml_attempts(id,learner_id,session_id,topic_id,item_id,occurred_at,first_attempt,correct)
    values ('e0000000-0000-4000-8000-000000000002','c0000000-0000-4000-8000-000000000001','d0000000-0000-4000-8000-000000000002','demo','q2',now(),true,true);
    raise exception 'FAIL: cross-learner session';
  exception when foreign_key_violation then null; end;
  begin
    perform public.ml_parent_summary('c0000000-0000-4000-8000-000000000001',now()-interval '1 day',now());
    raise exception 'FAIL: learner can use parent summary';
  exception when insufficient_privilege then null; end;
end $$;
set local request.jwt.claim.sub = 'c0000000-0000-4000-8000-000000000002';
set local request.jwt.claims = '{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000002"}';
do $$ begin
  if (select count(*) from public.ml_sessions)<>1 or exists(select 1 from public.ml_sessions where learner_id<>'c0000000-0000-4000-8000-000000000002') then raise exception 'FAIL: learner B isolation'; end if;
  if exists(select 1 from public.ml_pins) or exists(select 1 from public.ml_attempts) then raise exception 'FAIL: learner B sees private data'; end if;
end $$;
set local request.jwt.claim.sub = 'c0000000-0000-4000-8000-000000000003';
set local request.jwt.claims = '{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000003"}';
do $$ declare j jsonb; begin
  if exists(select 1 from public.ml_sessions) or exists(select 1 from public.ml_pins) or exists(select 1 from public.ml_attempts) then raise exception 'FAIL: guardian raw data access'; end if;
  if (select count(*) from public.ml_my_learners())<>1 then raise exception 'FAIL: guardian membership'; end if;
  j:=public.ml_parent_summary('c0000000-0000-4000-8000-000000000001',now()-interval '1 day',now());
  if (j->>'sessions')::int is distinct from 1 or (j->>'active_seconds')::int is distinct from 900 or (j->>'first_correct')::int is distinct from 1 or (j->>'first_attempts')::int is distinct from 1 then raise exception 'FAIL: incorrect aggregate'; end if;
  begin
    perform public.ml_parent_summary('c0000000-0000-4000-8000-000000000002',now()-interval '1 day',now());
    raise exception 'FAIL: other family summary';
  exception when insufficient_privilege then null; end;
end $$;
set local request.jwt.claim.sub = 'c0000000-0000-4000-8000-000000000004';
set local request.jwt.claims = '{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000004"}';
do $$ begin
  if exists(select 1 from public.ml_sessions) or exists(select 1 from public.ml_my_learners()) then raise exception 'FAIL: unassigned user access'; end if;
  begin
    perform public.ml_parent_summary('c0000000-0000-4000-8000-000000000001',now()-interval '1 day',now());
    raise exception 'FAIL: unassigned user summary';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
rollback;
select 'PASS: authorization smoke test; synthetic data rolled back' as result;
