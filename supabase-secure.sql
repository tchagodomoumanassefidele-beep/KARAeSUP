-- KARASUP Supabase: sécurité catalogue et photos
-- Admin autorisé: remplacer/valider l'UUID avant exécution si ce n'est pas l'UID Auth de l'administrateur.
-- UID communiqué: d1854de0-f71b-4d32-ba8b-6f490ed19dab

create table if not exists public.karasup_data (
  collection text not null,
  item_id text not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (collection, item_id)
);

alter table public.karasup_data enable row level security;
grant select on public.karasup_data to anon, authenticated;
grant insert, update, delete on public.karasup_data to authenticated;

drop policy if exists "Public read catalog" on public.karasup_data;
create policy "Public read catalog" on public.karasup_data
  for select to anon, authenticated using (collection = 'catalog');

drop policy if exists "Admin write catalog" on public.karasup_data;
create policy "Admin write catalog" on public.karasup_data
  for all to authenticated
  using (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

insert into storage.buckets (id, name, public)
values ('karasup-images', 'karasup-images', true)
on conflict (id) do update set public = true;

drop policy if exists "Public read KARASUP images" on storage.objects;
create policy "Public read KARASUP images" on storage.objects
  for select to anon, authenticated using (bucket_id = 'karasup-images');

drop policy if exists "Admin upload KARASUP images" on storage.objects;
create policy "Admin upload KARASUP images" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'karasup-images' and auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

drop policy if exists "Admin update KARASUP images" on storage.objects;
create policy "Admin update KARASUP images" on storage.objects
  for update to authenticated
  using (bucket_id = 'karasup-images' and auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (bucket_id = 'karasup-images' and auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

drop policy if exists "Admin delete KARASUP images" on storage.objects;
create policy "Admin delete KARASUP images" on storage.objects
  for delete to authenticated
  using (bucket_id = 'karasup-images' and auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);
