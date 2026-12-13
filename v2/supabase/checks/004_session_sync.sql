-- Transactional sync test; synthetic identity and all changes rolled back.
begin;
insert into auth.users(id,aud,role,email) values
 ('c0000000-0000-4000-8000-000000000011','authenticated','authenticated','sync-test-a@example.invalid'),
 ('c0000000-0000-4000-8000-000000000012','authenticated','authenticated','sync-test-b@example.invalid');
insert into moonlight_private.learners(user_id) values ('c0000000-0000-4000-8000-000000000011');
set local role authenticated;
set local request.jwt.claim.sub='c0000000-0000-4000-8000-000000000011';
set local request.jwt.claims='{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000011"}';
do $$
declare s jsonb; a jsonb; r jsonb;
begin
 s:=jsonb_build_object('id','d0000000-0000-4000-8000-000000000011','pack_id','demo',
 'started_at',now()-interval '2 minutes','ended_at',now(),'active_seconds',60,'goal_kind','time','goal_target',1,'goal_met',true);
 a:=jsonb_build_array(jsonb_build_object('id','e0000000-0000-4000-8000-000000000011','topic_id','demo','item_id','q1',
 'occurred_at',now()-interval '1 minute','first_attempt',true,'hint_used',false,'correct',true));
 r:=public.ml_sync_session(s,a);
 if r->>'saved' is distinct from 'true' then raise exception 'FAIL save'; end if;
 r:=public.ml_sync_session(s,a);
 if (select count(*) from public.ml_sessions)<>1 or (select count(*) from public.ml_attempts)<>1 then raise exception 'FAIL duplicate retry'; end if;
 begin
  perform public.ml_sync_session(s||jsonb_build_object('goal_target',2),a);
  raise exception 'FAIL conflict accepted' using errcode='XX000';
 exception when raise_exception then null; end;
end $$;
set local request.jwt.claim.sub='c0000000-0000-4000-8000-000000000012';
set local request.jwt.claims='{"role":"authenticated","sub":"c0000000-0000-4000-8000-000000000012"}';
do $$ begin
 begin perform public.ml_sync_session('{}','[]'); raise exception 'FAIL unauthorized sync';
 exception when insufficient_privilege then null; end;
 if exists(select 1 from public.ml_sessions) then raise exception 'FAIL foreign read'; end if;
end $$;
reset role;
rollback;
select 'PASS: atomic session sync; retry and access checked; synthetic data rolled back' as result;
