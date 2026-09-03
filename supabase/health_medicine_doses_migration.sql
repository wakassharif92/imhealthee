create extension if not exists "pgcrypto";

-- Medicines can now be scheduled multiple times a day. Each dose is
-- {"id": "...", "label": "Morning", "hour": 9, "minute": 0}.
alter table public.health_medicines
  add column if not exists doses jsonb not null default '[]'::jsonb;

-- Backfill existing single-reminder medicines into the new doses array so
-- they keep showing up after this migration runs.
update public.health_medicines
set doses = jsonb_build_array(
  jsonb_build_object(
    'id', 'legacy',
    'label', 'Reminder',
    'hour', reminder_hour,
    'minute', reminder_minute
  )
)
where jsonb_array_length(doses) = 0;

create table if not exists public.health_medicine_intake_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  medicine_id uuid not null references public.health_medicines(id) on delete cascade,
  dose_id text not null,
  log_date date not null,
  status text not null default 'taken',
  taken_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint health_medicine_intake_logs_status_check
    check (status in ('taken', 'pending'))
);

create unique index if not exists health_medicine_intake_logs_unique_idx
  on public.health_medicine_intake_logs (
    user_id, profile_id, medicine_id, dose_id, log_date
  );

create index if not exists health_medicine_intake_logs_range_idx
  on public.health_medicine_intake_logs (user_id, profile_id, log_date desc);

alter table public.health_medicine_intake_logs enable row level security;

drop policy if exists "health medicine intake logs owner select" on public.health_medicine_intake_logs;
create policy "health medicine intake logs owner select"
on public.health_medicine_intake_logs
for select
using (auth.uid() = user_id);

drop policy if exists "health medicine intake logs owner insert" on public.health_medicine_intake_logs;
create policy "health medicine intake logs owner insert"
on public.health_medicine_intake_logs
for insert
with check (auth.uid() = user_id);

drop policy if exists "health medicine intake logs owner update" on public.health_medicine_intake_logs;
create policy "health medicine intake logs owner update"
on public.health_medicine_intake_logs
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
