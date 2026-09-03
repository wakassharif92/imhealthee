create extension if not exists pgcrypto;

create table if not exists public.food_logs (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  profile_id text not null,
  entry_type text not null default 'food',
  text text,
  image_url text,
  drink_name text,
  drink_amount_ml integer,
  drink_tags text[] not null default '{}',
  estimated_calories_kcal integer,
  estimated_protein_g integer,
  estimated_carbs_g integer,
  estimated_fat_g integer,
  nutrition_source text,
  nutrition_calculated_at timestamptz,
  visibility text not null default 'private',
  created_at timestamptz not null default timezone('utc', now())
);

alter table public.food_logs
  add column if not exists entry_type text not null default 'food';

alter table public.food_logs
  add column if not exists drink_name text;

alter table public.food_logs
  add column if not exists drink_amount_ml integer;

alter table public.food_logs
  add column if not exists drink_tags text[] not null default '{}';

alter table public.food_logs
  add column if not exists estimated_calories_kcal integer,
  add column if not exists estimated_protein_g integer,
  add column if not exists estimated_carbs_g integer,
  add column if not exists estimated_fat_g integer,
  add column if not exists nutrition_source text,
  add column if not exists nutrition_calculated_at timestamptz;

create index if not exists food_logs_user_profile_created_at_idx
  on public.food_logs (user_id, profile_id, created_at desc);

create index if not exists food_logs_user_profile_entry_type_created_at_idx
  on public.food_logs (user_id, profile_id, entry_type, created_at desc);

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
