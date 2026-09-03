-- Lets a note/report row carry up to a few attachment URLs (photos or PDFs)
-- uploaded to the shared food-images storage bucket.
alter table public.health_records
  add column if not exists attachment_urls text[] not null default '{}';
