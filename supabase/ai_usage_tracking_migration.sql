-- Records what every Atom AI call actually cost, in tokens.
--
-- Why this exists: the app meters "credits", but a credit is an arbitrary
-- unit we invented — it says nothing about real spend. Measuring found a
-- single food scan costing 3,338 tokens where 2,914 of them were the model's
-- hidden "thinking", and that only came to light because someone happened to
-- look. Without this table the same class of problem stays invisible, and
-- once billing moves to pay-as-you-go it is invisible *and* billable.
--
-- The questions this makes answerable:
--   * which feature actually costs the most
--   * what an average free user costs per month
--   * whether 600 credits is priced above or below what it consumes
--   * whether a prompt change made things cheaper or more expensive

create table if not exists public.ai_usage (
  id uuid primary key default gen_random_uuid(),
  -- Null when the caller could not be identified; the row is still worth
  -- keeping for total-cost figures.
  user_id text,
  -- The Atom AI request type: food_scan, daily_summary, diet_review,
  -- meal_plan_check, emotion_support, and so on.
  request_type text not null,
  provider text not null,
  model text not null,
  prompt_tokens integer not null default 0,
  completion_tokens integer not null default 0,
  -- Billed but never shown to anyone. Broken out separately because it is
  -- the part most likely to be quietly enormous.
  reasoning_tokens integer not null default 0,
  total_tokens integer not null default 0,
  -- False when the provider call failed. Failed attempts can still burn
  -- tokens, and a provider that fails often is worth spotting.
  succeeded boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists ai_usage_created_idx
  on public.ai_usage (created_at desc);
create index if not exists ai_usage_type_idx
  on public.ai_usage (request_type, created_at desc);
create index if not exists ai_usage_user_idx
  on public.ai_usage (user_id, created_at desc);

-- No policies on purpose. RLS on with nothing granted means only the service
-- role reaches it — the edge function writes, the SQL editor reads, and app
-- users can neither see nor alter their own cost data.
alter table public.ai_usage enable row level security;
