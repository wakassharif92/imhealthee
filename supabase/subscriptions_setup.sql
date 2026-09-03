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
  nutrition_used integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, period_key)
);

create table if not exists public.subscription_test_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id text,
  email text,
  is_active boolean not null default true,
  plan text not null default 'yearly',
  ai_limit integer not null default 500,
  image_limit integer not null default 100,
  nutrition_limit integer not null default 500,
  profile_limit integer not null default 4,
  notes text,
  expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint subscription_test_accounts_identity_check
    check (user_id is not null or email is not null)
);

alter table public.subscription_usage
  add column if not exists nutrition_used integer not null default 0;

alter table public.subscription_test_accounts
  add column if not exists user_id text,
  add column if not exists email text,
  add column if not exists is_active boolean not null default true,
  add column if not exists plan text not null default 'yearly',
  add column if not exists ai_limit integer not null default 500,
  add column if not exists image_limit integer not null default 100,
  add column if not exists nutrition_limit integer not null default 500,
  add column if not exists profile_limit integer not null default 4,
  add column if not exists notes text,
  add column if not exists expires_at timestamptz,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();

create index if not exists subscription_memberships_app_account_token_idx
  on public.subscription_memberships (app_account_token);

create index if not exists subscription_test_accounts_user_id_idx
  on public.subscription_test_accounts (user_id);

create index if not exists subscription_test_accounts_email_idx
  on public.subscription_test_accounts (lower(email));

create unique index if not exists subscription_test_accounts_user_id_unique_idx
  on public.subscription_test_accounts (user_id)
  where user_id is not null;

create unique index if not exists subscription_test_accounts_email_unique_idx
  on public.subscription_test_accounts (email)
  where email is not null;

alter table public.subscription_memberships enable row level security;
alter table public.subscription_usage enable row level security;
alter table public.subscription_test_accounts enable row level security;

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

drop policy if exists "subscription test accounts read/write" on public.subscription_test_accounts;
create policy "subscription test accounts read/write"
  on public.subscription_test_accounts
  for all
  using (true)
  with check (true);
