create extension if not exists "pgcrypto";

create table if not exists public.reading_books (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  title text not null,
  author text not null default '',
  cover_url text not null default '',
  total_pages integer not null check (total_pages > 0),
  current_page integer not null default 0 check (current_page >= 0),
  daily_page_target integer not null default 5 check (daily_page_target > 0),
  reminder_mode text not null default 'Night reading',
  reminder_hour integer not null default 21,
  reminder_minute integer not null default 0,
  interval_minutes integer not null default 120,
  is_finished boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.reading_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  profile_id text not null,
  book_id uuid not null references public.reading_books(id) on delete cascade,
  pages_read integer not null check (pages_read > 0),
  read_at timestamptz not null default now(),
  note text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists reading_books_user_profile_created_idx
on public.reading_books (user_id, profile_id, created_at desc);

create index if not exists reading_logs_user_profile_read_idx
on public.reading_logs (user_id, profile_id, read_at desc);

alter table public.reading_books enable row level security;
alter table public.reading_logs enable row level security;

drop policy if exists "reading books owner select" on public.reading_books;
create policy "reading books owner select"
on public.reading_books
for select
using (auth.uid() = user_id);

drop policy if exists "reading books owner insert" on public.reading_books;
create policy "reading books owner insert"
on public.reading_books
for insert
with check (auth.uid() = user_id);

drop policy if exists "reading books owner update" on public.reading_books;
create policy "reading books owner update"
on public.reading_books
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "reading books owner delete" on public.reading_books;
create policy "reading books owner delete"
on public.reading_books
for delete
using (auth.uid() = user_id);

drop policy if exists "reading logs owner select" on public.reading_logs;
create policy "reading logs owner select"
on public.reading_logs
for select
using (auth.uid() = user_id);

drop policy if exists "reading logs owner insert" on public.reading_logs;
create policy "reading logs owner insert"
on public.reading_logs
for insert
with check (auth.uid() = user_id);

drop policy if exists "reading logs owner update" on public.reading_logs;
create policy "reading logs owner update"
on public.reading_logs
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "reading logs owner delete" on public.reading_logs;
create policy "reading logs owner delete"
on public.reading_logs
for delete
using (auth.uid() = user_id);
