-- "Log medicine": recording a dose that was taken as needed rather than on a
-- schedule — a painkiller for a headache, a one-off injection, an
-- antihistamine for an allergy. These are the doses people actually take most
-- often at home, and until now there was nowhere to put them: every intake
-- log had to hang off a scheduled dose with a fixed daily time, which also
-- meant an alarm would fire every day for a medicine taken only occasionally.
--
-- Deliberately additive only. Nothing is dropped or altered, so existing
-- scheduled medicines and their logs keep behaving exactly as before.
--
-- Note on the existing unique index
--   health_medicine_intake_logs_unique_idx
--     (user_id, profile_id, medicine_id, dose_id, log_date)
-- which normally allows one log per dose per day: as-needed logs each get
-- their own freshly generated dose_id, so several can be recorded on the same
-- day without ever colliding. That is why the index does not need touching
-- and dose_id can stay `not null`.

-- 'scheduled' (default, existing behaviour) = has dose times and fires
-- reminders. 'as_needed' = no times, no reminders, logged after the fact.
alter table public.health_medicines
  add column if not exists schedule_type text not null default 'scheduled';

alter table public.health_medicines
  drop constraint if exists health_medicines_schedule_type_check;
alter table public.health_medicines
  add constraint health_medicines_schedule_type_check
  check (schedule_type in ('scheduled', 'as_needed'));

-- kind mirrors the medicine's schedule_type onto the log itself, so history
-- can separate "did you take your scheduled dose?" from "how often did you
-- need this?" without joining back to the medicine every time.
alter table public.health_medicine_intake_logs
  add column if not exists kind text not null default 'scheduled';

alter table public.health_medicine_intake_logs
  drop constraint if exists health_medicine_intake_logs_kind_check;
alter table public.health_medicine_intake_logs
  add constraint health_medicine_intake_logs_kind_check
  check (kind in ('scheduled', 'as_needed'));

-- Why the dose was taken ("fever", "headache after work"). Free text, but the
-- app offers quick-pick chips so the common reasons stay consistent enough to
-- count. Empty for scheduled doses.
alter table public.health_medicine_intake_logs
  add column if not exists note text not null default '';

-- health_medicine_intake_logs has select/insert/update policies but no
-- delete one, so removing a mistakenly logged dose would silently affect
-- zero rows. As-needed entries are typed by hand and will need correcting,
-- so the policy is required, not optional.
drop policy if exists "health medicine intake logs owner delete"
  on public.health_medicine_intake_logs;
create policy "health medicine intake logs owner delete"
on public.health_medicine_intake_logs
for delete
using (auth.uid() = user_id);

-- As-needed history is read as "every time this was taken, newest first",
-- which the existing (user_id, profile_id, log_date desc) index does not
-- serve well once a medicine has many logs.
create index if not exists health_medicine_intake_logs_as_needed_idx
  on public.health_medicine_intake_logs (
    user_id, profile_id, medicine_id, taken_at desc
  )
  where kind = 'as_needed';
