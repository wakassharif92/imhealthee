create extension if not exists "pgcrypto";

create table if not exists public.emotion_check_ins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  emotion text not null,
  intensity integer not null default 5 check (intensity between 1 and 10),
  reason text not null default '',
  ai_advice text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists emotion_check_ins_user_profile_created_idx
on public.emotion_check_ins (user_id, profile_id, created_at desc);

alter table public.emotion_check_ins enable row level security;

drop policy if exists "emotion check ins owner select" on public.emotion_check_ins;
create policy "emotion check ins owner select"
on public.emotion_check_ins
for select
using (auth.uid() = user_id);

drop policy if exists "emotion check ins owner insert" on public.emotion_check_ins;
create policy "emotion check ins owner insert"
on public.emotion_check_ins
for insert
with check (auth.uid() = user_id);

drop policy if exists "emotion check ins owner update" on public.emotion_check_ins;
create policy "emotion check ins owner update"
on public.emotion_check_ins
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "emotion check ins owner delete" on public.emotion_check_ins;
create policy "emotion check ins owner delete"
on public.emotion_check_ins
for delete
using (auth.uid() = user_id);
