-- Run ONLY after creating three disposable accounts in Authentication > Users.
-- Use the exact test addresses below, unique strong passwords, and auto-confirm.
-- This does not create Auth users or send email.
begin;
do $$
declare student uuid; guardian uuid; outsider uuid;
begin
  select id into strict student from auth.users where email='moonlight-test-learner@example.invalid';
  select id into strict guardian from auth.users where email='moonlight-test-parent@example.invalid';
  select id into strict outsider from auth.users where email='moonlight-test-outsider@example.invalid';
  if student=guardian or student=outsider or guardian=outsider then raise exception 'Test accounts must be distinct'; end if;
  insert into moonlight_private.learners(user_id) values(student) on conflict do nothing;
  insert into moonlight_private.guardians(learner_id,guardian_id) values(student,guardian) on conflict do nothing;
  if exists(select 1 from moonlight_private.learners where user_id=outsider)
     or exists(select 1 from moonlight_private.guardians where guardian_id=outsider)
     then raise exception 'Outsider unexpectedly assigned'; end if;
end $$;
commit;
select 'PASS: disposable test roles assigned' as result;
