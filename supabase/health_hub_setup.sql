create extension if not exists "pgcrypto";

create table if not exists public.health_medicines (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  name text not null,
  form text not null,
  dose text not null,
  reminder_hour integer not null default 9,
  reminder_minute integer not null default 0,
  notes text not null default '',
  last_taken_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.health_vitals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  type text not null,
  value text not null,
  second_value text not null default '',
  notes text not null default '',
  logged_at timestamptz not null default now()
);

create table if not exists public.health_appointments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  doctor_name text not null,
  reason text not null default '',
  notes text not null default '',
  appointment_at timestamptz not null,
  created_at timestamptz not null default now()
);

create table if not exists public.health_records (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  type text not null,
  title text not null,
  body text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists health_medicines_user_profile_idx
  on public.health_medicines (user_id, profile_id, created_at desc);

create index if not exists health_vitals_user_profile_idx
  on public.health_vitals (user_id, profile_id, logged_at desc);

create index if not exists health_appointments_user_profile_idx
  on public.health_appointments (user_id, profile_id, appointment_at asc);

create index if not exists health_records_user_profile_idx
  on public.health_records (user_id, profile_id, created_at desc);

alter table public.health_medicines enable row level security;
alter table public.health_vitals enable row level security;
alter table public.health_appointments enable row level security;
alter table public.health_records enable row level security;

drop policy if exists "health medicines owner select" on public.health_medicines;
create policy "health medicines owner select"
on public.health_medicines
for select
using (auth.uid() = user_id);

drop policy if exists "health medicines owner insert" on public.health_medicines;
create policy "health medicines owner insert"
on public.health_medicines
for insert
with check (auth.uid() = user_id);

drop policy if exists "health medicines owner update" on public.health_medicines;
create policy "health medicines owner update"
on public.health_medicines
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "health vitals owner select" on public.health_vitals;
create policy "health vitals owner select"
on public.health_vitals
for select
using (auth.uid() = user_id);

drop policy if exists "health vitals owner insert" on public.health_vitals;
create policy "health vitals owner insert"
on public.health_vitals
for insert
with check (auth.uid() = user_id);

drop policy if exists "health appointments owner select" on public.health_appointments;
create policy "health appointments owner select"
on public.health_appointments
for select
using (auth.uid() = user_id);

drop policy if exists "health appointments owner insert" on public.health_appointments;
create policy "health appointments owner insert"
on public.health_appointments
for insert
with check (auth.uid() = user_id);

drop policy if exists "health records owner select" on public.health_records;
create policy "health records owner select"
on public.health_records
for select
using (auth.uid() = user_id);

drop policy if exists "health records owner insert" on public.health_records;
create policy "health records owner insert"
on public.health_records
for insert
with check (auth.uid() = user_id);
