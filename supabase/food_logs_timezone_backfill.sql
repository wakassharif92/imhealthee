-- One-off backfill for the created_at timezone bug fixed in FoodEntryModel.
--
-- BACKGROUND: before the fix, the app sent a naive local-time string (no
-- UTC offset) to food_logs.created_at, a timestamptz column. Postgres
-- reinterpreted that naive string as UTC, so every pre-fix row's stored
-- instant is shifted forward by the user's real UTC offset (e.g. +5h for
-- a Pakistan user, +3h for KSA, etc). This script shifts affected rows
-- back by the correct amount, using app_users.country as a best-effort
-- proxy for the user's timezone at the time they logged the entry.
--
-- LIMITATIONS — read before running:
--   1. app_users.country is free text and often empty. Any user with no
--      country set, or a country not listed below, is left untouched
--      rather than guessed at.
--   2. USA/India/Russia etc. span multiple real-world timezones; the
--      offsets below are a single approximation per country. If a
--      meaningful share of your users are in a multi-timezone country,
--      this will only be approximately correct for them.
--   3. Country is the user's CURRENT profile value, not necessarily where
--      they were when they logged a given entry months ago.
--   4. Only rows created BEFORE the cutoff below should be touched — edit
--      the timestamp literal (search for FIX_DEPLOYED_AT) to the moment
--      you deploy the build containing the fix, so any row logged after
--      that point is already correct and must NOT be shifted again.
--
-- Run the SELECT preview first and eyeball the results before uncommenting
-- and running the UPDATE below it. This only needs to run once, against
-- Supabase, by you — not something to automate or re-run. Plain SQL only
-- (no psql \set) so this works directly in the Supabase SQL Editor.

-- 1) Preview affected rows and the offset that would be applied.
--    Edit the FIX_DEPLOYED_AT value in the `with` clause below first.
with cutoff as (
  select '2026-08-29T00:00:00Z'::timestamptz as fix_deployed_at
)
select
  fl.id,
  fl.user_id,
  au.country,
  fl.created_at as current_created_at,
  fl.created_at - case au.country
    when 'Pakistan' then interval '5 hours'
    when 'Saudi Arabia' then interval '3 hours'
    when 'KSA' then interval '3 hours'
    when 'India' then interval '5 hours 30 minutes'
    when 'Kenya' then interval '3 hours'
    else interval '0'
  end as corrected_created_at
from public.food_logs fl
join public.app_users au on au.app_user_id::text = fl.user_id::text
cross join cutoff
where fl.created_at < cutoff.fix_deployed_at
  and au.country in ('Pakistan', 'Saudi Arabia', 'KSA', 'India', 'Kenya')
order by fl.created_at desc;

-- 2) Once the preview above looks right, uncomment and run this to apply
--    it. Make sure the FIX_DEPLOYED_AT value matches what you used above.
-- with cutoff as (
--   select '2026-08-29T00:00:00Z'::timestamptz as fix_deployed_at
-- )
-- update public.food_logs fl
-- set created_at = fl.created_at - case au.country
--     when 'Pakistan' then interval '5 hours'
--     when 'Saudi Arabia' then interval '3 hours'
--     when 'KSA' then interval '3 hours'
--     when 'India' then interval '5 hours 30 minutes'
--     when 'Kenya' then interval '3 hours'
--     else interval '0'
--   end
-- from public.app_users au, cutoff
-- where au.app_user_id::text = fl.user_id::text
--   and fl.created_at < cutoff.fix_deployed_at
--   and au.country in ('Pakistan', 'Saudi Arabia', 'KSA', 'India', 'Kenya');

-- Add more `when 'CountryName' then interval 'X hours'` lines above for
-- any other single-timezone countries your users are concentrated in
-- before running. Multi-timezone countries (USA, etc.) are intentionally
-- left out — there is no single correct offset for them from this data.
