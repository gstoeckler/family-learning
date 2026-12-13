-- Weekly reports: disabled until explicitly opted in. Run after migration 003.
begin;
create table moonlight_private.report_subscriptions (
 learner_id uuid not null,
 guardian_id uuid not null,
 enabled boolean not null default false,
 opted_in_at timestamptz,
 primary key(learner_id,guardian_id),
 foreign key(learner_id,guardian_id) references moonlight_private.guardians(learner_id,guardian_id) on delete cascade,
 check(not enabled or opted_in_at is not null)
);
alter table moonlight_private.report_subscriptions enable row level security;
revoke all on moonlight_private.report_subscriptions from public,anon,authenticated;
-- Server-only, claims once. Pending/failed deliveries require manual review, never automatic resend.
create function public.ml_claim_weekly_report()
returns jsonb language plpgsql security definer set search_path=''
as $$
declare local_now timestamp:=now() at time zone 'Europe/Berlin'; cutoff timestamp; from_at timestamptz; to_at timestamptz; week date; rec record; claimed integer; summary jsonb;
begin
 if extract(isodow from local_now)<>7 or local_now::time<time '18:00' or local_now::time>=time '22:00' then return null;end if;
 cutoff:=local_now::date+time '18:00';week:=local_now::date-7;
 from_at:=(cutoff-interval '7 days') at time zone 'Europe/Berlin';to_at:=cutoff at time zone 'Europe/Berlin';
 for rec in select sub.learner_id,sub.guardian_id,u.email from moonlight_private.report_subscriptions sub
  join auth.users u on u.id=sub.guardian_id
  where sub.enabled and sub.opted_in_at is not null and u.email_confirmed_at is not null and u.email is not null
  and lower(u.email) not like '%@example.invalid'
  order by sub.learner_id,sub.guardian_id loop
  insert into moonlight_private.report_deliveries(learner_id,guardian_id,week_start,status) values(rec.learner_id,rec.guardian_id,week,'pending') on conflict do nothing;
  get diagnostics claimed=row_count;
  if claimed=0 then continue;end if;
  select jsonb_build_object('from',from_at,'to',to_at,
   'sessions',(select count(*) from public.ml_sessions s where s.learner_id=rec.learner_id and s.ended_at>=from_at and s.ended_at<to_at),
   'active_seconds',(select coalesce(sum(s.active_seconds),0) from public.ml_sessions s where s.learner_id=rec.learner_id and s.ended_at>=from_at and s.ended_at<to_at),
   'goals_met',(select count(*) from public.ml_sessions s where s.learner_id=rec.learner_id and s.ended_at>=from_at and s.ended_at<to_at and s.goal_met),
   'first_attempts',(select count(*) from public.ml_attempts a where a.learner_id=rec.learner_id and a.occurred_at>=from_at and a.occurred_at<to_at and a.first_attempt and not a.hint_used),
   'first_correct',(select count(*) from public.ml_attempts a where a.learner_id=rec.learner_id and a.occurred_at>=from_at and a.occurred_at<to_at and a.first_attempt and not a.hint_used and a.correct),
   'due_reviews',(select count(*) from public.ml_reviews r where r.learner_id=rec.learner_id and r.due_at<=now()),
   'topics',(select coalesce(jsonb_agg(to_jsonb(t)),'[]'::jsonb) from (select s.pack_id,a.topic_id,count(*) as attempts,count(*) filter(where a.correct) as correct from public.ml_attempts a join public.ml_sessions s on s.learner_id=a.learner_id and s.id=a.session_id where a.learner_id=rec.learner_id and a.occurred_at>=from_at and a.occurred_at<to_at and a.first_attempt and not a.hint_used group by s.pack_id,a.topic_id)t)) into summary;
  return jsonb_build_object('learner_id',rec.learner_id,'guardian_id',rec.guardian_id,'week_start',week,'email',rec.email,'summary',summary);
 end loop;
 return null;
end $$;
create function public.ml_finish_weekly_report(p_learner uuid,p_guardian uuid,p_week date,p_accepted boolean)
returns boolean language plpgsql security definer set search_path=''
as $$
begin
 update moonlight_private.report_deliveries set status=case when p_accepted then 'sent' else 'failed' end,sent_at=case when p_accepted then now() else null end
 where learner_id=p_learner and guardian_id=p_guardian and week_start=p_week and status='pending';
 return found;
end $$;
revoke all on function public.ml_claim_weekly_report(),public.ml_finish_weekly_report(uuid,uuid,date,boolean) from public,anon,authenticated;
grant execute on function public.ml_claim_weekly_report(),public.ml_finish_weekly_report(uuid,uuid,date,boolean) to service_role;
commit;
