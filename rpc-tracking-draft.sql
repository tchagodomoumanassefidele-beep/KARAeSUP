-- KARASUP: RPC de suivi minimal (DRAFT / NON EXECUTE)
-- A utiliser uniquement apres migration-orders-draft.sql et review du RPC commandes.
-- Le code de suivi genere par karasup_submit_order est aleatoire et opaque.

begin;

create or replace function public.karasup_track_order(p_tracking_code text)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_row public.karasup_tracking_public%rowtype;
begin
  if p_tracking_code is null or length(p_tracking_code) < 20 or length(p_tracking_code) > 40 then
    return jsonb_build_object('found',false);
  end if;

  select * into v_row
  from public.karasup_tracking_public
  where tracking_code = upper(trim(p_tracking_code));

  if not found then
    -- Réponse uniforme afin de ne pas distinguer les codes invalides.
    return jsonb_build_object('found',false);
  end if;

  return jsonb_build_object(
    'found',true,
    'status',v_row.status,
    'mode',v_row.mode,
    'driver_label',v_row.driver_label,
    'updated_at',v_row.updated_at
  );
end;
$$;

revoke all on function public.karasup_track_order(text) from public, authenticated;
grant execute on function public.karasup_track_order(text) to anon;

-- Rappels de sécurité:
-- 1. Ne pas retourner nom, téléphone, adresse, coordonnées GPS, note, paiement ou articles.
-- 2. Code de suivi très aléatoire (minimum 128 bits), pas un numéro séquentiel.
-- 3. Ajouter un rate limit côté edge/API ou WAF pour réduire les abus.
-- 4. Surveiller les appels et permettre une désactivation rapide du RPC.
-- 5. Ne pas exposer la table de suivi par SELECT ou Realtime.
-- 6. RPC en brouillon; aucune exécution Supabase effectuée.

commit;
