create extension if not exists pgcrypto;

create table if not exists public.ai_insights (
  id uuid primary key default gen_random_uuid(),
  user_id text not null,
  profile_id text not null,
  type text not null,
  source_type text not null,
  title text not null,
  context_summary text not null default '',
  result text not null,
  details jsonb,
  related_date timestamptz,
  created_at timestamptz not null default timezone('utc', now())
);

alter table public.ai_insights
  add column if not exists details jsonb;

create index if not exists ai_insights_user_profile_created_idx
  on public.ai_insights (user_id, profile_id, created_at desc);

alter table public.ai_insights enable row level security;

drop policy if exists "ai insights select anon" on public.ai_insights;
create policy "ai insights select anon"
on public.ai_insights
for select
to anon, authenticated
using (true);

drop policy if exists "ai insights insert anon" on public.ai_insights;
create policy "ai insights insert anon"
on public.ai_insights
for insert
to anon, authenticated
with check (true);
