alter table public.food_logs
  add column if not exists estimated_calories_kcal integer,
  add column if not exists estimated_protein_g integer,
  add column if not exists estimated_carbs_g integer,
  add column if not exists estimated_fat_g integer,
  add column if not exists nutrition_source text,
  add column if not exists nutrition_calculated_at timestamptz;
