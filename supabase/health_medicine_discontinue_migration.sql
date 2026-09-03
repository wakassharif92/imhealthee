-- Lets a user stop a medicine from being scheduled going forward without
-- deleting its history. Medicines stay active through the calendar day
-- discontinued_at falls on, then stop appearing from the next day onward.
alter table public.health_medicines
  add column if not exists discontinued_at timestamptz;
