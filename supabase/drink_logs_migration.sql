alter table public.food_logs
  add column if not exists entry_type text not null default 'food';

alter table public.food_logs
  add column if not exists drink_name text;

alter table public.food_logs
  add column if not exists drink_amount_ml integer;

alter table public.food_logs
  add column if not exists drink_tags text[] not null default '{}';

create index if not exists food_logs_user_profile_entry_type_created_at_idx
  on public.food_logs (user_id, profile_id, entry_type, created_at desc);

