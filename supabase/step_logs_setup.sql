create extension if not exists pgcrypto;

create table if not exists public.step_logs (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  profile_id text not null,
  date timestamptz not null,
  steps integer not null default 0,
  distance_km double precision not null default 0,
  active_minutes integer not null default 0,
  calories_burned integer not null default 0
);

create unique index if not exists step_logs_user_profile_date_idx
  on public.step_logs (user_id, profile_id, date);

create index if not exists step_logs_user_date_idx
  on public.step_logs (user_id, date desc);

alter table public.step_logs enable row level security;

drop policy if exists "anon can read step_logs" on public.step_logs;
create policy "anon can read step_logs"
  on public.step_logs
  for select
  to anon, authenticated
  using (true);

drop policy if exists "anon can insert step_logs" on public.step_logs;
create policy "anon can insert step_logs"
  on public.step_logs
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "anon can update step_logs" on public.step_logs;
create policy "anon can update step_logs"
  on public.step_logs
  for update
  to anon, authenticated
  using (true)
  with check (true);
