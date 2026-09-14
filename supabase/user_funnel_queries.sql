-- Where users stop, answered from data the app already stores.
--
-- Run these in the Supabase SQL editor. Nothing here writes anything, so they
-- are safe to run repeatedly. Make sure the editor is pointed at the right
-- project first — a missing-table error usually means the wrong project, not
-- a missing migration.
--
-- These answer a different question from Firebase Analytics. Analytics tells
-- you which *screens* people abandoned; these tell you whether they ever got
-- any value out of the app at all. With a small user base these are the more
-- trustworthy numbers, because they count real records rather than sampled
-- events — and a funnel percentage built on 30 users is mostly noise.


-- 0. WHAT ACTUALLY EXISTS
-- Worth running first. If a table below is missing, either the migration was
-- never run or the editor is on the wrong project.
select table_name
from information_schema.tables
where table_schema = 'public'
order by table_name;


-- 1. THE ACTIVATION FUNNEL
-- The single most useful query here. Signing up and then never logging
-- anything is almost always the biggest leak in a tracking app.
with users as (
  select app_user_id, created_at,
         jsonb_array_length(coalesce(profiles, '[]'::jsonb)) as profile_count,
         has_ai_consent
  from public.app_users
),
logged as (
  select distinct user_id from public.food_logs
),
ai_used as (
  select distinct user_id from public.ai_insights
),
paid as (
  select distinct user_id from public.subscription_memberships
  where plan <> 'free'
)
select
  count(*)                                        as signed_up,
  count(*) filter (where u.profile_count > 0)     as created_a_profile,
  count(*) filter (where u.has_ai_consent)        as granted_ai_consent,
  count(*) filter (where l.user_id is not null)   as logged_something,
  count(*) filter (where a.user_id is not null)   as used_ai,
  count(*) filter (where p.user_id is not null)   as subscribed
from users u
left join logged  l on l.user_id = u.app_user_id
left join ai_used a on a.user_id = u.app_user_id
left join paid    p on p.user_id = u.app_user_id;


-- 2. HOW LONG PEOPLE LAST
-- days_active is the honest retention measure: how many separate days did
-- this person actually log anything? 1 means they tried it once and left.
select
  u.app_user_id,
  u.created_at::date                                as signed_up_on,
  count(distinct f.created_at::date)                as days_active,
  count(f.id)                                       as total_entries,
  max(f.created_at)::date                           as last_entry_on,
  current_date - max(f.created_at)::date            as days_since_last_entry
from public.app_users u
left join public.food_logs f on f.user_id = u.app_user_id
group by u.app_user_id, u.created_at
order by u.created_at desc;


-- 3. THE ONE-AND-DONE COUNT
-- People who logged once and never came back. If this number is large, the
-- problem is the first-run experience, not the features.
with per_user as (
  select u.app_user_id,
         count(distinct f.created_at::date) as active_days
  from public.app_users u
  left join public.food_logs f on f.user_id = u.app_user_id
  group by u.app_user_id
)
select
  count(*)                                            as total_users,
  count(*) filter (where active_days = 0)             as never_logged,
  count(*) filter (where active_days = 1)             as logged_one_day_only,
  count(*) filter (where active_days between 2 and 6) as logged_2_to_6_days,
  count(*) filter (where active_days >= 7)            as logged_7_days_or_more
from per_user;


-- 4. DAY-1 / DAY-7 RETENTION BY SIGNUP WEEK
-- Cohorts, so an improvement can be seen as later weeks doing better than
-- earlier ones rather than as one blended average that never moves.
with cohort as (
  select app_user_id, date_trunc('week', created_at)::date as signup_week, created_at
  from public.app_users
)
select
  c.signup_week,
  count(*) as users,
  count(*) filter (
    where exists (
      select 1 from public.food_logs f
      where f.user_id = c.app_user_id
        and f.created_at::date = (c.created_at + interval '1 day')::date
    )
  ) as active_day_1,
  count(*) filter (
    where exists (
      select 1 from public.food_logs f
      where f.user_id = c.app_user_id
        and f.created_at >= c.created_at + interval '6 days'
        and f.created_at <  c.created_at + interval '8 days'
    )
  ) as active_day_7
from cohort c
group by c.signup_week
order by c.signup_week desc;


-- 5. WHICH FEATURES ANYONE ACTUALLY TOUCHES
-- Modules cost time to maintain. This says which ones have users.
select 'food logs'        as feature, count(distinct user_id) as users from public.food_logs
union all select 'AI insights',       count(distinct user_id) from public.ai_insights
union all select 'medicines',         count(distinct user_id) from public.health_medicines
union all select 'vitals',            count(distinct user_id) from public.health_vitals
union all select 'appointments',      count(distinct user_id) from public.health_appointments
union all select 'health records',    count(distinct user_id) from public.health_records
union all select 'meal plans',        count(distinct user_id) from public.meal_plans
union all select 'routine plans',     count(distinct user_id) from public.routine_plans
union all select 'emotion check-ins', count(distinct user_id) from public.emotion_check_ins
order by users desc;


-- 6. AI CREDIT CONSUMPTION PER USER
-- Reads the credits the app already meters. Once billing moves to
-- pay-as-you-go this is the closest available proxy for what a user costs —
-- though it counts credits, not tokens, so a proper ai_usage table would
-- still be needed to see real spend per feature.
select
  su.user_id,
  sm.plan,
  su.period_key,
  su.credits_used
from public.subscription_usage su
left join public.subscription_memberships sm on sm.user_id = su.user_id
order by su.credits_used desc
limit 50;


-- ===================================================================
-- AI COST — needs ai_usage_tracking_migration.sql to have been run
-- ===================================================================

-- 7. WHAT EACH FEATURE COSTS
-- The first thing to look at. Sorted by total spend, not by call count: a
-- feature used rarely but expensively can outweigh a cheap popular one.
select
  request_type,
  count(*)                                   as calls,
  sum(total_tokens)                          as total_tokens,
  round(avg(total_tokens))                   as avg_tokens_per_call,
  sum(reasoning_tokens)                      as reasoning_tokens,
  -- Hidden "thinking" the model billed for but nobody ever saw. A high share
  -- here is the cheapest saving available: disabling thinking on food_scan
  -- alone took it from 3,338 tokens a call to 374.
  round(100.0 * sum(reasoning_tokens) / nullif(sum(total_tokens), 0), 1)
                                             as reasoning_pct
from public.ai_usage
group by request_type
order by total_tokens desc;


-- 8. WHAT A USER COSTS
-- The number that decides whether the pricing works. If an average free user
-- burns more than the plan is worth, every new signup is a loss — and ads
-- make that worse, not better.
select
  u.user_id,
  sm.plan,
  count(*)                  as calls,
  sum(u.total_tokens)       as total_tokens,
  round(avg(u.total_tokens)) as avg_per_call
from public.ai_usage u
left join public.subscription_memberships sm on sm.user_id = u.user_id
where u.user_id is not null
group by u.user_id, sm.plan
order by total_tokens desc
limit 50;


-- 9. DAILY SPEND TREND
-- Watch this once ads start. A sudden climb means either growth or a prompt
-- change that quietly got expensive.
select
  created_at::date        as day,
  count(*)                as calls,
  sum(total_tokens)       as total_tokens,
  sum(reasoning_tokens)   as reasoning_tokens
from public.ai_usage
group by created_at::date
order by day desc
limit 30;


-- 10. PROVIDER HEALTH
-- Which provider is serving traffic, and how often each one fails. Once the
-- Alibaba free quota runs out, qwen failures here should climb and the paid
-- key should start carrying the load — this is how you see that happen.
select
  provider,
  model,
  count(*)                              as calls,
  count(*) filter (where not succeeded) as failures,
  sum(total_tokens)                     as total_tokens
from public.ai_usage
group by provider, model
order by calls desc;
