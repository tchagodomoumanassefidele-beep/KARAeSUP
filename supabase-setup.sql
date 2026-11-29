-- KARASUP - configuration Supabase (phase 1)
-- Run this in Supabase SQL Editor. Replace the admin UUID below with your Auth user UUID if needed.
create table if not exists public.karasup_data (
  collection text not null,
  item_id text not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (collection, item_id)
);
alter table public.karasup_data enable row level security;

create table if not exists public.karasup_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.karasup_admins enable row level security;

-- Add the initial administrator (UUID provided by the project owner)
insert into public.karasup_admins(user_id)
values ('d1854de0-f71b-4d32-ba8b-6f490ed19dab')
on conflict do nothing;

create or replace function public.karasup_is_admin()
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.karasup_admins where user_id = auth.uid());
$$;

revoke all on function public.karasup_is_admin() from public;
grant execute on function public.karasup_is_admin() to authenticated;

drop policy if exists "KARASUP data public product read" on public.karasup_data;
create policy "KARASUP data public product read" on public.karasup_data
for select to anon, authenticated
using (collection = 'catalog');

drop policy if exists "KARASUP admin data read" on public.karasup_data;
create policy "KARASUP admin data read" on public.karasup_data
for select to authenticated using (public.karasup_is_admin());

drop policy if exists "KARASUP admin data insert" on public.karasup_data;
create policy "KARASUP admin data insert" on public.karasup_data
for insert to authenticated with check (public.karasup_is_admin());

drop policy if exists "KARASUP admin data update" on public.karasup_data;
create policy "KARASUP admin data update" on public.karasup_data
for update to authenticated using (public.karasup_is_admin()) with check (public.karasup_is_admin());

drop policy if exists "KARASUP admin data delete" on public.karasup_data;
create policy "KARASUP admin data delete" on public.karasup_data
for delete to authenticated using (public.karasup_is_admin());

-- Storage: public image reading, administrator-only upload/update/delete.
drop policy if exists "KARASUP image public read" on storage.objects;
create policy "KARASUP image public read" on storage.objects
for select to anon, authenticated using (bucket_id = 'karasup-images');

drop policy if exists "KARASUP admin image upload" on storage.objects;
create policy "KARASUP admin image upload" on storage.objects
for insert to authenticated with check (bucket_id = 'karasup-images' and public.karasup_is_admin());

drop policy if exists "KARASUP admin image update" on storage.objects;
create policy "KARASUP admin image update" on storage.objects
for update to authenticated using (bucket_id = 'karasup-images' and public.karasup_is_admin())
with check (bucket_id = 'karasup-images' and public.karasup_is_admin());

drop policy if exists "KARASUP admin image delete" on storage.objects;
create policy "KARASUP admin image delete" on storage.objects
for delete to authenticated using (bucket_id = 'karasup-images' and public.karasup_is_admin());

-- Required SQL privileges (RLS still restricts actual rows)
GRANT SELECT ON public.karasup_data TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.karasup_data TO authenticated;
GRANT SELECT ON public.karasup_admins TO authenticated;
