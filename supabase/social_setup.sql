create extension if not exists pgcrypto;

create table if not exists public.app_users (
  app_user_id text primary key,
  email text not null unique,
  name text not null,
  has_ai_consent boolean not null default false,
  ai_consent_granted_at timestamptz,
  height_cm double precision,
  weight_kg double precision,
  height_display_unit text,
  date_of_birth timestamptz,
  country text,
  gender text,
  profiles jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default timezone('utc', now())
);

alter table public.app_users
  add column if not exists has_ai_consent boolean not null default false,
  add column if not exists ai_consent_granted_at timestamptz,
  add column if not exists height_cm double precision,
  add column if not exists weight_kg double precision,
  add column if not exists height_display_unit text,
  add column if not exists date_of_birth timestamptz,
  add column if not exists country text,
  add column if not exists gender text,
  add column if not exists profiles jsonb not null default '[]'::jsonb;

create table if not exists public.social_connections (
  id uuid primary key default gen_random_uuid(),
  sender_email text not null,
  sender_name text not null,
  recipient_email text not null,
  recipient_name text not null,
  status text not null default 'pending',
  created_at timestamptz not null default timezone('utc', now()),
  constraint social_connections_status_check
    check (status in ('pending', 'accepted'))
);

create index if not exists app_users_email_idx
  on public.app_users (email);

create index if not exists social_connections_sender_email_idx
  on public.social_connections (sender_email);

create index if not exists social_connections_recipient_email_idx
  on public.social_connections (recipient_email);

create unique index if not exists social_connections_unique_pair_idx
  on public.social_connections (
    least(sender_email, recipient_email),
    greatest(sender_email, recipient_email)
  );

alter table public.app_users enable row level security;
alter table public.social_connections enable row level security;

drop policy if exists "anon can read app_users" on public.app_users;
create policy "anon can read app_users"
  on public.app_users
  for select
  to anon, authenticated
  using (true);

drop policy if exists "anon can upsert app_users" on public.app_users;
create policy "anon can upsert app_users"
  on public.app_users
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "anon can update app_users" on public.app_users;
create policy "anon can update app_users"
  on public.app_users
  for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists "anon can read social_connections" on public.social_connections;
create policy "anon can read social_connections"
  on public.social_connections
  for select
  to anon, authenticated
  using (true);

drop policy if exists "anon can insert social_connections" on public.social_connections;
create policy "anon can insert social_connections"
  on public.social_connections
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "anon can update social_connections" on public.social_connections;
create policy "anon can update social_connections"
  on public.social_connections
  for update
  to anon, authenticated
  using (true)
  with check (true);
