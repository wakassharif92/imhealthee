-- Unified Atom AI credit system.
-- Adds the new columns the app now reads/writes, and tightens RLS on the
-- subscription tables (previously enabled but fully permissive `using (true)`,
-- meaning any authenticated client could read or write any other user's
-- subscription/usage rows directly). The Apple IAP webhook/sync edge
-- functions both authenticate with the service-role key, which bypasses RLS
-- entirely, so this tightening does not affect them.

alter table public.subscription_usage
  add column if not exists credits_used integer not null default 0;

alter table public.subscription_test_accounts
  add column if not exists credit_limit integer not null default 800;

-- Old columns (ai_used, image_used, nutrition_used, ai_limit, image_limit,
-- nutrition_limit) are intentionally left in place, unused going forward,
-- rather than dropped — no destructive schema change.

drop policy if exists "subscription memberships read/write" on public.subscription_memberships;
create policy "subscription memberships owner read/write"
  on public.subscription_memberships
  for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

drop policy if exists "subscription usage read/write" on public.subscription_usage;
create policy "subscription usage owner read/write"
  on public.subscription_usage
  for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

drop policy if exists "subscription test accounts read/write" on public.subscription_test_accounts;
create policy "subscription test accounts owner read/write"
  on public.subscription_test_accounts
  for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);
