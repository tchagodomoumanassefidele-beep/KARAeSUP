-- KARASUP : RPC admin commandes (DRAFT / NON EXECUTE)
-- Etape preparatoire : liste admin et changement de statut synchronise au suivi public.
-- Requiert migration-orders-draft.sql. Ne pas executer avant revue et tests.

begin;

create or replace function public.karasup_admin_list_orders()
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if auth.uid() is distinct from 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid then
    raise exception 'Acces refuse';
  end if;

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id',o.id,
      'tracking_code',o.tracking_code,
      'payload',o.payload,
      'status',o.status,
      'created_at',o.created_at,
      'updated_at',o.updated_at
    ) order by o.created_at desc)
    from public.karasup_orders_private o
  ), '[]'::jsonb);
end;
$$;

create or replace function public.karasup_admin_set_order_status(
  p_order_id uuid,
  p_status text,
  p_driver_label text default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_code text;
  v_mode text;
begin
  if auth.uid() is distinct from 'd1854de0-f71b-4d32-ba8b-6f490ed19dab'::uuid then
    raise exception 'Acces refuse';
  end if;

  if p_status not in ('nouvelle','confirmee','preparation','livraison','livree','annulee') then
    raise exception 'Statut invalide';
  end if;

  update public.karasup_orders_private
    set status=p_status, updated_at=now()
    where id=p_order_id
    returning tracking_code, payload->>'mode' into v_code,v_mode;

  if v_code is null then
    raise exception 'Commande introuvable';
  end if;

  update public.karasup_tracking_public
    set status=p_status,
        driver_label=case when p_driver_label is null then driver_label else left(trim(p_driver_label),100) end,
        updated_at=now()
    where tracking_code=v_code;

  return jsonb_build_object('ok',true,'tracking_code',v_code,'status',p_status);
end;
$$;

revoke all on function public.karasup_admin_list_orders() from public, anon, authenticated;
revoke all on function public.karasup_admin_set_order_status(uuid,text,text) from public, anon, authenticated;
grant execute on function public.karasup_admin_list_orders() to authenticated;
grant execute on function public.karasup_admin_set_order_status(uuid,text,text) to authenticated;

commit;

-- Avant execution : tester avec un compte admin/non-admin; verifier les tables et policies.
-- Ce draft ne connecte pas encore les RPC au code app.js et ne gere pas les livreurs.
