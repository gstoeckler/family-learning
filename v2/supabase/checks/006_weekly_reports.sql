-- Structural and access check before real subscriptions exist.
begin;
do $$
begin
 if exists(select 1 from moonlight_private.report_subscriptions where enabled) then raise exception 'Do not run after activating recipients';end if;
 if has_function_privilege('anon','public.ml_claim_weekly_report()','EXECUTE') or has_function_privilege('authenticated','public.ml_claim_weekly_report()','EXECUTE') then raise exception 'FAIL report claim privileges';end if;
 if has_function_privilege('anon','public.ml_finish_weekly_report(uuid,uuid,date,boolean)','EXECUTE') or has_function_privilege('authenticated','public.ml_finish_weekly_report(uuid,uuid,date,boolean)','EXECUTE') then raise exception 'FAIL report finish privileges';end if;
 if not has_function_privilege('service_role','public.ml_claim_weekly_report()','EXECUTE') or not has_function_privilege('service_role','public.ml_finish_weekly_report(uuid,uuid,date,boolean)','EXECUTE') then raise exception 'FAIL worker access';end if;
 if not exists(select 1 from pg_tables where schemaname='moonlight_private' and tablename='report_subscriptions' and rowsecurity) then raise exception 'FAIL subscription RLS';end if;
end $$;
set local role service_role;
do $$ begin if public.ml_claim_weekly_report() is not null then raise exception 'FAIL report claimed before activation';end if;end $$;
reset role;
rollback;
select 'PASS: report access and disabled-by-default dispatch' as result;
