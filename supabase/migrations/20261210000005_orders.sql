-- P2 · Orders. Clients never insert or update orders directly: quote_order,
-- place_order and the *_order_action Edge Functions (service role) do.

create table public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  location_id uuid not null references public.locations (id) on delete cascade,
  mode public.fulfillment_mode not null default 'delivery',
  scheduled_for timestamptz,
  address_id uuid references public.addresses (id) on delete set null,
  payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, location_id)
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  short_code text not null unique default public.generate_short_code(4),
  user_id uuid references auth.users (id) on delete set null,
  restaurant_id uuid not null references public.restaurants (id),
  location_id uuid not null references public.locations (id),
  mode public.fulfillment_mode not null,
  status public.order_status not null default 'pending_payment',
  scheduled_for timestamptz,
  promised_at timestamptz,
  accepted_at timestamptz,
  ready_at timestamptz,
  completed_at timestamptz,
  address_snapshot jsonb,
  customer_snapshot jsonb not null default '{}'::jsonb,
  curbside_details jsonb,
  instructions text,
  subtotal_cents int not null default 0 check (subtotal_cents >= 0),
  discount_cents int not null default 0 check (discount_cents >= 0),
  delivery_fee_cents int not null default 0 check (delivery_fee_cents >= 0),
  service_fee_cents int not null default 0 check (service_fee_cents >= 0),
  other_fees_cents int not null default 0 check (other_fees_cents >= 0),
  tax_cents int not null default 0 check (tax_cents >= 0),
  tip_cents int not null default 0 check (tip_cents >= 0),
  total_cents int not null default 0 check (total_cents >= 0),
  reward_redemption_id uuid,
  promotion_id uuid,
  payment_intent_id text unique,
  payment_status public.payment_status not null default 'requires_payment',
  refunded_cents int not null default 0 check (refunded_cents >= 0),
  delivery_provider public.delivery_provider,
  delivery_external_id text,
  delivery_tracking_url text,
  driver_snapshot jsonb,
  points_earned int not null default 0,
  idempotency_key text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (refunded_cents <= total_cents)
);
create index orders_user_idx on public.orders (user_id, created_at desc);
create index orders_location_status_idx on public.orders (location_id, status, created_at desc);
create index orders_restaurant_idx on public.orders (restaurant_id, created_at desc);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  item_id uuid references public.items (id) on delete set null,
  name_snapshot text not null,
  unit_price_cents int not null check (unit_price_cents >= 0),
  quantity int not null check (quantity > 0),
  line_total_cents int not null check (line_total_cents >= 0),
  notes text,
  modifiers jsonb not null default '[]'::jsonb, -- [{group, name, price_cents, placement}]
  created_at timestamptz not null default now()
);
create index order_items_order_idx on public.order_items (order_id);

create table public.order_events (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  from_status public.order_status,
  to_status public.order_status not null,
  actor_user_id uuid references auth.users (id) on delete set null,
  actor_role public.actor_role not null default 'system',
  note text,
  created_at timestamptz not null default now()
);
create index order_events_order_idx on public.order_events (order_id, created_at);

create table public.refunds (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders (id) on delete cascade,
  amount_cents int not null check (amount_cents > 0),
  reason text not null,
  stripe_refund_id text unique,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now()
);
create index refunds_order_idx on public.refunds (order_id);

create table public.ratings (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  location_id uuid not null references public.locations (id) on delete cascade,
  food_stars smallint not null check (food_stars between 1 and 5),
  delivery_thumb boolean,
  comment text check (char_length(comment) <= 1000),
  photo_path text,
  reply text check (char_length(reply) <= 1000),
  replied_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index ratings_location_idx on public.ratings (location_id, created_at desc);

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references public.orders (id) on delete set null,
  user_id uuid not null references auth.users (id) on delete cascade,
  type text not null check (type in ('missing_item', 'wrong_item', 'late', 'quality', 'other')),
  message text not null check (char_length(message) between 1 and 2000),
  status public.ticket_status not null default 'open',
  resolution text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index support_tickets_order_idx on public.support_tickets (order_id);

-- Keep location rating aggregates in sync.
create or replace function public.refresh_location_rating()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare lid uuid := coalesce(new.location_id, old.location_id);
begin
  update public.locations l
     set rating_avg = s.avg, rating_count = s.cnt
    from (select round(avg(food_stars)::numeric, 2) as avg, count(*)::int as cnt
            from public.ratings where location_id = lid) s
   where l.id = lid;
  return null;
end;
$$;
create trigger ratings_refresh after insert or update of food_stars or delete on public.ratings
  for each row execute function public.refresh_location_rating();

create or replace function public.order_location(oid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select location_id from public.orders where id = oid; $$;

create or replace function public.owns_order(oid uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.orders where id = oid and user_id = (select auth.uid()));
$$;

-- ---------------------------------------------------------------- RLS
alter table public.carts enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.order_events enable row level security;
alter table public.refunds enable row level security;
alter table public.ratings enable row level security;
alter table public.support_tickets enable row level security;

create policy carts_all_own on public.carts
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Orders: read own or for an accessible location. No client writes.
create policy orders_select on public.orders
  for select to authenticated
  using (user_id = (select auth.uid()) or public.can_access_location(location_id));

create policy order_items_select on public.order_items
  for select to authenticated
  using (public.owns_order(order_id) or public.can_access_location(public.order_location(order_id)));

create policy order_events_select on public.order_events
  for select to authenticated
  using (public.owns_order(order_id) or public.can_access_location(public.order_location(order_id)));

create policy refunds_select on public.refunds
  for select to authenticated
  using (public.owns_order(order_id)
         or public.can_access_location(public.order_location(order_id), 'manager'));

-- Ratings: public read; customers rate their own finished orders once;
-- members reply (reply columns only).
create policy ratings_select on public.ratings
  for select to anon, authenticated using (true);
create policy ratings_insert_own on public.ratings
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.orders o
      where o.id = order_id and o.user_id = (select auth.uid())
        and o.location_id = ratings.location_id
        and o.status in ('picked_up', 'delivered')
    )
  );
create policy ratings_update_reply on public.ratings
  for update to authenticated
  using (public.can_access_location(location_id, 'manager'))
  with check (public.can_access_location(location_id, 'manager'));
revoke update on public.ratings from authenticated, anon;
grant update (reply, replied_at) on public.ratings to authenticated;

create policy support_tickets_select on public.support_tickets
  for select to authenticated
  using (user_id = (select auth.uid())
         or (order_id is not null
             and public.can_access_location(public.order_location(order_id))));
create policy support_tickets_insert_own on public.support_tickets
  for insert to authenticated
  with check (user_id = (select auth.uid())
              and (order_id is null or public.owns_order(order_id)));
create policy support_tickets_update_merchant on public.support_tickets
  for update to authenticated
  using (order_id is not null
         and public.can_access_location(public.order_location(order_id), 'manager'))
  with check (order_id is not null
              and public.can_access_location(public.order_location(order_id), 'manager'));
revoke update on public.support_tickets from authenticated, anon;
grant update (status, resolution) on public.support_tickets to authenticated;
