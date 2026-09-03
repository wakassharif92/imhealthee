alter table public.health_medicines
  add column if not exists image_urls jsonb not null default '[]'::jsonb;
