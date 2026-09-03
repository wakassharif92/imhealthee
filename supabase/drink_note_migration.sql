-- Adds a free-text note to drink logs (e.g. "no sugar", "black coffee").
-- The AI reads this note when calculating nutrition for the entry, so the
-- estimate can account for details a preset drink option can't capture.

alter table public.food_logs
  add column if not exists drink_note text;
