-- P2 · Menu: menus, schedules, categories, items, modifiers, upsells.

create table public.menus (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  name text not null,
  position int not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index menus_restaurant_idx on public.menus (restaurant_id);

create table public.menu_schedules (
  id uuid primary key default gen_random_uuid(),
  menu_id uuid not null references public.menus (id) on delete cascade,
  weekday smallint not null check (weekday between 0 and 6),
  starts time not null,
  ends time not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index menu_schedules_menu_idx on public.menu_schedules (menu_id);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  menu_id uuid not null references public.menus (id) on delete cascade,
  name text not null,
  description text,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index categories_menu_idx on public.categories (menu_id, position);

create table public.items (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  category_id uuid references public.categories (id) on delete set null,
  name text not null,
  description text,
  image_path text,
  base_price_cents int not null check (base_price_cents >= 0),
  tax_code text,
  calories int check (calories >= 0),
  calories_max int check (calories_max >= 0),
  allergens text[] not null default '{}',
  dietary text[] not null default '{}',
  badges text[] not null default '{}',
  modes public.fulfillment_mode[] not null default '{delivery,pickup,curbside}',
  position int not null default 0,
  active boolean not null default true,
  allow_notes boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index items_restaurant_idx on public.items (restaurant_id);
create index items_category_idx on public.items (category_id, position);
create index items_name_trgm on public.items using gin (name extensions.gin_trgm_ops);

create table public.item_location_overrides (
  item_id uuid not null references public.items (id) on delete cascade,
  location_id uuid not null references public.locations (id) on delete cascade,
  price_cents int check (price_cents >= 0),
  hidden boolean not null default false,
  sold_out_until timestamptz, -- "86'd"; 'infinity' = until turned back on
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (item_id, location_id)
);
create index item_location_overrides_location_idx on public.item_location_overrides (location_id);

create table public.modifier_groups (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  name text not null,
  selection public.modifier_selection not null default 'single',
  min_select int not null default 0 check (min_select >= 0),
  max_select int check (max_select is null or max_select >= 1),
  required boolean not null default false,
  allow_placement boolean not null default false, -- pizza halves
  free_quantity int not null default 0 check (free_quantity >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (max_select is null or max_select >= min_select)
);
create index modifier_groups_restaurant_idx on public.modifier_groups (restaurant_id);

create table public.item_modifier_groups (
  item_id uuid not null references public.items (id) on delete cascade,
  group_id uuid not null references public.modifier_groups (id) on delete cascade,
  position int not null default 0,
  primary key (item_id, group_id)
);
create index item_modifier_groups_group_idx on public.item_modifier_groups (group_id);

create table public.modifiers (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.modifier_groups (id) on delete cascade,
  name text not null,
  price_cents int not null default 0 check (price_cents >= 0),
  calories int,
  is_default boolean not null default false,
  position int not null default 0,
  active boolean not null default true,
  sold_out_until timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index modifiers_group_idx on public.modifiers (group_id, position);

create table public.upsells (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  source_category_id uuid references public.categories (id) on delete cascade,
  item_id uuid not null references public.items (id) on delete cascade,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index upsells_restaurant_idx on public.upsells (restaurant_id);

-- ---------------------------------------------------------------- helpers
create or replace function public.menu_restaurant(mid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select restaurant_id from public.menus where id = mid; $$;

create or replace function public.category_restaurant(cid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$
  select m.restaurant_id from public.categories c join public.menus m on m.id = c.menu_id
  where c.id = cid;
$$;

create or replace function public.item_restaurant(iid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select restaurant_id from public.items where id = iid; $$;

create or replace function public.group_restaurant(gid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select restaurant_id from public.modifier_groups where id = gid; $$;

-- ---------------------------------------------------------------- RLS
-- Public reads live restaurants' menus; managers edit; staff may 86 items.
alter table public.menus enable row level security;
alter table public.menu_schedules enable row level security;
alter table public.categories enable row level security;
alter table public.items enable row level security;
alter table public.item_location_overrides enable row level security;
alter table public.modifier_groups enable row level security;
alter table public.item_modifier_groups enable row level security;
alter table public.modifiers enable row level security;
alter table public.upsells enable row level security;

do $$
declare
  spec text[];
  specs text[][] := array[
    array['menus', 'restaurant_id'],
    array['menu_schedules', 'public.menu_restaurant(menu_id)'],
    array['categories', 'public.menu_restaurant(menu_id)'],
    array['items', 'restaurant_id'],
    array['modifier_groups', 'restaurant_id'],
    array['item_modifier_groups', 'public.item_restaurant(item_id)'],
    array['modifiers', 'public.group_restaurant(group_id)'],
    array['upsells', 'restaurant_id']
  ];
begin
  foreach spec slice 1 in array specs loop
    execute format($f$
      create policy %1$s_select on public.%1$s for select to anon, authenticated
        using (public.is_live_restaurant(%2$s) or public.is_member(%2$s));
      create policy %1$s_write on public.%1$s for all to authenticated
        using (public.is_member(%2$s, 'manager'))
        with check (public.is_member(%2$s, 'manager'));
    $f$, spec[1], spec[2]);
  end loop;
end;
$$;

-- Price / hidden overrides: managers. Sold-out ("86") is a kitchen action
-- done through set_item_sold_out / set_modifier_sold_out below.
create policy item_location_overrides_select on public.item_location_overrides
  for select to anon, authenticated
  using (public.is_live_restaurant(public.location_restaurant(location_id))
         or public.can_access_location(location_id));
create policy item_location_overrides_write on public.item_location_overrides
  for all to authenticated
  using (public.can_access_location(location_id, 'manager')
         and public.item_restaurant(item_id) = public.location_restaurant(location_id))
  with check (public.can_access_location(location_id, 'manager')
              and public.item_restaurant(item_id) = public.location_restaurant(location_id));

-- Staff 86 an item at one location (until = null puts it back on sale).
create or replace function public.set_item_sold_out(
  p_item_id uuid,
  p_location_id uuid,
  p_until timestamptz
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.can_access_location(p_location_id, 'staff')
     or public.item_restaurant(p_item_id) is distinct from public.location_restaurant(p_location_id) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  insert into public.item_location_overrides (item_id, location_id, sold_out_until)
  values (p_item_id, p_location_id, p_until)
  on conflict (item_id, location_id) do update set sold_out_until = excluded.sold_out_until;
end;
$$;

-- Staff 86 a modifier (e.g. "out of mushrooms") for the whole restaurant.
create or replace function public.set_modifier_sold_out(p_modifier_id uuid, p_until timestamptz)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare rid uuid;
begin
  select g.restaurant_id into rid
  from public.modifiers m join public.modifier_groups g on g.id = m.group_id
  where m.id = p_modifier_id;
  if rid is null or not public.is_member(rid, 'staff') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  update public.modifiers set sold_out_until = p_until where id = p_modifier_id;
end;
$$;

revoke execute on function public.set_item_sold_out, public.set_modifier_sold_out from public, anon;
grant execute on function public.set_item_sold_out, public.set_modifier_sold_out to authenticated;
