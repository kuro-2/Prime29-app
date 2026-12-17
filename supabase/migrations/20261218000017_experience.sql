-- PCD experience: table reservations, event RSVPs, The Cut memberships and
-- member profiles (until now kept only on the guest's phone).
--
-- * reservations: a guest books and cancels their own tables. Venue ids are
--   the app's PCD venue catalog ids (no restaurant rows yet). Cancelling goes
--   through cancel_reservation(); nothing else can change a booking.
-- * event_rsvps: one RSVP per guest per event; members-only events need an
--   active membership.
-- * membership_invites: invitation codes. Nobody reads them directly; a guest
--   redeems one with redeem_membership_invite(code), which checks the code is
--   live and was sent to their verified email.
-- * memberships: read-only for the member; created by the redemption.
-- * member_profiles: the member's own preferences, family and answers.
-- Every table cascades away with the auth user (account deletion) and is
-- included in export_my_data() (CCPA).

-- ------------------------------------------------------------------ tables

create table public.reservations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  venue_id text not null check (venue_id ~ '^[a-z0-9-]{2,40}$'),
  starts_at timestamptz not null,
  party text not null check (party ~ '^[1-9][0-9]?\+?$'),
  seating text not null default 'No preference' check (char_length(seating) <= 40),
  occasion text check (char_length(occasion) <= 40),
  requests text check (char_length(requests) <= 500),
  table_card boolean not null default false,
  confirmation text not null unique
    default upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8)),
  status text not null default 'booked' check (status in ('booked', 'cancelled')),
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index reservations_user_idx on public.reservations (user_id, starts_at desc);
create index reservations_venue_idx on public.reservations (venue_id, starts_at)
  where status = 'booked';

create table public.event_rsvps (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  event_id text not null check (event_id ~ '^[a-z0-9-]{2,60}$'),
  members_only boolean not null default false,
  bringing_guest boolean not null default false,
  status text not null default 'going' check (status in ('going', 'cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, event_id),
  -- The Cut. Socials series is always members only.
  check (members_only or event_id not like 'socials-%')
);

create table public.membership_invites (
  code text primary key check (code ~ '^[A-Z0-9]{4,16}$'),
  -- Null only for shared demo invites (seed data); real invites name a guest.
  email text check (email is null or email = lower(email)),
  tier text not null default 'diamond' check (tier in ('cut', 'diamond')),
  max_uses int not null default 1 check (max_uses > 0),
  uses int not null default 0 check (uses >= 0),
  expires_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.memberships (
  user_id uuid primary key references auth.users (id) on delete cascade,
  tier text not null check (tier in ('cut', 'diamond')),
  status text not null default 'active' check (status in ('active', 'ended')),
  member_since int not null default extract(year from now())::int,
  invite_code text references public.membership_invites (code) on delete set null,
  activated_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.member_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  family jsonb not null default '[]'
    check (jsonb_typeof(family) = 'array' and jsonb_array_length(family) <= 12),
  details jsonb not null default '{}'
    check (jsonb_typeof(details) = 'object' and pg_column_size(details) < 16384),
  nutrition text not null default 'Hide' check (nutrition in ('Show all', 'Calories', 'Hide')),
  diet text[] not null default '{}' check (cardinality(diet) <= 20),
  invites text[] not null default '{socials,tastings}' check (cardinality(invites) <= 10),
  table_card boolean not null default true,
  newsletter boolean not null default false,
  notify_boathouse boolean not null default false,
  updated_at timestamptz not null default now()
);

create trigger reservations_updated_at before update on public.reservations
  for each row execute function public.set_updated_at();
create trigger event_rsvps_updated_at before update on public.event_rsvps
  for each row execute function public.set_updated_at();
create trigger memberships_updated_at before update on public.memberships
  for each row execute function public.set_updated_at();
create trigger member_profiles_updated_at before update on public.member_profiles
  for each row execute function public.set_updated_at();

-- ------------------------------------------------------------------ RLS

alter table public.reservations enable row level security;
alter table public.event_rsvps enable row level security;
alter table public.membership_invites enable row level security;
alter table public.memberships enable row level security;
alter table public.member_profiles enable row level security;

create or replace function public.is_active_member(p_user uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.memberships m
                  where m.user_id = p_user and m.status = 'active');
$$;
revoke all on function public.is_active_member(uuid) from public, anon;
grant execute on function public.is_active_member(uuid) to authenticated, service_role;

-- Reservations: read your own; book for yourself, in the future, as booked.
create policy reservations_select_own on public.reservations
  for select to authenticated using (user_id = (select auth.uid()));
create policy reservations_insert_own on public.reservations
  for insert to authenticated
  with check (user_id = (select auth.uid())
              and status = 'booked'
              and cancelled_at is null
              and starts_at > now()
              and starts_at < now() + interval '180 days'
              -- The member table card is a member perk.
              and (not table_card or public.is_active_member((select auth.uid()))));
create policy reservations_admin on public.reservations
  for all to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());

-- RSVPs: your own; members-only events need an active membership.
create policy event_rsvps_select_own on public.event_rsvps
  for select to authenticated using (user_id = (select auth.uid()));
create policy event_rsvps_insert_own on public.event_rsvps
  for insert to authenticated
  with check (user_id = (select auth.uid())
              and (not members_only or public.is_active_member((select auth.uid()))));
create policy event_rsvps_update_own on public.event_rsvps
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid())
              and (not members_only or public.is_active_member((select auth.uid()))));
create policy event_rsvps_admin on public.event_rsvps
  for all to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());

-- Invites: platform admins only (guests go through the redemption function).
create policy membership_invites_admin on public.membership_invites
  for all to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());

-- Memberships: members read their own; only the redemption function and
-- admins write.
create policy memberships_select_own on public.memberships
  for select to authenticated using (user_id = (select auth.uid()));
create policy memberships_admin on public.memberships
  for all to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());

-- Member profiles: entirely the guest's own.
create policy member_profiles_all_own on public.member_profiles
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- ------------------------------------------------------------------ functions

create or replace function public.cancel_reservation(p_id uuid)
returns public.reservations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.reservations;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  update public.reservations
     set status = 'cancelled', cancelled_at = now()
   where id = p_id and user_id = auth.uid() and status = 'booked'
  returning * into v_row;
  if v_row.id is null then
    raise exception 'That reservation can’t be cancelled.' using errcode = '22023';
  end if;
  return v_row;
end;
$$;

create or replace function public.redeem_membership_invite(p_code text)
returns public.memberships
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_email text;
  v_verified timestamptz;
  v_invite public.membership_invites;
  v_row public.memberships;
begin
  if v_uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  select lower(u.email), u.email_confirmed_at into v_email, v_verified
    from auth.users u where u.id = v_uid;

  select * into v_invite from public.membership_invites i
   where i.code = upper(trim(p_code))
   for update;
  if v_invite.code is null
     or (v_invite.expires_at is not null and v_invite.expires_at < now())
     or v_invite.uses >= v_invite.max_uses
     or (v_invite.email is not null
         and (v_email is distinct from v_invite.email or v_verified is null)) then
    raise exception 'We couldn’t verify that code. Check your invitation, or ask the concierge.'
      using errcode = '22023';
  end if;

  insert into public.memberships (user_id, tier, status, invite_code)
  values (v_uid, v_invite.tier, 'active', v_invite.code)
  on conflict (user_id) do update
     set tier = excluded.tier, status = 'active', invite_code = excluded.invite_code,
         activated_at = now()
  returning * into v_row;

  update public.membership_invites set uses = uses + 1 where code = v_invite.code;
  insert into public.member_profiles (user_id) values (v_uid) on conflict do nothing;
  insert into public.audit_log (actor_user_id, action, entity, entity_id, after)
  values (v_uid, 'membership.activate', 'user', v_uid,
          jsonb_build_object('tier', v_invite.tier, 'code', v_invite.code));
  return v_row;
end;
$$;

revoke all on function public.cancel_reservation(uuid) from public, anon;
revoke all on function public.redeem_membership_invite(text) from public, anon;
grant execute on function public.cancel_reservation(uuid) to authenticated;
grant execute on function public.redeem_membership_invite(text) to authenticated;

-- ------------------------------------------------------------------ export

create or replace function public.export_my_experience()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'reservations', coalesce((select jsonb_agg(to_jsonb(r) - 'user_id' order by r.starts_at)
                                from public.reservations r where r.user_id = auth.uid()), '[]'),
    'event_rsvps', coalesce((select jsonb_agg(to_jsonb(e) - 'user_id' order by e.created_at)
                               from public.event_rsvps e where e.user_id = auth.uid()), '[]'),
    'membership', (select to_jsonb(m) - 'user_id' from public.memberships m
                    where m.user_id = auth.uid()),
    'member_profile', (select to_jsonb(p) - 'user_id' from public.member_profiles p
                        where p.user_id = auth.uid()));
$$;
revoke all on function public.export_my_experience() from public, anon;
grant execute on function public.export_my_experience() to authenticated;

-- export_my_data() gains the experience section.
do $$
declare
  v_src text := pg_get_functiondef('public.export_my_data()'::regprocedure);
begin
  if position('''experience''' in v_src) = 0 then
    v_src := replace(
      v_src,
      '''exported_at'', now(),',
      '''exported_at'', now(),
    ''experience'', public.export_my_experience(),');
    execute v_src;
  end if;
end;
$$;
