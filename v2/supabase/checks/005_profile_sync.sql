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
