-- health_medicines already has an update policy (health_hub_setup.sql) but
-- no delete policy. health_vitals/health_appointments/health_records never
-- had update OR delete policies at all — only select+insert — so editing or
-- deleting any of them was silently blocked by RLS (Postgres returns 0 rows
-- affected, which Supabase then reports as "cannot coerce the result to
-- single json object" since .select().single() got nothing back).

drop policy if exists "health medicines owner delete" on public.health_medicines;
create policy "health medicines owner delete"
on public.health_medicines
for delete
using (auth.uid() = user_id);

drop policy if exists "health vitals owner update" on public.health_vitals;
create policy "health vitals owner update"
on public.health_vitals
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "health vitals owner delete" on public.health_vitals;
create policy "health vitals owner delete"
on public.health_vitals
for delete
using (auth.uid() = user_id);

drop policy if exists "health appointments owner update" on public.health_appointments;
create policy "health appointments owner update"
on public.health_appointments
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "health appointments owner delete" on public.health_appointments;
create policy "health appointments owner delete"
on public.health_appointments
for delete
using (auth.uid() = user_id);

drop policy if exists "health records owner update" on public.health_records;
create policy "health records owner update"
on public.health_records
for update
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "health records owner delete" on public.health_records;
create policy "health records owner delete"
on public.health_records
for delete
using (auth.uid() = user_id);

-- health_vital_reminders already has update (health_vital_reminders_setup.sql)
-- but no delete policy.
drop policy if exists "health vital reminders owner delete" on public.health_vital_reminders;
create policy "health vital reminders owner delete"
on public.health_vital_reminders
for delete
using (auth.uid() = user_id);
