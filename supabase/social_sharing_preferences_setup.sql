create extension if not exists pgcrypto;

-- Per-connection, per-direction sharing preferences. Each accepted
-- connection can have up to two rows — one per direction — since what A
-- shares with B is independent of what B shares with A. owner_email is
-- whoever is granting access (the person who opened the sharing settings
-- sheet and picked these categories); the other side of the connection is
-- the viewer.
create table if not exists public.social_sharing_preferences (
  id uuid primary key default gen_random_uuid(),
  connection_id uuid not null references public.social_connections(id) on delete cascade,
  owner_email text not null,
  -- e.g. {meals, water, steps}. See SharingCategories in the Flutter app
  -- for the full fixed list of valid keys.
  categories text[] not null default '{meals}',
  updated_at timestamptz not null default timezone('utc', now())
);

create unique index if not exists social_sharing_preferences_unique_idx
  on public.social_sharing_preferences (connection_id, owner_email);

alter table public.social_sharing_preferences enable row level security;

-- Matches the existing permissive policy convention already used for
-- app_users/social_connections in social_setup.sql.
drop policy if exists "anon can read social_sharing_preferences" on public.social_sharing_preferences;
create policy "anon can read social_sharing_preferences"
  on public.social_sharing_preferences
  for select
  to anon, authenticated
  using (true);

drop policy if exists "anon can upsert social_sharing_preferences" on public.social_sharing_preferences;
create policy "anon can upsert social_sharing_preferences"
  on public.social_sharing_preferences
  for insert
  to anon, authenticated
  with check (true);

drop policy if exists "anon can update social_sharing_preferences" on public.social_sharing_preferences;
create policy "anon can update social_sharing_preferences"
  on public.social_sharing_preferences
  for update
  to anon, authenticated
  using (true)
  with check (true);
