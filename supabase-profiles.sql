-- KARASUP : profils des comptes clients
-- À exécuter dans Supabase SQL Editor. Ce script ne donne aucun rôle admin aux clients.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  first_name text not null default '',
  last_name text not null default '',
  email text not null default '',
  phone text not null default '',
  residence text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to authenticated;

drop policy if exists "Users read own profile or admin reads profiles" on public.profiles;
create policy "Users read own profile or admin reads profiles"
  on public.profiles for select to authenticated
  using (auth.uid() = id or auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile"
  on public.profiles for insert to authenticated
  with check (auth.uid() = id);

drop policy if exists "Users update own profile or admin" on public.profiles;
create policy "Users update own profile or admin"
  on public.profiles for update to authenticated
  using (auth.uid() = id or auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (auth.uid() = id or auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

create or replace function public.karasup_create_profile_for_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles(id, first_name, last_name, email, phone, residence)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'first_name',''),
    coalesce(new.raw_user_meta_data->>'last_name',''),
    coalesce(new.email,''),
    coalesce(new.raw_user_meta_data->>'phone',''),
    coalesce(new.raw_user_meta_data->>'residence','')
  )
  on conflict (id) do update set
    first_name = excluded.first_name,
    last_name = excluded.last_name,
    email = excluded.email,
    phone = excluded.phone,
    residence = excluded.residence,
    updated_at = now();
  return new;
end;
$$;

drop trigger if exists karasup_auth_user_profile_created on auth.users;
create trigger karasup_auth_user_profile_created
  after insert on auth.users
  for each row execute function public.karasup_create_profile_for_auth_user();

-- Realtime peut être activé dans Supabase pour recevoir les nouveaux profils en direct.
-- L'administrateur peut également actualiser la liste depuis Gestion.

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'profiles'
     ) then
    execute 'alter publication supabase_realtime add table public.profiles';
  end if;
end;
$$;
