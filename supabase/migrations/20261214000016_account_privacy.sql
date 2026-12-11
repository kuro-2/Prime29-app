-- P10 · Account deletion (Apple 5.1.1(v)) and data export (CCPA).
--
-- * export_my_data(): everything we hold about the signed-in user, as JSON.
-- * account_deletion_blockers(): reasons the account can't be deleted yet
--   (an order still in progress, or being a restaurant's only owner).
-- * anonymize_user_orders(uid): service role only. Orders stay for the
--   restaurant's tax/accounting records, with personal details removed; the
--   `delete_account` Edge Function then deletes the auth user, which cascades
--   to profile, addresses, devices, carts, loyalty, ratings and tickets.

create or replace function public.export_my_data()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'exported_at', now(),
    'account', (select jsonb_build_object('id', u.id, 'email', u.email, 'phone', u.phone,
                       'created_at', u.created_at, 'last_sign_in_at', u.last_sign_in_at)
                  from auth.users u where u.id = v_uid),
    'profile', (select to_jsonb(p) from public.profiles p where p.id = v_uid),
    'addresses', coalesce((select jsonb_agg(to_jsonb(a) - 'user_id' order by a.created_at)
                             from public.addresses a where a.user_id = v_uid), '[]'),
    'devices', coalesce((select jsonb_agg(jsonb_build_object('platform', d.platform,
                                  'created_at', d.created_at))
                           from public.devices d where d.user_id = v_uid), '[]'),
    'orders', coalesce((
      select jsonb_agg(jsonb_build_object(
               'code', o.short_code,
               'restaurant', r.name,
               'mode', o.mode,
               'status', o.status,
               'placed_at', o.created_at,
               'scheduled_for', o.scheduled_for,
               'address', o.address_snapshot,
               'instructions', o.instructions,
               'subtotal_cents', o.subtotal_cents,
               'discount_cents', o.discount_cents,
               'delivery_fee_cents', o.delivery_fee_cents,
               'service_fee_cents', o.service_fee_cents,
               'tax_cents', o.tax_cents,
               'tip_cents', o.tip_cents,
               'total_cents', o.total_cents,
               'refunded_cents', o.refunded_cents,
               'points_earned', o.points_earned,
               'items', coalesce((select jsonb_agg(to_jsonb(oi) - 'order_id' - 'id')
                                    from public.order_items oi where oi.order_id = o.id), '[]'))
             order by o.created_at desc)
        from public.orders o
        join public.restaurants r on r.id = o.restaurant_id
       where o.user_id = v_uid), '[]'),
    'loyalty', coalesce((
      select jsonb_agg(jsonb_build_object(
               'restaurant', r.name,
               'balance', (select coalesce(sum(l.points), 0) from public.loyalty_ledger l
                            where l.account_id = la.id),
               'referral_code', la.referral_code,
               'ledger', coalesce((select jsonb_agg(jsonb_build_object(
                                     'points', l.points, 'reason', l.reason,
                                     'at', l.created_at) order by l.created_at)
                                     from public.loyalty_ledger l where l.account_id = la.id), '[]')))
        from public.loyalty_accounts la
        join public.loyalty_programs lp on lp.id = la.program_id
        join public.restaurants r on r.id = lp.restaurant_id
       where la.user_id = v_uid), '[]'),
    'ratings', coalesce((select jsonb_agg(jsonb_build_object('stars', ra.food_stars,
                                  'delivery_thumb', ra.delivery_thumb, 'comment', ra.comment,
                                  'at', ra.created_at))
                           from public.ratings ra where ra.user_id = v_uid), '[]'),
    'support_requests', coalesce((select jsonb_agg(jsonb_build_object('type', t.type,
                                  'message', t.message, 'status', t.status, 'reply', t.reply,
                                  'at', t.created_at))
                           from public.support_tickets t where t.user_id = v_uid), '[]'),
    'restaurant_roles', coalesce((select jsonb_agg(jsonb_build_object('restaurant', r.name,
                                  'role', m.role))
                           from public.restaurant_members m
                           join public.restaurants r on r.id = m.restaurant_id
                          where m.user_id = v_uid), '[]')
  );
end;
$$;

-- Signed-in users check themselves; the service role passes p_user.
create or replace function public.account_deletion_blockers(p_user uuid default null)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid uuid := coalesce(auth.uid(), case when auth.role() = 'service_role' then p_user end);
  v_out text[] := '{}';
begin
  if v_uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if exists (select 1 from public.orders o
              where o.user_id = v_uid
                and o.status in ('placed', 'accepted', 'preparing', 'ready', 'out_for_delivery')) then
    v_out := array_append(v_out, 'active_order');
  end if;
  if exists (select 1 from public.restaurant_members m
              where m.user_id = v_uid and m.role = 'owner'
                and not exists (select 1 from public.restaurant_members m2
                                 where m2.restaurant_id = m.restaurant_id
                                   and m2.role = 'owner' and m2.user_id <> v_uid)) then
    v_out := array_append(v_out, 'sole_owner');
  end if;
  return v_out;
end;
$$;

create or replace function public.anonymize_user_orders(p_user uuid)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  update public.orders
     set customer_snapshot = jsonb_build_object('name', 'Deleted guest'),
         address_snapshot = case when address_snapshot is null then null
                                 else jsonb_build_object(
                                        'city', address_snapshot ->> 'city',
                                        'state', address_snapshot ->> 'state',
                                        'zip', address_snapshot ->> 'zip') end,
         curbside_details = null,
         instructions = null,
         updated_at = now()
   where user_id = p_user;
  get diagnostics v_count = row_count;
  delete from public.notifications_outbox where user_id = p_user and status = 'queued';
  insert into public.audit_log (action, entity, entity_id, after)
  values ('account.delete', 'user', p_user, jsonb_build_object('orders_anonymized', v_count));
  return v_count;
end;
$$;

revoke all on function public.export_my_data() from public, anon;
revoke all on function public.account_deletion_blockers(uuid) from public, anon;
revoke all on function public.anonymize_user_orders(uuid) from public, anon, authenticated;
grant execute on function public.export_my_data() to authenticated;
grant execute on function public.account_deletion_blockers(uuid) to authenticated, service_role;
grant execute on function public.anonymize_user_orders(uuid) to service_role;
