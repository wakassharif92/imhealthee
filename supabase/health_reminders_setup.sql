-- General health reminders: an operation, surgery, test, physiotherapy
-- session, dressing change or follow-up — anything that is not a medicine
-- dose or a vital reading. A reminder either fires once on `specific_date`
-- or repeats weekly on `days` at `times`.
create table if not exists public.health_reminders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  title text not null,
  category text not null default 'Other',
  -- ISO weekdays (1 = Monday ... 7 = Sunday). Empty means every day.
  -- Ignored when specific_date is set.
  days integer[] not null default '{}',
  -- [{"id": "...", "label": "...", "hour": 8, "minute": 0}, ...]
  times jsonb not null default '[]',
  notes text not null default '',
  specific_date timestamptz,
  created_at timestamptz not null default now(),
  discontinued_at timestamptz
);

create index if not exists health_reminders_user_profile_idx
  on public.health_reminders (user_id, profile_id, created_at desc);

alter table public.health_reminders enable row level security;

drop policy if exists "health reminders owner select" on public.health_reminders;
create policy "health reminders owner select"
on public.health_reminders for select using (auth.uid() = user_id);

drop policy if exists "health reminders owner insert" on public.health_reminders;
create policy "health reminders owner insert"
on public.health_reminders for insert with check (auth.uid() = user_id);

drop policy if exists "health reminders owner update" on public.health_reminders;
create policy "health reminders owner update"
on public.health_reminders for update
using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "health reminders owner delete" on public.health_reminders;
create policy "health reminders owner delete"
on public.health_reminders for delete using (auth.uid() = user_id);
