create table if not exists public.subscription_memberships (
  user_id text primary key,
  app_account_token text unique,
  product_id text,
  plan text not null default 'free',
  status text not null default 'free',
  started_at timestamptz not null default now(),
  renewal_date timestamptz not null default now(),
  cancel_at timestamptz,
  will_cancel_at_period_end boolean not null default false,
  original_transaction_id text,
  latest_transaction_id text,
  environment text,
  raw_payload jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.subscription_usage (
  user_id text not null,
  period_key text not null,
  ai_used integer not null default 0,
  image_used integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, period_key)
);

create index if not exists subscription_memberships_app_account_token_idx
  on public.subscription_memberships (app_account_token);

alter table public.subscription_memberships enable row level security;
alter table public.subscription_usage enable row level security;

drop policy if exists "subscription memberships read/write" on public.subscription_memberships;
create policy "subscription memberships read/write"
  on public.subscription_memberships
  for all
  using (true)
  with check (true);

drop policy if exists "subscription usage read/write" on public.subscription_usage;
create policy "subscription usage read/write"
  on public.subscription_usage
  for all
  using (true)
  with check (true);
