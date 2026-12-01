-- KARASUP : migration preparatoire commandes (DRAFT - revue avant execution)
-- Ce script cree des tables vides et n'active PAS encore les RPC de commande/suivi.
-- Ne pas le lancer avant revue dans Supabase. Il ne migre aucune donnee existante.
-- Admin Auth UID:
-- d1854de0-f71b-4d32-ba8b-6f490ed19dab

begin;

create table if not exists public.karasup_orders_private (
  id uuid primary key default gen_random_uuid(),
  tracking_code text unique,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'nouvelle',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.karasup_tracking_public (
  tracking_code text primary key,
  status text not null,
  mode text,
  driver_label text,
  updated_at timestamptz not null default now()
);

create table if not exists public.karasup_driver_jobs (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.karasup_orders_private(id) on delete cascade,
  driver_user_id uuid not null references auth.users(id),
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'attribuee',
  assigned_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(order_id)
);

alter table public.karasup_orders_private enable row level security;
alter table public.karasup_tracking_public enable row level security;
alter table public.karasup_driver_jobs enable row level security;

-- Aucun acces public direct, y compris SELECT, aux tables de commandes/suivi.
revoke all on public.karasup_orders_private from anon, authenticated;
revoke all on public.karasup_tracking_public from anon, authenticated;
revoke all on public.karasup_driver_jobs from anon, authenticated;

-- Acces SQL de l'administrateur authentifie uniquement (UID controle par RLS).
grant select, insert, update, delete on public.karasup_orders_private to authenticated;
grant select, insert, update, delete on public.karasup_tracking_public to authenticated;
grant select, insert, update, delete on public.karasup_driver_jobs to authenticated;

drop policy if exists "KARASUP admin orders" on public.karasup_orders_private;
create policy "KARASUP admin orders" on public.karasup_orders_private
  for all to authenticated
  using (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

drop policy if exists "KARASUP admin tracking" on public.karasup_tracking_public;
create policy "KARASUP admin tracking" on public.karasup_tracking_public
  for all to authenticated
  using (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

drop policy if exists "KARASUP admin driver jobs" on public.karasup_driver_jobs;
create policy "KARASUP admin driver jobs" on public.karasup_driver_jobs
  for all to authenticated
  using (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid)
  with check (auth.uid() = 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid);

commit;

-- Etat apres ce brouillon:
-- * Tables vides et verrouillees par RLS.
-- * Pas de fonction publique pour deposer/consulter une commande.
-- * Pas de droits livreur actifs.
-- * Pas de migration de donnees existantes.
-- La phase suivante doit ajouter des RPC soigneusement validees, anti-abus,
-- calcul des prix serveur et projection de suivi minimaliste.
