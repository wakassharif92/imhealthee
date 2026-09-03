-- Vital reading reminders: a user can be reminded to take a vital reading
-- (glucose, blood pressure, temperature, etc.) on chosen weekdays at chosen
-- times of day — same weekday+time mechanism as medicines, but decoupled
-- from any single medicine since a reading isn't always tied to one.
create table if not exists public.health_vital_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  type text not null,
  -- ISO weekdays (1 = Monday ... 7 = Sunday) this reminder fires on. Empty
  -- array means every day.
  days integer[] not null default '{}',
  -- [{"id": "...", "label": "...", "hour": 8, "minute": 0}, ...]
  times jsonb not null default '[]',
  notes text not null default '',
  created_at timestamptz not null default now(),
  discontinued_at timestamptz
);

create index if not exists health_vital_reminders_user_profile_idx
  on public.health_vital_reminders (user_id, profile_id, created_at desc);

alter table public.health_vital_reminders enable row level security;

drop policy if exists "health vital reminders owner select" on public.health_vital_reminders;
create policy "health vital reminders owner select"
on public.health_vital_reminders
for select
using (auth.uid() = user_id);

drop policy if exists "health vital reminders owner insert" on public.health_vital_reminders;
create policy "health vital reminders owner insert"
on public.health_vital_reminders
for insert
with check (auth.uid() = user_id);

drop policy if exists "health vital reminders owner update" on public.health_vital_reminders;
create policy "health vital reminders owner update"
on public.health_vital_reminders
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);
