-- Moonlight Academy V2: initial private data model. Run once in a new project.
-- No personal data, credentials, or user accounts are created by this migration.
begin;
create schema if not exists moonlight_private;
revoke all on schema moonlight_private from public, anon, authenticated;
create table moonlight_private.learners (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table moonlight_private.guardians (
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  guardian_id uuid not null references auth.users(id) on delete cascade,
  primary key (learner_id,guardian_id),
  check (learner_id <> guardian_id)
);
alter table moonlight_private.learners enable row level security;
alter table moonlight_private.guardians enable row level security;
revoke all on all tables in schema moonlight_private from public, anon, authenticated;
-- Provisioning is performed by a database administrator, never by client metadata.
create function moonlight_private.is_learner(p_user uuid)
returns boolean language sql stable security definer set search_path = ''
as $$ select p_user = (select auth.uid()) and exists
  (select 1 from moonlight_private.learners l where l.user_id=p_user) $$;
revoke all on function moonlight_private.is_learner(uuid) from public, anon, authenticated;
grant usage on schema moonlight_private to authenticated;
grant execute on function moonlight_private.is_learner(uuid) to authenticated;

create table public.ml_sessions (
  id uuid primary key,
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  pack_id text not null check(length(pack_id) between 1 and 150),
  started_at timestamptz not null,
  ended_at timestamptz not null check(ended_at>=started_at),
  active_seconds integer not null check(active_seconds between 0 and 86400),
  goal_kind text not null check(goal_kind in ('time','score','vocabulary','topic')),
  goal_target integer not null check(goal_target>0),
  goal_met boolean not null,
  unique(learner_id,id)
);
create table public.ml_attempts (
  id uuid primary key,
  learner_id uuid not null,
  session_id uuid not null,
  topic_id text not null check(length(topic_id) between 1 and 150),
  item_id text not null check(length(item_id) between 1 and 150),
  occurred_at timestamptz not null,
  first_attempt boolean not null,
  hint_used boolean not null default false,
  correct boolean not null,
  foreign key(learner_id,session_id) references public.ml_sessions(learner_id,id) on delete cascade
);
create unique index ml_attempts_first_once on public.ml_attempts(session_id,item_id) where first_attempt;
create table public.ml_reviews (
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  pack_id text not null check(length(pack_id) between 1 and 150),
  item_id text not null check(length(item_id) between 1 and 150),
  mode text not null check(mode in ('cards','forward','reverse','listen','dictation','context','explain')),
  level smallint not null check(level between 0 and 5),
  due_at timestamptz not null,
  reviewed_at timestamptz not null,
  primary key(learner_id,pack_id,item_id,mode)
);
create table public.ml_pins (
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  pack_id text not null,
  hook_id text not null,
  note text not null default '' check(length(note)<=4000),
  updated_at timestamptz not null default now(),
  primary key(learner_id,pack_id,hook_id)
);
create table public.ml_exam_plans (
  id uuid primary key,
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  pack_id text not null,
  exam_on date not null,
  daily_minutes integer not null check(daily_minutes between 5 and 240),
  scope jsonb not null default '[]'::jsonb check(jsonb_typeof(scope)='array'),
  updated_at timestamptz not null default now()
);
create index ml_sessions_learner_date on public.ml_sessions(learner_id,ended_at);
create index ml_attempts_learner_date on public.ml_attempts(learner_id,occurred_at);
create index ml_reviews_learner_due on public.ml_reviews(learner_id,due_at);

-- Default-deny anonymous access. Learners can access only their own rows.
do $$
declare t text;
begin
  foreach t in array array['ml_sessions','ml_attempts','ml_reviews','ml_pins','ml_exam_plans'] loop
    execute format('alter table public.%I enable row level security',t);
    execute format('revoke all on public.%I from public, anon, authenticated',t);
    execute format('grant select,insert on public.%I to authenticated',t);
    execute format('create policy own_select on public.%I for select to authenticated using (moonlight_private.is_learner(learner_id))',t);
    execute format('create policy own_insert on public.%I for insert to authenticated with check (moonlight_private.is_learner(learner_id))',t);
  end loop;
  foreach t in array array['ml_reviews','ml_pins','ml_exam_plans'] loop
    execute format('grant update,delete on public.%I to authenticated',t);
    execute format('create policy own_update on public.%I for update to authenticated using (moonlight_private.is_learner(learner_id)) with check (moonlight_private.is_learner(learner_id))',t);
    execute format('create policy own_delete on public.%I for delete to authenticated using (moonlight_private.is_learner(learner_id))',t);
  end loop;
end $$;

-- A guardian gets only aggregate results, not raw attempts, notes or exam plans.
-- Explicit membership verification inside every security-definer endpoint.
create function public.ml_my_learners()
returns table(learner_id uuid)
language sql stable security definer set search_path = ''
as $$ select g.learner_id from moonlight_private.guardians g
where g.guardian_id=(select auth.uid()) $$;
revoke all on function public.ml_my_learners() from public, anon, authenticated;
grant execute on function public.ml_my_learners() to authenticated;

create function public.ml_parent_summary(p_learner uuid,p_from timestamptz,p_to timestamptz)
returns jsonb language plpgsql stable security definer set search_path = ''
as $$
declare result jsonb;
begin
  if auth.uid() is null or not exists
    (select 1 from moonlight_private.guardians g where g.guardian_id=auth.uid() and g.learner_id=p_learner)
    then raise exception 'Not authorized' using errcode='42501'; end if;
  if p_from is null or p_to is null or p_to<=p_from or p_to-p_from>interval '31 days'
    then raise exception 'Invalid reporting window'; end if;
  select jsonb_build_object(
    'from',p_from,'to',p_to,
    'sessions',(select count(*) from public.ml_sessions s where s.learner_id=p_learner and s.ended_at>=p_from and s.ended_at<p_to),
    'active_seconds',(select coalesce(sum(s.active_seconds),0) from public.ml_sessions s where s.learner_id=p_learner and s.ended_at>=p_from and s.ended_at<p_to),
    'goals_met',(select count(*) from public.ml_sessions s where s.learner_id=p_learner and s.ended_at>=p_from and s.ended_at<p_to and s.goal_met),
    'first_attempts',(select count(*) from public.ml_attempts a where a.learner_id=p_learner and a.occurred_at>=p_from and a.occurred_at<p_to and a.first_attempt and not a.hint_used),
    'first_correct',(select count(*) from public.ml_attempts a where a.learner_id=p_learner and a.occurred_at>=p_from and a.occurred_at<p_to and a.first_attempt and not a.hint_used and a.correct),
    'due_reviews',(select count(*) from public.ml_reviews r where r.learner_id=p_learner and r.due_at<=now()),
    'topics',(select coalesce(jsonb_agg(to_jsonb(t)),'[]'::jsonb) from
      (select s.pack_id,a.topic_id,count(*) as attempts,count(*) filter(where a.correct) as correct
       from public.ml_attempts a join public.ml_sessions s on s.learner_id=a.learner_id and s.id=a.session_id
       where a.learner_id=p_learner and a.occurred_at>=p_from and a.occurred_at<p_to and a.first_attempt and not a.hint_used
       group by s.pack_id,a.topic_id) t)
  ) into result;
  return result;
end $$;
revoke all on function public.ml_parent_summary(uuid,timestamptz,timestamptz) from public, anon, authenticated;
grant execute on function public.ml_parent_summary(uuid,timestamptz,timestamptz) to authenticated;

-- Delivery bookkeeping only, not a configured mail service.
create table moonlight_private.report_deliveries (
  learner_id uuid not null references moonlight_private.learners(user_id) on delete cascade,
  guardian_id uuid not null references auth.users(id) on delete cascade,
  week_start date not null,
  status text not null check(status in ('pending','sent','failed')),
  sent_at timestamptz,
  primary key(learner_id,guardian_id,week_start),
  foreign key(learner_id,guardian_id) references moonlight_private.guardians(learner_id,guardian_id) on delete cascade
);
alter table moonlight_private.report_deliveries enable row level security;
revoke all on moonlight_private.report_deliveries from public, anon, authenticated;
commit;
