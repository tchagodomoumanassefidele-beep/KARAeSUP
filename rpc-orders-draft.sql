-- KARASUP RPC commandes (DRAFT / NON EXECUTE)
-- A relire et tester dans un environnement de test avant utilisation.
-- Requiert la migration migration-orders-draft.sql et un catalogue cloud seedé.
-- Cette version n'accepte que les produits standards (IDs p01...p30), pas les vendeurs tiers.

begin;

create or replace function public.karasup_submit_order(payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_code text;
  v_id uuid;
  v_items jsonb;
  v_item jsonb;
  v_catalog jsonb;
  v_q integer;
  v_price numeric;
  v_subtotal numeric := 0;
  v_total_count integer := 0;
  v_clean_items jsonb := '[]'::jsonb;
  v_mode text;
  v_name text;
  v_phone text;
  v_addr text;
  v_pay text;
  v_note text;
begin
  if payload is null or jsonb_typeof(payload) <> 'object' then
    raise exception 'Payload invalide';
  end if;

  v_name := left(trim(coalesce(payload->>'name','')), 120);
  v_phone := left(trim(coalesce(payload->>'phone','')), 40);
  v_mode := coalesce(payload->>'mode','');
  v_addr := left(trim(coalesce(payload->>'addr','')), 500);
  v_pay := left(trim(coalesce(payload->>'pay','')), 60);
  v_note := left(trim(coalesce(payload->>'note','')), 500);

  if v_name = '' or length(regexp_replace(v_phone,'[^0-9]','','g')) < 8 then
    raise exception 'Nom ou téléphone invalide';
  end if;
  if v_mode not in ('Livraison à domicile','Retrait en magasin') then
    raise exception 'Mode de réception invalide';
  end if;
  if v_mode = 'Livraison à domicile' and v_addr = '' and payload->'geo' is null then
    raise exception 'Adresse ou coordonnées requises';
  end if;

  v_items := payload->'items';
  if jsonb_typeof(v_items) <> 'array' or jsonb_array_length(v_items) < 1 or jsonb_array_length(v_items) > 40 then
    raise exception 'Liste d articles invalide';
  end if;

  for v_item in select value from jsonb_array_elements(v_items)
  loop
    if (v_item->>'id') !~ '^p[0-9]{2}$' then
      raise exception 'Produit non pris en charge';
    end if;
    v_q := (v_item->>'q')::integer;
    if v_q < 1 or v_q > 50 then raise exception 'Quantité invalide'; end if;

    select payload into v_catalog from public.karasup_data
      where collection='catalog' and item_id=(v_item->>'id');
    if v_catalog is null or coalesce((v_catalog->>'soldOut')::boolean,false) then
      raise exception 'Produit indisponible';
    end if;
    v_price := (v_catalog->>'price')::numeric;
    if v_price is null or v_price <= 0 then raise exception 'Prix indisponible'; end if;

    v_subtotal := v_subtotal + v_price * v_q;
    v_total_count := v_total_count + v_q;
    v_clean_items := v_clean_items || jsonb_build_array(jsonb_build_object(
      'id',v_item->>'id','name',coalesce(v_catalog->>'name','Produit'),
      'unit',coalesce(v_catalog->>'unit',''),'q',v_q,'price',v_price
    ));
  end loop;

  if v_total_count > 200 then raise exception 'Commande trop volumineuse'; end if;

  -- Code opaque de 128 bits; unicité contrôlée par la table.
  v_code := 'KS-' || upper(encode(gen_random_bytes(16),'hex'));
  v_id := gen_random_uuid();

  insert into public.karasup_orders_private(id,tracking_code,payload,status)
  values(v_id,v_code,jsonb_build_object(
    'name',v_name,'phone',v_phone,'mode',v_mode,'addr',v_addr,
    'pay',v_pay,'note',v_note,'items',v_clean_items,
    'subtotal',v_subtotal,'total',v_subtotal,'geo',payload->'geo'
  ),'nouvelle');

  insert into public.karasup_tracking_public(tracking_code,status,mode,updated_at)
  values(v_code,'nouvelle',v_mode,now());

  return jsonb_build_object('tracking_code',v_code,'subtotal',v_subtotal,'total',v_subtotal,'status','nouvelle');
end;
$$;

revoke all on function public.karasup_submit_order(jsonb) from public, authenticated;
grant execute on function public.karasup_submit_order(jsonb) to anon;

-- NOTE: ce brouillon n'ajoute PAS encore de RPC de suivi public.
-- La gestion des frais, coordonnées GPS, anti-abus, rate limiting et validations
-- complémentaires doivent être revue avant déploiement.
-- Les prix doivent être seedés dans karasup_data (collection='catalog').

commit;
