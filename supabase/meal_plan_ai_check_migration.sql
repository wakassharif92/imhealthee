-- The AI plan check scores a plan out of 5 and tags it. A plan can schedule
-- different meals on different weekdays, so each check is stored against the
-- date it was actually run for, in `ai_checks` (keyed "YYYY-MM-DD").
-- ai_score/ai_potential_score/ai_tag keep the most recent check for quick
-- reference. The per-meal macro estimates ride along inside the existing
-- `items` jsonb and need no new column.
alter table public.meal_plans
  add column if not exists ai_score double precision,
  add column if not exists ai_potential_score double precision,
  add column if not exists ai_tag text not null default '',
  add column if not exists ai_checks jsonb not null default '{}'::jsonb;
