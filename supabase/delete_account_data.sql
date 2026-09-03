-- Deletes one account's data across every table. Not executed automatically —
-- review and run this yourself in the Supabase SQL editor.
--
-- Usage:
-- 1. If you only know the email, run this first to find the user_id:
--    select app_user_id, email from public.app_users where email = 'someone@example.com';
-- 2. Replace 'PUT_USER_ID_HERE' below with that user_id (and re-run the whole
--    block below — it's safe to run multiple times for different accounts,
--    one at a time).
-- 3. Note: profiles themselves are stored locally on-device (SharedPreferences),
--    not in Supabase — deleting these rows removes the account's backend data,
--    but the tester's own device still needs its local app data cleared
--    separately (uninstall/reinstall, or Settings > Apps > IMHealthee > Clear storage)
--    to fully "start fresh" from the app's perspective.

-- user_id is typed differently across tables in this schema (some uuid,
-- some text) — every comparison below casts the column to ::text so this
-- works regardless of the underlying column type.
do $$
declare
  target_user_id text := 'PUT_USER_ID_HERE';
  target_email text;
begin
  select email into target_email from public.app_users where app_user_id::text = target_user_id;

  delete from public.food_logs where user_id::text = target_user_id;
  delete from public.step_logs where user_id::text = target_user_id;
  delete from public.subscription_memberships where user_id::text = target_user_id;
  delete from public.subscription_usage where user_id::text = target_user_id;
  delete from public.subscription_test_accounts where user_id::text = target_user_id;
  delete from public.health_medicine_intake_logs where user_id::text = target_user_id;
  delete from public.health_medicines where user_id::text = target_user_id;
  delete from public.health_vitals where user_id::text = target_user_id;
  delete from public.health_appointments where user_id::text = target_user_id;
  delete from public.health_records where user_id::text = target_user_id;
  delete from public.meal_plan_item_logs where user_id::text = target_user_id;
  delete from public.meal_plans where user_id::text = target_user_id;
  delete from public.routine_item_logs where user_id::text = target_user_id;
  delete from public.routine_plans where user_id::text = target_user_id;
  delete from public.emotion_check_ins where user_id::text = target_user_id;
  delete from public.reading_logs where user_id::text = target_user_id;
  delete from public.reading_books where user_id::text = target_user_id;

  if target_email is not null then
    delete from public.social_connections
      where sender_email = target_email or recipient_email = target_email;
  end if;

  delete from public.app_users where app_user_id::text = target_user_id;

  raise notice 'Deleted all data for user_id=%, email=%', target_user_id, target_email;
end $$;
