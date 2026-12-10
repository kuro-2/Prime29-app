-- P7.5 · Toast POS integration (docs/TOAST_INTEGRATION.md).
-- Everything here is inert until a location is linked and live, and the
-- Edge Functions only talk to Toast when TOAST_ENABLED=true.

alter type public.actor_role add value if not exists 'pos';

-- ------------------------------------------------------------ locations
alter table public.locations
  add column if not exists pos_provider text not null default 'none'
    check (pos_provider in ('none', 'toast')),
  -- Who drives order status: our board, or Toast POS/KDS (§6).
  add column if not exists kitchen_source text not null default 'prime29'
    check (kitchen_source in ('prime29', 'toast'));

create table public.toast_location_links (
  location_id uuid primary key references public.locations (id) on delete cascade,
  restaurant_guid uuid not null unique,
  management_group_guid uuid,
  status text not null default 'draft'
    check (status in ('draft', 'mapping', 'testing', 'live', 'paused', 'error')),
  dining_option_delivery uuid,
  dining_option_takeout uuid,
  dining_option_curbside uuid,
  revenue_center_guid uuid,
  alt_payment_type_guid uuid,
  discount_promo_guid uuid,
  discount_reward_guid uuid,
  service_charge_delivery_guid uuid,
  service_charge_service_guid uuid,
  service_charge_other_guid uuid,
  menu_last_synced_at timestamptz,
  menu_last_modified text,
  stock_last_synced_at timestamptz,
  last_order_synced_at timestamptz,
  last_webhook_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Toast GUIDs for our menu entities, per linked location. A franchise
-- restaurant's locations are separate Toast restaurants with their own
-- GUIDs; items are shared across them via Toast's multiLocationId.
create table public.toast_entity_map (
  location_id uuid not null references public.locations (id) on delete cascade,
  entity text not null check (entity in ('menu', 'category', 'item', 'modifier_group', 'modifier')),
  toast_guid uuid not null,
  prime29_id uuid not null,
  toast_group_guid uuid, -- items: the Toast menu group (itemGroup)
  multi_location_id text,
  primary key (location_id, entity, toast_guid),
  unique (location_id, entity, prime29_id)
);
create index toast_entity_map_prime29_idx on public.toast_entity_map (prime29_id);
create index toast_entity_map_multi_idx on public.toast_entity_map (entity, multi_location_id);

-- Outbound queue (outbox pattern). One create and one void per order.
create table public.pos_sync_jobs (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  order_id uuid references public.orders (id) on delete cascade,
  kind text not null check (kind in ('create_order', 'void_order', 'sync_menu', 'sync_stock')),
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'pending'
    check (status in ('pending', 'running', 'succeeded', 'failed', 'dead', 'cancelled')),
  attempts int not null default 0,
  next_attempt_at timestamptz not null default now(),
  last_error text,
  external_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index pos_sync_jobs_order_kind on public.pos_sync_jobs (order_id, kind)
  where order_id is not null;
create index pos_sync_jobs_due on public.pos_sync_jobs (next_attempt_at)
  where status in ('pending', 'failed');

alter table public.orders
  add column if not exists toast_order_guid uuid,
  add column if not exists toast_check_guid uuid,
  add column if not exists pos_sync_status text not null default 'not_applicable'
    check (pos_sync_status in ('not_applicable', 'pending', 'synced', 'failed', 'voided', 'manual')),
  add column if not exists pricing_source text not null default 'internal'
    check (pricing_source in ('internal', 'toast'));

-- Toast-priced quotes take Toast's tax.
alter table public.orders drop constraint if exists orders_tax_source_check;
alter table public.orders add constraint orders_tax_source_check
  check (tax_source in ('stripe', 'estimate', 'toast'));

create table public.toast_webhook_events (
  event_guid uuid primary key,
  category text,
  type text,
  restaurant_guid uuid,
  payload jsonb,
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  error text
);

-- Access-token cache shared by function instances (service role only).
create table public.toast_tokens (
  client_id text primary key,
  access_token text not null,
  expires_at timestamptz not null
);

create table public.toast_reconcile_reports (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  business_date date not null,
  checked int not null default 0,
  mismatches jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  unique (location_id, business_date)
);

-- RLS: Edge Functions (service role) write; owners/managers read their own.
alter table public.toast_location_links enable row level security;
alter table public.toast_entity_map enable row level security;
alter table public.pos_sync_jobs enable row level security;
alter table public.toast_webhook_events enable row level security;
alter table public.toast_tokens enable row level security;
alter table public.toast_reconcile_reports enable row level security;

create policy toast_links_read on public.toast_location_links for select to authenticated
  using (public.can_access_location(location_id, 'manager'));
create policy toast_map_read on public.toast_entity_map for select to authenticated
  using (public.can_access_location(location_id, 'manager'));
create policy pos_jobs_read on public.pos_sync_jobs for select to authenticated
  using (public.can_access_location(location_id, 'manager'));
create policy toast_reconcile_read on public.toast_reconcile_reports for select to authenticated
  using (public.can_access_location(location_id, 'manager'));
-- toast_webhook_events / toast_tokens: no policies → service role only.

-- ------------------------------------------------------------ helpers
create or replace function public.toast_live(p_location uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.toast_location_links t
      join public.locations l on l.id = t.location_id
     where t.location_id = p_location and t.status = 'live' and l.pos_provider = 'toast');
$$;

create or replace function public.is_toast_mapped(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.toast_entity_map m where m.prime29_id = p_id);
$$;

-- Toast-managed menu fields are read-only for app users (§7). Invoker
-- rights: direct edits run as 'authenticated'; sync functions (security
-- definer) and Edge Functions run as owner/service role and pass.
create or replace function public.guard_toast_menu()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if current_user <> 'authenticated' or not public.is_toast_mapped(old.id) then
    return new;
  end if;
  -- One branch per table: PL/pgSQL doesn't short-circuit, and each table
  -- has different columns.
  if tg_table_name = 'items' then
    if new.name is distinct from old.name or
       new.base_price_cents is distinct from old.base_price_cents or
       new.active is distinct from old.active or
       new.category_id is distinct from old.category_id then
      raise exception 'Managed in Toast: change it on the POS, then sync.' using errcode = '22023';
    end if;
  elsif tg_table_name = 'modifiers' then
    if new.name is distinct from old.name or
       new.price_cents is distinct from old.price_cents or
       new.active is distinct from old.active or
       new.sold_out_until is distinct from old.sold_out_until then
      raise exception 'Managed in Toast: change it on the POS, then sync.' using errcode = '22023';
    end if;
  elsif tg_table_name = 'modifier_groups' then
    if new.min_select is distinct from old.min_select or
       new.max_select is distinct from old.max_select or
       new.name is distinct from old.name then
      raise exception 'Managed in Toast: change it on the POS, then sync.' using errcode = '22023';
    end if;
  end if;
  return new;
end;
$$;
create trigger items_toast_guard before update on public.items
  for each row execute function public.guard_toast_menu();
create trigger modifiers_toast_guard before update on public.modifiers
  for each row execute function public.guard_toast_menu();
create trigger modifier_groups_toast_guard before update on public.modifier_groups
  for each row execute function public.guard_toast_menu();

-- ------------------------------------------------------- order → outbox
-- Paid → create in Toast. Cancelled in Prime29 → void (or drop the create
-- if it never left). Changes that came from Toast itself are not echoed.
create or replace function public.enqueue_pos_jobs()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  ended boolean := new.status in ('cancelled', 'cancelled_by_store', 'rejected');
begin
  if new.status = old.status then
    return null;
  end if;
  if old.status = 'pending_payment' and new.status = 'placed'
     and public.toast_live(new.location_id) then
    insert into public.pos_sync_jobs (location_id, order_id, kind)
    values (new.location_id, new.id, 'create_order')
    on conflict do nothing;
    update public.orders set pos_sync_status = 'pending' where id = new.id;
  elsif ended and new.pos_sync_status <> 'voided'
        and old.status not in ('cancelled', 'cancelled_by_store', 'rejected') then
    -- Never sent: just stop it.
    update public.pos_sync_jobs set status = 'cancelled', updated_at = now()
     where order_id = new.id and kind = 'create_order' and status in ('pending', 'failed', 'dead');
    if new.toast_order_guid is not null or exists (
         select 1 from public.pos_sync_jobs
          where order_id = new.id and kind = 'create_order' and status in ('running', 'succeeded')) then
      insert into public.pos_sync_jobs (location_id, order_id, kind)
      values (new.location_id, new.id, 'void_order')
      on conflict do nothing;
    end if;
  end if;
  return null;
end;
$$;
create trigger orders_pos_outbox after update of status on public.orders
  for each row execute function public.enqueue_pos_jobs();

-- Lease due jobs to one worker; stuck 'running' jobs (>5 min) come back.
create or replace function public.claim_pos_jobs(p_limit int default 20)
returns setof public.pos_sync_jobs
language sql
security definer
set search_path = ''
as $$
  update public.pos_sync_jobs j
     set status = 'running', attempts = j.attempts + 1, updated_at = now()
   where j.id in (
     select id from public.pos_sync_jobs
      where (status in ('pending', 'failed') and next_attempt_at <= now())
         or (status = 'running' and updated_at < now() - interval '5 minutes')
      order by created_at
      limit p_limit
      for update skip locked)
  returning j.*;
$$;

-- Backoff 30 s, 1 m, 2 m, 5 m, 10 m; the 6th failure is final and loud.
create or replace function public.finish_pos_job(
  p_job uuid,
  p_ok boolean,
  p_external_id text default null,
  p_check_guid text default null,
  p_error text default null
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  j public.pos_sync_jobs;
  delays interval[] := array['30 seconds', '1 minute', '2 minutes', '5 minutes', '10 minutes']::interval[];
  o public.orders;
begin
  select * into j from public.pos_sync_jobs where id = p_job for update;
  if not found then
    raise exception 'job not found' using errcode = 'P0002';
  end if;
  if p_ok then
    update public.pos_sync_jobs
       set status = 'succeeded', external_id = coalesce(p_external_id, external_id),
           last_error = null, updated_at = now()
     where id = p_job;
    if j.kind = 'create_order' then
      update public.orders
         set toast_order_guid = coalesce(p_external_id::uuid, toast_order_guid),
             toast_check_guid = coalesce(p_check_guid::uuid, toast_check_guid),
             pos_sync_status = 'synced'
       where id = j.order_id;
      update public.toast_location_links set last_order_synced_at = now(), last_error = null
       where location_id = j.location_id;
    elsif j.kind = 'void_order' then
      update public.orders set pos_sync_status = 'voided' where id = j.order_id;
    end if;
    return 'succeeded';
  end if;

  if j.attempts >= 6 then
    update public.pos_sync_jobs set status = 'dead', last_error = p_error, updated_at = now()
     where id = p_job;
    update public.toast_location_links set last_error = left(p_error, 500), updated_at = now()
     where location_id = j.location_id;
    if j.kind = 'create_order' then
      update public.orders set pos_sync_status = 'failed' where id = j.order_id
      returning * into o;
      -- Loud: push to managers and owners, email to owners (§5.5).
      insert into public.notifications_outbox (user_id, channel, template, payload)
      select m.user_id, ch.channel, 'merchant_pos_sync_failed',
             jsonb_build_object('order_id', j.order_id, 'error', left(p_error, 300))
        from public.restaurant_members m
        cross join lateral (
          select 'push'::public.notification_channel as channel
          union all
          select 'email'::public.notification_channel where m.role = 'owner'
        ) ch
       where m.restaurant_id = o.restaurant_id and m.role in ('owner', 'manager')
         and (m.location_ids is null or o.location_id = any (m.location_ids));
      insert into public.audit_log (restaurant_id, action, entity, entity_id, after)
      values (o.restaurant_id, 'pos.order_sync_failed', 'order', o.id,
              jsonb_build_object('error', left(p_error, 500), 'attempts', j.attempts));
    end if;
    return 'dead';
  end if;

  update public.pos_sync_jobs
     set status = 'failed', last_error = p_error, updated_at = now(),
         next_attempt_at = now() + delays[least(j.attempts, 5)]
   where id = p_job;
  return 'failed';
end;
$$;

-- Manager actions from the "didn't reach Toast" alert.
create or replace function public.retry_pos_sync(p_order uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order;
  if not found or not public.can_access_location(o.location_id, 'manager') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.pos_sync_jobs
     set status = 'pending', attempts = 0, next_attempt_at = now(), updated_at = now()
   where order_id = p_order and status in ('failed', 'dead');
  update public.orders set pos_sync_status = 'pending'
   where id = p_order and pos_sync_status = 'failed';
end;
$$;

create or replace function public.mark_pos_entered_manually(p_order uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order;
  if not found or not public.can_access_location(o.location_id, 'manager') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.pos_sync_jobs set status = 'cancelled', updated_at = now()
   where order_id = p_order and kind = 'create_order' and status in ('pending', 'failed', 'dead');
  update public.orders set pos_sync_status = 'manual' where id = p_order;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id)
  values (o.restaurant_id, auth.uid(), 'pos.entered_manually', 'order', o.id);
end;
$$;

-- ---------------------------------------------------- status from Toast
-- Walks the state machine to the Toast-reported status (actor 'pos').
-- p_to: preparing | ready | picked_up | delivered | voided.
create or replace function public.apply_pos_status(p_order uuid, p_to text)
returns public.order_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
  path text[];
  step text;
begin
  select * into o from public.orders where id = p_order for update;
  if not found then
    raise exception 'order not found' using errcode = 'P0002';
  end if;
  if p_to = 'voided' then
    if o.status in ('placed', 'accepted', 'preparing', 'ready') then
      update public.orders set pos_sync_status = 'voided' where id = p_order;
      perform public.transition_order(p_order, 'cancelled_by_store', null, 'pos', 'Voided in Toast', null);
    end if;
    return (select status from public.orders where id = p_order);
  end if;
  path := case o.mode
    when 'delivery' then array['accepted', 'preparing', 'ready', 'out_for_delivery', 'delivered']
    else array['accepted', 'preparing', 'ready', 'picked_up'] end;
  if p_to = 'picked_up' and o.mode = 'delivery' then
    p_to := 'out_for_delivery';
  end if;
  if not (p_to = any (path)) then
    return o.status;
  end if;
  foreach step in array path loop
    -- Skip steps already passed; stop after the target.
    if array_position(path, step) > coalesce(array_position(path, o.status::text), 0) then
      perform public.transition_order(p_order, step::public.order_status, null, 'pos', 'From Toast', null);
    end if;
    exit when step = p_to;
  end loop;
  return (select status from public.orders where id = p_order);
end;
$$;

-- ------------------------------------------------------------ menu sync
-- p_menu is normalised by the Edge Function (mapper.ts):
-- { menus: [{guid, name, groups: [{guid, name, items: [{guid, name,
--   description, price_cents, calories, multi_location_id,
--   modifier_groups: [guid]}]}]}],
--   modifier_groups: [{guid, name, min, max, options: [{guid, name,
--   price_cents, multi_location_id}]}] }
-- The restaurant's first linked location owns names and base prices;
-- other locations' price differences become location price overrides.
-- Removed entities are deactivated, never deleted (old orders keep them).
create or replace function public.toast_apply_menu(p_location uuid, p_menu jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  rid uuid;
  is_primary boolean;
  m jsonb; g jsonb; i jsonb; mg jsonb; opt jsonb;
  v_menu uuid; v_cat uuid; v_item uuid; v_group uuid; v_mod uuid;
  added int := 0; updated int := 0; removed int := 0;
  seen uuid[] := '{}';
  pos int;
begin
  select restaurant_id into rid from public.locations where id = p_location;
  select coalesce(min(t.created_at) = (select created_at from public.toast_location_links where location_id = p_location), true)
    into is_primary
    from public.toast_location_links t join public.locations l on l.id = t.location_id
   where l.restaurant_id = rid;

  -- Modifier groups and options first (items link to them).
  for mg in select * from jsonb_array_elements(coalesce(p_menu -> 'modifier_groups', '[]')) loop
    select prime29_id into v_group from public.toast_entity_map
     where location_id = p_location and entity = 'modifier_group' and toast_guid = (mg ->> 'guid')::uuid;
    if v_group is null then
      insert into public.modifier_groups (restaurant_id, name, selection, min_select, max_select, required)
      values (rid, mg ->> 'name',
              case when coalesce((mg ->> 'max')::int, 99) = 1 then 'single' else 'multiple' end::public.modifier_selection,
              coalesce((mg ->> 'min')::int, 0), nullif((mg ->> 'max')::int, 0),
              coalesce((mg ->> 'min')::int, 0) > 0)
      returning id into v_group;
      insert into public.toast_entity_map (location_id, entity, toast_guid, prime29_id)
      values (p_location, 'modifier_group', (mg ->> 'guid')::uuid, v_group);
      added := added + 1;
    elsif is_primary then
      update public.modifier_groups
         set name = mg ->> 'name', min_select = coalesce((mg ->> 'min')::int, 0),
             max_select = nullif((mg ->> 'max')::int, 0), required = coalesce((mg ->> 'min')::int, 0) > 0
       where id = v_group;
      updated := updated + 1;
    end if;
    seen := seen || v_group;
    pos := 0;
    for opt in select * from jsonb_array_elements(coalesce(mg -> 'options', '[]')) loop
      pos := pos + 1;
      select prime29_id into v_mod from public.toast_entity_map
       where location_id = p_location and entity = 'modifier' and toast_guid = (opt ->> 'guid')::uuid;
      if v_mod is null then
        insert into public.modifiers (group_id, name, price_cents, position)
        values (v_group, opt ->> 'name', coalesce((opt ->> 'price_cents')::int, 0), pos)
        returning id into v_mod;
        insert into public.toast_entity_map (location_id, entity, toast_guid, prime29_id, multi_location_id)
        values (p_location, 'modifier', (opt ->> 'guid')::uuid, v_mod, opt ->> 'multi_location_id');
        added := added + 1;
      elsif is_primary then
        update public.modifiers
           set name = opt ->> 'name', price_cents = coalesce((opt ->> 'price_cents')::int, 0),
               active = true, group_id = v_group
         where id = v_mod;
      end if;
      seen := seen || v_mod;
    end loop;
  end loop;

  for m in select * from jsonb_array_elements(coalesce(p_menu -> 'menus', '[]')) loop
    select prime29_id into v_menu from public.toast_entity_map
     where location_id = p_location and entity = 'menu' and toast_guid = (m ->> 'guid')::uuid;
    if v_menu is null then
      insert into public.menus (restaurant_id, name) values (rid, m ->> 'name') returning id into v_menu;
      insert into public.toast_entity_map (location_id, entity, toast_guid, prime29_id)
      values (p_location, 'menu', (m ->> 'guid')::uuid, v_menu);
      added := added + 1;
    elsif is_primary then
      update public.menus set name = m ->> 'name', active = true where id = v_menu;
    end if;
    seen := seen || v_menu;
    pos := 0;
    for g in select * from jsonb_array_elements(coalesce(m -> 'groups', '[]')) loop
      pos := pos + 1;
      select prime29_id into v_cat from public.toast_entity_map
       where location_id = p_location and entity = 'category' and toast_guid = (g ->> 'guid')::uuid;
      if v_cat is null then
        insert into public.categories (menu_id, name, position) values (v_menu, g ->> 'name', pos)
        returning id into v_cat;
        insert into public.toast_entity_map (location_id, entity, toast_guid, prime29_id)
        values (p_location, 'category', (g ->> 'guid')::uuid, v_cat);
        added := added + 1;
      elsif is_primary then
        update public.categories set name = g ->> 'name', menu_id = v_menu where id = v_cat;
      end if;
      seen := seen || v_cat;
      for i in select * from jsonb_array_elements(coalesce(g -> 'items', '[]')) loop
        select prime29_id into v_item from public.toast_entity_map
         where location_id = p_location and entity = 'item' and toast_guid = (i ->> 'guid')::uuid;
        -- Same dish at another franchise location (Toast multiLocationId).
        if v_item is null and i ->> 'multi_location_id' is not null then
          select e.prime29_id into v_item
            from public.toast_entity_map e join public.items it on it.id = e.prime29_id
           where e.entity = 'item' and e.multi_location_id = i ->> 'multi_location_id'
             and it.restaurant_id = rid
           limit 1;
          if v_item is not null then
            insert into public.toast_entity_map
              (location_id, entity, toast_guid, prime29_id, toast_group_guid, multi_location_id)
            values (p_location, 'item', (i ->> 'guid')::uuid, v_item, (g ->> 'guid')::uuid, i ->> 'multi_location_id');
          end if;
        end if;
        if v_item is null then
          insert into public.items (restaurant_id, category_id, name, description, base_price_cents, calories)
          values (rid, v_cat, i ->> 'name', nullif(i ->> 'description', ''),
                  coalesce((i ->> 'price_cents')::int, 0), (i ->> 'calories')::int)
          returning id into v_item;
          insert into public.toast_entity_map
            (location_id, entity, toast_guid, prime29_id, toast_group_guid, multi_location_id)
          values (p_location, 'item', (i ->> 'guid')::uuid, v_item, (g ->> 'guid')::uuid, i ->> 'multi_location_id');
          added := added + 1;
        else
          update public.toast_entity_map set toast_group_guid = (g ->> 'guid')::uuid
           where location_id = p_location and entity = 'item' and toast_guid = (i ->> 'guid')::uuid;
          if is_primary then
            -- Prime29-only enrichments (photo, badges, dietary, allergens,
            -- an edited description) are kept.
            update public.items
               set name = i ->> 'name', base_price_cents = coalesce((i ->> 'price_cents')::int, 0),
                   category_id = v_cat, active = true,
                   description = coalesce(description, nullif(i ->> 'description', '')),
                   calories = coalesce(calories, (i ->> 'calories')::int)
             where id = v_item;
          end if;
          updated := updated + 1;
        end if;
        -- This store's price and visibility.
        insert into public.item_location_overrides (item_id, location_id, price_cents, hidden)
        values (v_item, p_location,
                case when is_primary then null else (i ->> 'price_cents')::int end, false)
        on conflict (item_id, location_id) do update
          set price_cents = excluded.price_cents, hidden = false;
        if is_primary then
          delete from public.item_modifier_groups where item_id = v_item;
          insert into public.item_modifier_groups (item_id, group_id, position)
          select v_item, e.prime29_id, r.n
            from jsonb_array_elements_text(coalesce(i -> 'modifier_groups', '[]')) with ordinality r(guid, n)
            join public.toast_entity_map e
              on e.location_id = p_location and e.entity = 'modifier_group' and e.toast_guid = r.guid::uuid
          on conflict do nothing;
        end if;
        seen := seen || v_item;
      end loop;
    end loop;
  end loop;

  -- Gone from this store's Toast menu.
  for v_item in
    select prime29_id from public.toast_entity_map
     where location_id = p_location and entity = 'item' and not (prime29_id = any (seen))
  loop
    update public.item_location_overrides set hidden = true
     where item_id = v_item and location_id = p_location;
    if not found then
      insert into public.item_location_overrides (item_id, location_id, hidden) values (v_item, p_location, true);
    end if;
    if is_primary then
      update public.items set active = false where id = v_item;
    end if;
    removed := removed + 1;
  end loop;
  if is_primary then
    update public.modifiers set active = false
     where id in (select prime29_id from public.toast_entity_map
                   where location_id = p_location and entity = 'modifier' and not (prime29_id = any (seen)));
    update public.menus set active = false
     where id in (select prime29_id from public.toast_entity_map
                   where location_id = p_location and entity = 'menu' and not (prime29_id = any (seen)));
  end if;

  update public.toast_location_links set menu_last_synced_at = now(), updated_at = now()
   where location_id = p_location;
  return jsonb_build_object('added', added, 'updated', updated, 'removed', removed);
end;
$$;

-- Stock: [{guid, status: IN_STOCK|OUT_OF_STOCK|QUANTITY, quantity}].
-- p_full = the list is complete (Toast only returns non-IN_STOCK items),
-- so mapped items missing from it are back in stock.
create or replace function public.toast_apply_stock(p_location uuid, p_entries jsonb, p_full boolean default false)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  e jsonb;
  out_ids uuid[] := '{}';
  in_ids uuid[] := '{}';
  v_id uuid;
  n int := 0;
begin
  for e in select * from jsonb_array_elements(p_entries) loop
    select prime29_id into v_id from public.toast_entity_map
     where location_id = p_location and entity in ('item', 'modifier') and toast_guid = (e ->> 'guid')::uuid
     limit 1;
    continue when v_id is null;
    if e ->> 'status' = 'OUT_OF_STOCK' or (e ->> 'status' = 'QUANTITY' and coalesce((e ->> 'quantity')::numeric, 0) <= 0) then
      out_ids := out_ids || v_id;
    else
      in_ids := in_ids || v_id;
    end if;
  end loop;
  if p_full then
    in_ids := in_ids || array(
      select prime29_id from public.toast_entity_map
       where location_id = p_location and entity in ('item', 'modifier') and not (prime29_id = any (out_ids)));
  end if;

  insert into public.item_location_overrides (item_id, location_id, sold_out_until)
  select x, p_location, 'infinity'::timestamptz from unnest(out_ids) x
   where exists (select 1 from public.items where items.id = x)
  on conflict (item_id, location_id) do update set sold_out_until = 'infinity';
  get diagnostics n = row_count;
  update public.item_location_overrides set sold_out_until = null
   where location_id = p_location and item_id = any (in_ids) and sold_out_until is not null;
  update public.modifiers set sold_out_until = 'infinity' where id = any (out_ids);
  update public.modifiers set sold_out_until = null where id = any (in_ids) and sold_out_until is not null;

  update public.toast_location_links set stock_last_synced_at = now() where location_id = p_location;
  return n;
end;
$$;

-- ---------------------------------------------------------- health & admin
create or replace function public.toast_health(p_location uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case when not public.can_access_location(p_location, 'manager') then null else
    jsonb_build_object(
      'link', (select to_jsonb(t) from public.toast_location_links t where t.location_id = p_location),
      'pos_provider', (select pos_provider from public.locations where id = p_location),
      'kitchen_source', (select kitchen_source from public.locations where id = p_location),
      'failed_jobs', coalesce((
        select jsonb_agg(jsonb_build_object(
                 'job_id', j.id, 'order_id', j.order_id, 'short_code', o.short_code, 'kind', j.kind,
                 'status', j.status, 'attempts', j.attempts, 'error', j.last_error, 'at', j.updated_at)
               order by j.updated_at desc)
          from public.pos_sync_jobs j left join public.orders o on o.id = j.order_id
         where j.location_id = p_location and j.status in ('failed', 'dead')), '[]'::jsonb),
      'pending_jobs', (select count(*) from public.pos_sync_jobs
                        where location_id = p_location and status in ('pending', 'running')),
      'mapped_items', (select count(*) from public.toast_entity_map
                        where location_id = p_location and entity = 'item'),
      'last_reconcile', (select to_jsonb(r) from public.toast_reconcile_reports r
                          where r.location_id = p_location order by business_date desc limit 1)
    ) end;
$$;
revoke execute on function public.toast_health from public, anon;
grant execute on function public.toast_health to authenticated;

-- Franchise bulk view (platform admins).
create or replace function public.toast_admin_overview()
returns table (
  location_id uuid, restaurant_name text, location_name text, status text,
  menu_last_synced_at timestamptz, last_order_synced_at timestamptz,
  failures_24h int, dead_jobs int, last_error text
)
language sql
stable
security definer
set search_path = ''
as $$
  select l.id, r.name, l.name, t.status, t.menu_last_synced_at, t.last_order_synced_at,
         (select count(*)::int from public.pos_sync_jobs j
           where j.location_id = l.id and j.status in ('failed', 'dead') and j.updated_at > now() - interval '24 hours'),
         (select count(*)::int from public.pos_sync_jobs j where j.location_id = l.id and j.status = 'dead'),
         t.last_error
    from public.toast_location_links t
    join public.locations l on l.id = t.location_id
    join public.restaurants r on r.id = l.restaurant_id
   where public.is_platform_admin()
   order by r.name, l.name;
$$;
revoke execute on function public.toast_admin_overview from public, anon;
grant execute on function public.toast_admin_overview to authenticated;

revoke execute on function public.claim_pos_jobs, public.finish_pos_job, public.apply_pos_status,
  public.toast_apply_menu, public.toast_apply_stock, public.toast_live
  from public, anon, authenticated;
grant execute on function public.claim_pos_jobs, public.finish_pos_job, public.apply_pos_status,
  public.toast_apply_menu, public.toast_apply_stock, public.toast_live
  to service_role;
revoke execute on function public.retry_pos_sync, public.mark_pos_entered_manually, public.is_toast_mapped
  from public, anon;
grant execute on function public.retry_pos_sync, public.mark_pos_entered_manually, public.is_toast_mapped
  to authenticated;

-- Live POS badge on the board.
alter publication supabase_realtime add table public.pos_sync_jobs;

-- ------------------------------------------------------------- schedules
-- Same pattern as order-jobs: needs Vault secrets project_url + cron_secret;
-- the functions do nothing while TOAST_ENABLED is false.
select cron.schedule('toast-order-push', '30 seconds', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/toast_order_push',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb)
  where exists (select 1 from public.toast_location_links where status in ('live', 'testing'))
    and exists (select 1 from vault.decrypted_secrets where name = 'cron_secret');
$job$);
select cron.schedule('toast-stock-sync', '*/5 * * * *', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/toast_stock_sync',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb)
  where exists (select 1 from public.toast_location_links where status = 'live')
    and exists (select 1 from vault.decrypted_secrets where name = 'cron_secret');
$job$);
select cron.schedule('toast-menu-sync', '*/30 * * * *', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/toast_menu_sync',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{"if_changed": true}'::jsonb)
  where exists (select 1 from public.toast_location_links where status = 'live')
    and exists (select 1 from vault.decrypted_secrets where name = 'cron_secret');
$job$);
select cron.schedule('toast-reconcile', '30 9 * * *', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url') || '/functions/v1/toast_reconcile',
    headers := jsonb_build_object('Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')),
    body := '{}'::jsonb)
  where exists (select 1 from public.toast_location_links where status = 'live')
    and exists (select 1 from vault.decrypted_secrets where name = 'cron_secret');
$job$);
