alter table public.subscription_usage
  add column if not exists nutrition_used integer not null default 0;
