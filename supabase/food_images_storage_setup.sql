insert into storage.buckets (id, name, public)
values ('food-images', 'food-images', true)
on conflict (id) do update
set public = excluded.public;

drop policy if exists "food images public read" on storage.objects;
create policy "food images public read"
on storage.objects
for select
using (bucket_id = 'food-images');

drop policy if exists "food images insert" on storage.objects;
create policy "food images insert"
on storage.objects
for insert
with check (bucket_id = 'food-images');

drop policy if exists "food images update" on storage.objects;
create policy "food images update"
on storage.objects
for update
using (bucket_id = 'food-images')
with check (bucket_id = 'food-images');

drop policy if exists "food images delete" on storage.objects;
create policy "food images delete"
on storage.objects
for delete
using (bucket_id = 'food-images');
