-- Read-only structural check after running migration.
select schemaname,tablename,rowsecurity from pg_tables
where (schemaname='public' and tablename in ('ml_sessions','ml_attempts','ml_reviews','ml_pins','ml_exam_plans'))
or schemaname='moonlight_private' order by schemaname,tablename;
select schemaname,tablename,policyname,roles,cmd from pg_policies
where schemaname='public' and tablename like 'ml_%' order by tablename,cmd;
select table_name,grantee,privilege_type from information_schema.role_table_grants
where table_schema='public' and table_name like 'ml_%' and grantee in ('anon','authenticated')
order by table_name,grantee,privilege_type;
-- Structural checks do not replace multi-account authorization tests.
