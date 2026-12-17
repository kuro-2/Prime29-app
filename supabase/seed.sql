-- Prime29 demo seed (local stack / dev project only).
-- 3 restaurants × 2 locations, full menus with modifiers, hours, zones, fees,
-- loyalty programs, rewards, promos and demo users.
--
-- Demo logins (local/dev test accounts only, never real people):
--   customer@prime29.test  · owner@prime29.test  · manager@prime29.test · staff@prime29.test
--   password for all: Prime29-demo-2026
-- Photos: image paths point into the `restaurant-media` bucket; upload real
-- photography there (the apps fall back to initials until then).

-- ------------------------------------------------------------- users
do $$
declare
  u record;
begin
  for u in
    select * from (values
      ('a0000000-0000-4000-8000-000000000001'::uuid, 'customer@prime29.test', 'Jamie Rivera', '+12015550101'),
      ('a0000000-0000-4000-8000-000000000002'::uuid, 'owner@prime29.test', 'Tony Russo', '+12015550102'),
      ('a0000000-0000-4000-8000-000000000003'::uuid, 'manager@prime29.test', 'Priya Shah', '+12015550103'),
      ('a0000000-0000-4000-8000-000000000004'::uuid, 'staff@prime29.test', 'Marcus Lee', '+12015550104')
    ) as t(id, email, name, phone)
  loop
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change
    ) values (
      '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
      extensions.crypt('Prime29-demo-2026', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}', jsonb_build_object('full_name', u.name),
      now(), now(), '', '', '', ''
    ) on conflict (id) do nothing;
    insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (gen_random_uuid(), u.id, u.id::text,
            jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
            'email', now(), now(), now())
    on conflict do nothing;
    update public.profiles set phone = u.phone where id = u.id;
  end loop;
  update public.profiles
     set birthday = '1994-12-18', marketing_push = true, sms_transactional = true
   where id = 'a0000000-0000-4000-8000-000000000001';
end;
$$;

insert into public.addresses (user_id, label, line1, line2, city, state, zip, lat, lng, instructions, dropoff_type, is_default)
values
  ('a0000000-0000-4000-8000-000000000001', 'Home', '221 Washington St', 'Apt 4B', 'Hoboken', 'NJ', '07030', 40.7406, -74.0303, 'Buzz 4B', 'leave_at_door', true),
  ('a0000000-0000-4000-8000-000000000001', 'Work', '30 Hudson St', 'Floor 12', 'Jersey City', 'NJ', '07302', 40.7163, -74.0337, 'Front desk', 'hand_to_me', false);

-- ------------------------------------------------------------- restaurants
insert into public.restaurants (id, name, slug, cuisine, price_level, brand_color, description, status, commission_bps, logo_url, cover_url) values
  ('b0000000-0000-4000-8000-000000000001', 'Tony''s Pizza', 'tonys-pizza', '{Pizza,Italian}', 2, '#B8432F',
   'Hand-tossed New Jersey pies since 1987. Fresh dough every morning.', 'live', 1000,
   'b0000000-0000-4000-8000-000000000001/logo.png', 'b0000000-0000-4000-8000-000000000001/cover.jpg'),
  ('b0000000-0000-4000-8000-000000000002', 'Smash Shack', 'smash-shack', '{Burgers,American}', 2, '#1F4E79',
   'Smashed-to-order burgers, hand-cut fries and real milkshakes.', 'live', 1000,
   'b0000000-0000-4000-8000-000000000002/logo.png', 'b0000000-0000-4000-8000-000000000002/cover.jpg'),
  ('b0000000-0000-4000-8000-000000000003', 'Casa Verde', 'casa-verde', '{Mexican,Tacos}', 2, '#2E7D4F',
   'Street tacos, burritos and bowls with salsas made in house daily.', 'live', 1000,
   'b0000000-0000-4000-8000-000000000003/logo.png', 'b0000000-0000-4000-8000-000000000003/cover.jpg');

insert into public.restaurant_members (restaurant_id, user_id, role, location_ids) values
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000002', 'owner', null),
  ('b0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000002', 'owner', null),
  ('b0000000-0000-4000-8000-000000000003', 'a0000000-0000-4000-8000-000000000002', 'owner', null),
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000003', 'manager', null),
  ('b0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000004', 'staff',
   array['c0000000-0000-4000-8000-000000000011']::uuid[]);

insert into public.locations (id, restaurant_id, name, phone, line1, city, state, zip, lat, lng, timezone,
  default_prep_minutes, accepts_curbside, auto_accept, pay_at_store) values
  ('c0000000-0000-4000-8000-000000000011', 'b0000000-0000-4000-8000-000000000001', 'Hoboken', '(201) 555-0111', '520 Washington St', 'Hoboken', 'NJ', '07030', 40.7445, -74.0291, 'America/New_York', 20, true, false, true),
  ('c0000000-0000-4000-8000-000000000012', 'b0000000-0000-4000-8000-000000000001', 'Jersey City', '(201) 555-0112', '95 Newark Ave', 'Jersey City', 'NJ', '07302', 40.7209, -74.0446, 'America/New_York', 20, false, false, false),
  ('c0000000-0000-4000-8000-000000000021', 'b0000000-0000-4000-8000-000000000002', 'Williamsburg', '(718) 555-0121', '180 N 6th St', 'Brooklyn', 'NY', '11211', 40.7183, -73.9581, 'America/New_York', 15, true, true, false),
  ('c0000000-0000-4000-8000-000000000022', 'b0000000-0000-4000-8000-000000000002', 'Chelsea', '(212) 555-0122', '210 W 23rd St', 'New York', 'NY', '10011', 40.7440, -73.9965, 'America/New_York', 15, false, false, false),
  ('c0000000-0000-4000-8000-000000000031', 'b0000000-0000-4000-8000-000000000003', 'South Congress', '(512) 555-0131', '1400 S Congress Ave', 'Austin', 'TX', '78704', 30.2490, -97.7495, 'America/Chicago', 15, true, false, true),
  ('c0000000-0000-4000-8000-000000000032', 'b0000000-0000-4000-8000-000000000003', 'East Austin', '(512) 555-0132', '1100 E 6th St', 'Austin', 'TX', '78702', 30.2635, -97.7300, 'America/Chicago', 15, false, false, false);

-- Hours: pizza 11–11 (Fri/Sat to 1 AM), burgers 11–10, Mexican 8 AM–10 PM.
insert into public.opening_hours (location_id, weekday, opens, closes)
select l.id, d, h.opens, case when l.restaurant_id = 'b0000000-0000-4000-8000-000000000001' and d in (5, 6)
                               then '01:00'::time else h.closes end
from public.locations l
cross join generate_series(0, 6) d
join (values
  ('b0000000-0000-4000-8000-000000000001'::uuid, '11:00'::time, '23:00'::time),
  ('b0000000-0000-4000-8000-000000000002'::uuid, '11:00'::time, '22:00'::time),
  ('b0000000-0000-4000-8000-000000000003'::uuid, '08:00'::time, '22:00'::time)
) h(rid, opens, closes) on h.rid = l.restaurant_id;

insert into public.special_hours (location_id, date, closed, note)
select id, make_date(extract(year from now())::int, 12, 25), true, 'Closed for Christmas'
from public.locations;

-- Delivery zones: 3 mi radius ($1.99), 3–5 mi ring as an outer zone ($3.99).
insert into public.delivery_zones (location_id, name, area, fee_cents, min_order_cents, extra_minutes, provider)
select id, 'Nearby (3 mi)',
       extensions.st_buffer(location, 4828)::extensions.geography(polygon, 4326), 199, 1000, 0, 'in_house'
from public.locations;
insert into public.delivery_zones (location_id, name, area, fee_cents, min_order_cents, extra_minutes, provider)
select id, 'Extended (5 mi)',
       extensions.st_buffer(location, 8047)::extensions.geography(polygon, 4326), 399, 2000, 10, 'doordash'
from public.locations;

insert into public.fees (location_id, type, mode, pct_bps, flat_cents, cap_cents, threshold_cents)
select id, 'service'::public.fee_type, 'percent_capped'::public.fee_mode, 500, null::int, 300, null::int from public.locations
union all
select id, 'small_order'::public.fee_type, 'flat'::public.fee_mode, null::int, 200, null::int, 1200 from public.locations;

-- ------------------------------------------------------------- menu helpers
create or replace function pg_temp.grp(
  rid uuid, gname text, sel public.modifier_selection, mn int, mx int, req boolean,
  opts text[], prices int[], placement boolean default false, defaults int[] default '{}'
) returns uuid language plpgsql as $$
declare gid uuid;
begin
  insert into public.modifier_groups (restaurant_id, name, selection, min_select, max_select, required, allow_placement)
  values (rid, gname, sel, mn, mx, req, placement) returning id into gid;
  insert into public.modifiers (group_id, name, price_cents, position, is_default)
  select gid, opts[i], prices[i], i, i = any (defaults)
  from generate_subscripts(opts, 1) i;
  return gid;
end;
$$;

create or replace function pg_temp.item(
  rid uuid, cat uuid, iname text, descr text, price int, cal int, cal_max int,
  pos int, groups uuid[] default '{}', badges text[] default '{}', dietary text[] default '{}',
  allergens text[] default '{}', img text default null
) returns uuid language plpgsql as $$
declare iid uuid;
begin
  insert into public.items (restaurant_id, category_id, name, description, base_price_cents,
    calories, calories_max, position, badges, dietary, allergens, image_path)
  values (rid, cat, iname, descr, price, cal, cal_max, pos, badges, dietary, allergens,
    coalesce(img, rid::text || '/items/' || lower(regexp_replace(iname, '[^A-Za-z0-9]+', '-', 'g')) || '.jpg'))
  returning id into iid;
  insert into public.item_modifier_groups (item_id, group_id, position)
  select iid, groups[i], i from generate_subscripts(groups, 1) i;
  return iid;
end;
$$;

create or replace function pg_temp.cat(mid uuid, cname text, pos int, descr text default null)
returns uuid language sql as $$
  insert into public.categories (menu_id, name, position, description) values (mid, cname, pos, descr)
  returning id;
$$;

-- ------------------------------------------------------------- Tony's Pizza
do $$
declare
  rid constant uuid := 'b0000000-0000-4000-8000-000000000001';
  mid uuid; c_pizza uuid; c_apps uuid; c_salads uuid; c_desserts uuid; c_drinks uuid;
  g_size uuid; g_crust uuid; g_toppings uuid; g_sauce uuid; g_dressing uuid; g_dip uuid; g_soda uuid;
  pep uuid; knots uuid; soda uuid; cannoli uuid;
begin
  insert into public.menus (restaurant_id, name) values (rid, 'All day') returning id into mid;
  c_pizza := pg_temp.cat(mid, 'Pizzas', 1, '12" medium, 14" large or 18" party.');
  c_apps := pg_temp.cat(mid, 'Starters', 2);
  c_salads := pg_temp.cat(mid, 'Salads', 3);
  c_desserts := pg_temp.cat(mid, 'Desserts', 4);
  c_drinks := pg_temp.cat(mid, 'Drinks', 5);

  g_size := pg_temp.grp(rid, 'Size', 'single', 1, 1, true,
    '{"Medium 12\"","Large 14\"","Party 18\""}', '{0,300,800}', false, '{1}');
  g_crust := pg_temp.grp(rid, 'Crust', 'single', 1, 1, true,
    '{Hand-tossed,"Thin & crispy","Gluten-free 12\""}', '{0,0,300}', false, '{1}');
  g_toppings := pg_temp.grp(rid, 'Toppings', 'multi', 0, 10, false,
    '{Pepperoni,Sausage,Mushrooms,Onions,"Green peppers","Black olives",Jalapeños,"Extra cheese",Bacon,"Fresh basil"}',
    '{200,200,150,150,150,150,150,200,250,100}', true);
  g_sauce := pg_temp.grp(rid, 'Sauce', 'single', 1, 1, true,
    '{"Classic tomato","Garlic white","Spicy vodka"}', '{0,0,100}', false, '{1}');
  g_dressing := pg_temp.grp(rid, 'Dressing', 'single', 1, 1, true,
    '{Caesar,Balsamic,Ranch}', '{0,0,0}', false, '{1}');
  g_dip := pg_temp.grp(rid, 'Dipping sauce', 'multi', 0, 3, false,
    '{Marinara,Ranch,"Blue cheese"}', '{75,75,75}');
  g_soda := pg_temp.grp(rid, 'Flavor', 'single', 1, 1, true,
    '{Coke,"Diet Coke",Sprite,"Ginger ale"}', '{0,0,0,0}', false, '{1}');

  pep := pg_temp.item(rid, c_pizza, 'Pepperoni Pizza', 'Tomato sauce, mozzarella and cup-and-char pepperoni.', 1499, 2160, 3880, 1,
    array[g_size, g_crust, g_sauce, g_toppings], '{Popular}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_pizza, 'Margherita', 'San Marzano tomato, fresh mozzarella, basil, olive oil.', 1399, 1920, 3400, 2,
    array[g_size, g_crust, g_toppings], '{}', '{Vegetarian}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_pizza, 'Build Your Own', 'Start with cheese and add anything — halves welcome.', 1299, 1800, 4200, 3,
    array[g_size, g_crust, g_sauce, g_toppings], '{}', '{Vegetarian}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_pizza, 'Meat Lover''s', 'Pepperoni, sausage, bacon and meatball.', 1899, 2640, 4720, 4,
    array[g_size, g_crust, g_toppings], '{}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_pizza, 'Hot Honey Soppressata', 'Spicy soppressata, mozzarella, Calabrian hot honey.', 1799, 2300, 4100, 5,
    array[g_size, g_crust, g_toppings], '{New,Spicy}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_pizza, 'Garden Veggie', 'Mushrooms, peppers, onions, olives, spinach.', 1699, 1880, 3500, 6,
    array[g_size, g_crust, g_toppings], '{}', '{Vegetarian}', '{Gluten,Dairy}');
  knots := pg_temp.item(rid, c_apps, 'Garlic Knots (6)', 'Baked to order, garlic butter, parmesan.', 649, 640, null, 1,
    array[g_dip], '{Popular}', '{Vegetarian}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_apps, 'Buffalo Wings (10)', 'Crispy wings tossed in buffalo, with celery.', 1399, 980, null, 2,
    array[g_dip], '{Spicy}', '{}', '{Dairy}');
  perform pg_temp.item(rid, c_apps, 'Mozzarella Sticks', 'Six sticks with marinara.', 899, 760, null, 3,
    '{}', '{}', '{Vegetarian}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_salads, 'Caesar Salad', 'Romaine, parmesan, croutons.', 999, 450, null, 1,
    array[g_dressing], '{}', '{}', '{Gluten,Dairy,Egg,Fish}');
  perform pg_temp.item(rid, c_salads, 'Antipasto Salad', 'Salami, provolone, olives, peppers, greens.', 1299, 620, null, 2,
    array[g_dressing], '{}', '{}', '{Dairy}');
  cannoli := pg_temp.item(rid, c_desserts, 'Cannoli (2)', 'Ricotta and chocolate chip, filled to order.', 699, 560, null, 1,
    '{}', '{}', '{Vegetarian}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_desserts, 'NY Cheesecake', 'Classic slice with strawberry.', 749, 710, null, 2,
    '{}', '{}', '{Vegetarian}', '{Gluten,Dairy,Egg}');
  soda := pg_temp.item(rid, c_drinks, '2-Liter Soda', null, 399, 0, 800, 1, array[g_soda]);
  perform pg_temp.item(rid, c_drinks, 'Bottled Water', null, 199, 0, null, 2);

  insert into public.upsells (restaurant_id, source_category_id, item_id, position) values
    (rid, c_pizza, knots, 1), (rid, c_pizza, soda, 2), (rid, null, cannoli, 3);
  -- 86'd at Jersey City so the sold-out state shows up.
  insert into public.item_location_overrides (item_id, location_id, sold_out_until)
  values (cannoli, 'c0000000-0000-4000-8000-000000000012', 'infinity');
  insert into public.item_location_overrides (item_id, location_id, price_cents)
  values (pep, 'c0000000-0000-4000-8000-000000000012', 1599);
end;
$$;

-- ------------------------------------------------------------- Smash Shack
do $$
declare
  rid constant uuid := 'b0000000-0000-4000-8000-000000000002';
  mid uuid; c_burgers uuid; c_chicken uuid; c_sides uuid; c_shakes uuid; c_drinks uuid;
  g_patties uuid; g_temp uuid; g_cheese uuid; g_addons uuid; g_bun uuid; g_fry_size uuid; g_shake uuid; g_soda uuid;
  fries uuid; shake uuid;
begin
  insert into public.menus (restaurant_id, name) values (rid, 'All day') returning id into mid;
  c_burgers := pg_temp.cat(mid, 'Burgers', 1, 'Two thin smashed patties unless you say otherwise.');
  c_chicken := pg_temp.cat(mid, 'Chicken', 2);
  c_sides := pg_temp.cat(mid, 'Sides', 3);
  c_shakes := pg_temp.cat(mid, 'Shakes', 4);
  c_drinks := pg_temp.cat(mid, 'Drinks', 5);

  g_patties := pg_temp.grp(rid, 'Patties', 'single', 1, 1, true, '{Single,Double,Triple}', '{0,350,650}', false, '{2}');
  g_cheese := pg_temp.grp(rid, 'Cheese', 'single', 1, 1, true, '{American,Cheddar,"Pepper jack","No cheese"}', '{0,0,0,0}', false, '{1}');
  g_addons := pg_temp.grp(rid, 'Add-ons', 'multi', 0, 6, false,
    '{Bacon,"Fried egg",Avocado,"Grilled onions",Jalapeños,"Extra pickles"}', '{250,150,200,100,75,0}');
  g_bun := pg_temp.grp(rid, 'Bun', 'single', 1, 1, true, '{"Potato bun","Lettuce wrap","Gluten-free bun"}', '{0,0,200}', false, '{1}');
  g_temp := pg_temp.grp(rid, 'Spice level', 'single', 1, 1, true, '{Classic,"Nashville hot"}', '{0,0}', false, '{1}');
  g_fry_size := pg_temp.grp(rid, 'Size', 'single', 1, 1, true, '{Regular,Large}', '{0,200}', false, '{1}');
  g_shake := pg_temp.grp(rid, 'Flavor', 'single', 1, 1, true, '{Vanilla,Chocolate,Strawberry,"Cookies & cream"}', '{0,0,0,100}', false, '{1}');
  g_soda := pg_temp.grp(rid, 'Drink', 'single', 1, 1, true, '{Coke,"Diet Coke",Sprite,Lemonade}', '{0,0,0,50}', false, '{1}');

  perform pg_temp.item(rid, c_burgers, 'Classic Smash', 'American cheese, pickles, onions, shack sauce.', 1149, 820, 1350, 1,
    array[g_patties, g_cheese, g_bun, g_addons], '{Popular}', '{}', '{Gluten,Dairy,Egg}');
  perform pg_temp.item(rid, c_burgers, 'Bacon Jam', 'Cheddar, bacon jam, crispy onions.', 1399, 1040, 1550, 2,
    array[g_patties, g_cheese, g_bun, g_addons], '{}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_burgers, 'Jalapeño Heat', 'Pepper jack, pickled jalapeños, chipotle mayo.', 1349, 960, 1480, 3,
    array[g_patties, g_cheese, g_bun, g_addons], '{Spicy}', '{}', '{Gluten,Dairy,Egg}');
  perform pg_temp.item(rid, c_burgers, 'Impossible Smash', 'Plant-based patty, vegan cheese, all the fixings.', 1449, 780, null, 4,
    array[g_bun, g_addons], '{}', '{Vegan}', '{Gluten,Soy}');
  perform pg_temp.item(rid, c_chicken, 'Crispy Chicken Sandwich', 'Buttermilk-fried thigh, slaw, pickles.', 1299, 890, null, 1,
    array[g_temp, g_bun, g_addons], '{}', '{}', '{Gluten,Dairy,Egg}');
  perform pg_temp.item(rid, c_chicken, 'Chicken Tenders (4)', 'With honey mustard.', 1099, 740, null, 2,
    array[g_temp], '{}', '{}', '{Gluten,Egg}');
  fries := pg_temp.item(rid, c_sides, 'Hand-cut Fries', 'Sea salt.', 449, 420, 610, 1,
    array[g_fry_size], '{Popular}', '{Vegan}', '{}');
  perform pg_temp.item(rid, c_sides, 'Cheese Fries', 'With house cheese sauce.', 599, 680, 900, 2,
    array[g_fry_size], '{}', '{Vegetarian}', '{Dairy}');
  perform pg_temp.item(rid, c_sides, 'Onion Rings', 'Beer-battered.', 549, 560, null, 3, '{}', '{}', '{Vegetarian}', '{Gluten}');
  shake := pg_temp.item(rid, c_shakes, 'Hand-spun Shake', 'Real ice cream, whole milk.', 699, 740, 890, 1,
    array[g_shake], '{}', '{Vegetarian}', '{Dairy}');
  perform pg_temp.item(rid, c_drinks, 'Fountain Drink', null, 299, 0, 290, 1, array[g_soda]);

  insert into public.upsells (restaurant_id, source_category_id, item_id, position) values
    (rid, c_burgers, fries, 1), (rid, c_burgers, shake, 2);
end;
$$;

-- ------------------------------------------------------------- Casa Verde
do $$
declare
  rid constant uuid := 'b0000000-0000-4000-8000-000000000003';
  mid uuid; m_breakfast uuid; c_tacos uuid; c_burritos uuid; c_bowls uuid; c_sides uuid; c_drinks uuid; c_breakfast uuid;
  g_protein uuid; g_tortilla uuid; g_salsa uuid; g_extras uuid; g_rice uuid; g_beans uuid; g_agua uuid;
  chips uuid; agua uuid;
begin
  insert into public.menus (restaurant_id, name, position) values (rid, 'Breakfast', 1) returning id into m_breakfast;
  insert into public.menu_schedules (menu_id, weekday, starts, ends)
  select m_breakfast, d, '08:00', '11:00' from generate_series(0, 6) d;
  insert into public.menus (restaurant_id, name, position) values (rid, 'All day', 2) returning id into mid;

  c_breakfast := pg_temp.cat(m_breakfast, 'Breakfast tacos', 1, 'Served until 11:00 AM.');
  c_tacos := pg_temp.cat(mid, 'Tacos', 1, 'Three per order on house-pressed corn tortillas.');
  c_burritos := pg_temp.cat(mid, 'Burritos', 2);
  c_bowls := pg_temp.cat(mid, 'Bowls', 3);
  c_sides := pg_temp.cat(mid, 'Sides', 4);
  c_drinks := pg_temp.cat(mid, 'Drinks', 5);

  g_protein := pg_temp.grp(rid, 'Protein', 'single', 1, 1, true,
    '{"Carne asada","Al pastor","Chicken tinga",Carnitas,"Grilled veggies"}', '{200,0,0,0,0}', false, '{2}');
  g_tortilla := pg_temp.grp(rid, 'Tortilla', 'single', 1, 1, true, '{Corn,Flour}', '{0,0}', false, '{1}');
  g_salsa := pg_temp.grp(rid, 'Salsa', 'multi', 0, 2, false,
    '{"Salsa verde","Salsa roja","Habanero (very hot)"}', '{0,0,0}');
  g_extras := pg_temp.grp(rid, 'Extras', 'multi', 0, 4, false,
    '{Guacamole,Queso,"Sour cream","Pickled onions"}', '{250,200,75,50}');
  g_rice := pg_temp.grp(rid, 'Rice', 'single', 1, 1, true, '{"Cilantro-lime rice","Brown rice","No rice"}', '{0,0,0}', false, '{1}');
  g_beans := pg_temp.grp(rid, 'Beans', 'single', 1, 1, true, '{"Black beans","Pinto beans","No beans"}', '{0,0,0}', false, '{1}');
  g_agua := pg_temp.grp(rid, 'Flavor', 'single', 1, 1, true, '{Horchata,Jamaica,Tamarindo}', '{0,0,0}', false, '{1}');

  perform pg_temp.item(rid, c_breakfast, 'Migas Taco', 'Eggs, crispy tortilla strips, pico, cheese.', 399, 310, null, 1,
    array[g_tortilla, g_salsa], '{Popular}', '{Vegetarian}', '{Egg,Dairy}');
  perform pg_temp.item(rid, c_breakfast, 'Bacon, Egg & Cheese Taco', null, 449, 360, null, 2,
    array[g_tortilla, g_salsa], '{}', '{}', '{Egg,Dairy}');
  perform pg_temp.item(rid, c_tacos, 'Street Tacos', 'Onion, cilantro, lime. Pick your protein.', 1199, 540, 690, 1,
    array[g_protein, g_tortilla, g_salsa, g_extras], '{Popular}', '{}', '{}');
  perform pg_temp.item(rid, c_tacos, 'Baja Fish Tacos', 'Beer-battered cod, chipotle crema, slaw.', 1349, 720, null, 2,
    array[g_tortilla, g_salsa, g_extras], '{}', '{}', '{Fish,Gluten,Dairy,Egg}');
  perform pg_temp.item(rid, c_burritos, 'Classic Burrito', 'Rice, beans, cheese, pico in a flour tortilla.', 1249, 980, 1240, 1,
    array[g_protein, g_rice, g_beans, g_salsa, g_extras], '{}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_burritos, 'California Burrito', 'Carne asada, fries, cheese, guac.', 1449, 1210, null, 2,
    array[g_salsa, g_extras], '{Spicy}', '{}', '{Gluten,Dairy}');
  perform pg_temp.item(rid, c_bowls, 'Burrito Bowl', 'Everything but the tortilla.', 1249, 690, 950, 1,
    array[g_protein, g_rice, g_beans, g_salsa, g_extras], '{}', '{"Gluten-free"}', '{Dairy}');
  perform pg_temp.item(rid, c_bowls, 'Veggie Bowl', 'Grilled veggies, black beans, brown rice.', 1149, 610, null, 2,
    array[g_rice, g_salsa, g_extras], '{}', '{Vegan,"Gluten-free"}', '{}');
  chips := pg_temp.item(rid, c_sides, 'Chips & Guacamole', 'Fresh-fried chips, guac made hourly.', 699, 670, null, 1,
    '{}', '{Popular}', '{Vegan,"Gluten-free"}', '{}');
  perform pg_temp.item(rid, c_sides, 'Elote', 'Grilled corn, cotija, chile-lime mayo.', 549, 330, null, 2,
    '{}', '{}', '{Vegetarian,"Gluten-free"}', '{Dairy,Egg}');
  agua := pg_temp.item(rid, c_drinks, 'Agua Fresca', null, 399, 180, 260, 1, array[g_agua]);
  perform pg_temp.item(rid, c_drinks, 'Mexican Coke', null, 349, 150, null, 2);

  insert into public.upsells (restaurant_id, source_category_id, item_id, position) values
    (rid, c_tacos, chips, 1), (rid, c_burritos, chips, 1), (rid, null, agua, 2);
end;
$$;

-- ------------------------------------------------------------- loyalty
do $$
declare
  r record;
  pid uuid;
  t_member uuid; t_gold uuid;
  free_item uuid; bday uuid;
begin
  for r in select id, name from public.restaurants loop
    insert into public.loyalty_programs (restaurant_id, name, points_per_dollar, min_order_to_earn_cents,
      referral_points_referrer, referral_points_referee, referral_min_order_cents)
    values (r.id, r.name || ' Rewards', 10, 1000, 500, 250, 1500)
    returning id into pid;

    insert into public.loyalty_tiers (program_id, name, threshold_points, multiplier, benefits, position)
    values (pid, 'Member', 0, 1, '["Earn 10 points per $1"]', 1) returning id into t_member;
    insert into public.loyalty_tiers (program_id, name, threshold_points, multiplier, benefits, position)
    values (pid, 'Gold', 2500, 1.25, '["1.25× points","Free delivery once a month"]', 2) returning id into t_gold;

    select id into free_item from public.items
     where restaurant_id = r.id and name in ('2-Liter Soda', 'Hand-cut Fries', 'Chips & Guacamole');

    insert into public.rewards (program_id, name, description, points_cost, type, item_id, value, min_subtotal_cents, tier_id) values
      (pid, '$5 off your order', 'Any order of $15 or more.', 500, 'amount_off', null, 500, 1500, null),
      (pid, 'Free side', 'On us with any order.', 300, 'free_item', free_item, 0, 0, null),
      (pid, 'Free delivery', 'One delivery fee on us.', 400, 'free_delivery', null, 0, 1000, null),
      (pid, '20% off', 'Gold members only.', 1500, 'percent_off', null, 2000, 2000, t_gold);
    insert into public.rewards (program_id, name, description, points_cost, type, value)
    values (pid, 'Birthday treat', '$10 off during your birthday week.', 1, 'amount_off', 1000)
    returning id into bday;
    update public.loyalty_programs set birthday_reward_id = bday where id = pid;

    -- Demo customer is enrolled everywhere with some history.
    with acct as (
      insert into public.loyalty_accounts (program_id, user_id, tier_id, enrolled_at)
      values (pid, 'a0000000-0000-4000-8000-000000000001', t_member, now() - interval '90 days')
      returning id
    )
    insert into public.loyalty_ledger (account_id, type, points, status, reason, created_at)
    select acct.id, e.type::public.ledger_type, e.points, e.status::public.ledger_status, e.reason, now() - e.ago
    from acct, (values
      ('bonus', 100, 'available', 'Welcome bonus', interval '90 days'),
      ('earn_confirm', 320, 'available', null, interval '60 days'),
      ('earn_confirm', 220, 'available', null, interval '21 days'),
      ('earn_pending', 180, 'pending', null, interval '1 hour')
    ) e(type, points, status, reason, ago);
  end loop;
end;
$$;

-- ------------------------------------------------------------- promotions
insert into public.promotions (restaurant_id, name, code, type, value, min_subtotal_cents, auto_apply, first_order_only, per_customer_limit, modes, starts_at, ends_at)
values
  ('b0000000-0000-4000-8000-000000000001', '$5 off $25', null, 'amount_off', 500, 2500, true, false, null, '{delivery,pickup,curbside}', now() - interval '1 day', now() + interval '60 days'),
  ('b0000000-0000-4000-8000-000000000001', 'Welcome: 20% off your first order', 'WELCOME20', 'percent_off', 2000, 1500, false, true, 1, '{delivery,pickup,curbside}', null, null),
  ('b0000000-0000-4000-8000-000000000002', 'Free delivery over $30', null, 'free_delivery', 0, 3000, true, false, null, '{delivery}', null, null),
  ('b0000000-0000-4000-8000-000000000002', 'Shake it: $3 off', 'SHAKE3', 'amount_off', 300, 1200, false, false, 2, '{delivery,pickup,curbside}', null, now() + interval '30 days'),
  ('b0000000-0000-4000-8000-000000000003', 'Taco Tuesday 15% off', null, 'percent_off', 1500, 1000, true, false, null, '{pickup,curbside}', null, null);

update public.promotions set schedule = '[{"weekday":2,"starts":"00:00","ends":"23:59"}]'
 where name = 'Taco Tuesday 15% off';

-- ------------------------------------------------------------- demo orders
insert into public.orders (id, user_id, restaurant_id, location_id, mode, status, promised_at, accepted_at, ready_at, completed_at,
  customer_snapshot, subtotal_cents, service_fee_cents, tax_cents, tip_cents, total_cents, payment_status, points_earned, idempotency_key, created_at)
values
  ('d0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000011', 'pickup', 'picked_up', now() - interval '21 days' + interval '25 minutes',
   now() - interval '21 days' + interval '2 minutes', now() - interval '21 days' + interval '22 minutes', now() - interval '21 days' + interval '30 minutes',
   '{"first_name":"Jamie","phone":"+12015550101"}', 2148, 107, 142, 300, 2697, 'succeeded', 220, 'seed-order-1', now() - interval '21 days'),
  ('d0000000-0000-4000-8000-000000000002', 'a0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-000000000001',
   'c0000000-0000-4000-8000-000000000011', 'delivery', 'placed', now() + interval '35 minutes', null, null, null,
   '{"first_name":"Jamie","phone":"+12015550101"}', 1798, 90, 119, 400, 2606, 'authorized', 180, 'seed-order-2', now() - interval '1 hour');

insert into public.order_items (order_id, item_id, name_snapshot, unit_price_cents, quantity, line_total_cents, modifiers)
select 'd0000000-0000-4000-8000-000000000001'::uuid, id, name, 1499, 1, 1499,
       '[{"group":"Size","name":"Medium 12\"","price_cents":0},{"group":"Toppings","name":"Mushrooms","price_cents":150,"placement":"left"}]'::jsonb
from public.items where name = 'Pepperoni Pizza'
union all
select 'd0000000-0000-4000-8000-000000000001'::uuid, id, name, 649, 1, 649, '[]' from public.items where name = 'Garlic Knots (6)'
union all
select 'd0000000-0000-4000-8000-000000000002'::uuid, id, name, 1799, 1, 1799, '[{"group":"Size","name":"Medium 12\"","price_cents":0}]'
from public.items where name = 'Hot Honey Soppressata';

insert into public.order_events (order_id, from_status, to_status, actor_role, created_at) values
  ('d0000000-0000-4000-8000-000000000001', null, 'placed', 'customer', now() - interval '21 days'),
  ('d0000000-0000-4000-8000-000000000001', 'placed', 'accepted', 'staff', now() - interval '21 days' + interval '2 minutes'),
  ('d0000000-0000-4000-8000-000000000001', 'accepted', 'ready', 'staff', now() - interval '21 days' + interval '22 minutes'),
  ('d0000000-0000-4000-8000-000000000001', 'ready', 'picked_up', 'staff', now() - interval '21 days' + interval '30 minutes'),
  ('d0000000-0000-4000-8000-000000000002', null, 'placed', 'customer', now() - interval '1 hour');

insert into public.ratings (order_id, user_id, location_id, food_stars, comment)
values ('d0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001',
        'c0000000-0000-4000-8000-000000000011', 5, 'Best knots in Hoboken.');

-- ------------------------------------------------------------- The Cut (dev)
-- Shared demo invite for test builds (the app shows the code outside prod).
-- Real invites carry the guest's email and a single use.
insert into public.membership_invites (code, email, tier, max_uses, expires_at)
values ('CUT2026', null, 'diamond', 1000, '2027-12-31')
on conflict (code) do nothing;
