create extension if not exists "pgcrypto";

create table if not exists public.meal_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  title text not null,
  purpose text not null,
  source text not null default 'custom',
  notes text not null default '',
  ai_review text not null default '',
  items jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.meal_plan_item_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  plan_id uuid not null references public.meal_plans(id) on delete cascade,
  item_id text not null,
  log_date date not null,
  status text not null check (status in ('followed', 'skipped')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, profile_id, plan_id, item_id, log_date)
);

create index if not exists meal_plans_user_profile_created_idx
on public.meal_plans (user_id, profile_id, created_at desc);

create index if not exists meal_plan_item_logs_user_profile_date_idx
on public.meal_plan_item_logs (user_id, profile_id, log_date desc);

alter table public.meal_plans enable row level security;
alter table public.meal_plan_item_logs enable row level security;

drop policy if exists "meal plans owner select" on public.meal_plans;
create policy "meal plans owner select"
on public.meal_plans
for select
using (auth.uid() = user_id);

drop policy if exists "meal plans owner insert" on public.meal_plans;
create policy "meal plans owner insert"
on public.meal_plans
for insert
with check (auth.uid() = user_id);

drop policy if exists "meal plans owner update" on public.meal_plans;
create policy "meal plans owner update"
on public.meal_plans
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "meal plans owner delete" on public.meal_plans;
create policy "meal plans owner delete"
on public.meal_plans
for delete
using (auth.uid() = user_id);

drop policy if exists "meal plan item logs owner select" on public.meal_plan_item_logs;
create policy "meal plan item logs owner select"
on public.meal_plan_item_logs
for select
using (auth.uid() = user_id);

drop policy if exists "meal plan item logs owner insert" on public.meal_plan_item_logs;
create policy "meal plan item logs owner insert"
on public.meal_plan_item_logs
for insert
with check (auth.uid() = user_id);

drop policy if exists "meal plan item logs owner update" on public.meal_plan_item_logs;
create policy "meal plan item logs owner update"
on public.meal_plan_item_logs
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "meal plan item logs owner delete" on public.meal_plan_item_logs;
create policy "meal plan item logs owner delete"
on public.meal_plan_item_logs
for delete
using (auth.uid() = user_id);
