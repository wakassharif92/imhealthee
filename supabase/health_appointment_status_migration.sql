-- Lets a user record what actually happened at a doctor visit once its time
-- has passed: attended or skipped. An appointment is a single event, so the
-- outcome lives on the row itself rather than in a per-day log table.
alter table public.health_appointments
  add column if not exists status text not null default 'pending';
