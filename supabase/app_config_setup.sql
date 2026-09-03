create table if not exists public.app_config (
  id bigint not null,
  maintenance_mode boolean null default false,
  message text null,
  maintenance_until timestamp with time zone null,
  updated_at timestamp with time zone null default now(),
  title text null,
  app_version_ios text null,
  force_update_ios boolean null,
  external_link boolean null,
  app_version_android text null,
  force_update_android boolean null,
  is_announcement boolean null,
  announcement_message text null,
  constraint app_config_pkey primary key (id)
);

insert into public.app_config (id, maintenance_mode, is_announcement)
values (1, false, false)
on conflict (id) do nothing;

alter table public.app_config enable row level security;

-- Read-only for everyone (even signed-out users need to see maintenance /
-- force-update state before login). Writes are dashboard/service-role only —
-- no insert/update/delete policy is created for the anon/authenticated roles.
drop policy if exists "app config public read" on public.app_config;
create policy "app config public read"
  on public.app_config
  for select
  using (true);
