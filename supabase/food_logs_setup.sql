create extension if not exists pgcrypto;

create table if not exists public.food_logs (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  profile_id text not null,
  text text,
  image_url text,
  visibility text not null default 'private',
  created_at timestamptz not null default timezone('utc', now())
);

create index if not exists food_logs_user_profile_created_at_idx
  on public.food_logs (user_id, profile_id, created_at desc);

alter table public.food_logs enable row level security;

drop policy if exists "anon can read food_logs" on public.food_logs;
create policy "anon can read food_logs"
  on public.food_logs
  for select
  to anon, authenticated
  using (true);

drop policy if exists "anon can insert food_logs" on public.food_logs;
create policy "anon can insert food_logs"
  on public.food_logs
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "anon can update food_logs" on public.food_logs;
create policy "anon can update food_logs"
  on public.food_logs
  for update
  to anon, authenticated
  using (true)
  with check (true);
