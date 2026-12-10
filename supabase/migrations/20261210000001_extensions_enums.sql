-- P2 · Extensions, enums and shared helpers.
-- Money is always integer cents. Timestamps are timestamptz.

create extension if not exists postgis with schema extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists citext with schema extensions;
create extension if not exists pg_cron;

-- ---------------------------------------------------------------- enums
create type public.restaurant_status as enum ('draft', 'pending', 'live', 'suspended');
create type public.open_override as enum ('auto', 'paused', 'closed');
create type public.fulfillment_mode as enum ('delivery', 'pickup', 'curbside');
create type public.delivery_provider as enum ('in_house', 'doordash', 'uber');
create type public.fee_type as enum ('service', 'small_order', 'packaging');
create type public.fee_mode as enum ('flat', 'percent', 'percent_capped');
create type public.member_role as enum ('staff', 'manager', 'owner');
create type public.modifier_selection as enum ('single', 'multi');
create type public.dropoff_type as enum ('leave_at_door', 'hand_to_me', 'meet_outside');
create type public.device_platform as enum ('ios', 'android', 'web');
create type public.app_kind as enum ('customer', 'merchant');

-- PRD §7 state machine.
create type public.order_status as enum (
  'pending_payment',
  'payment_failed',
  'placed',
  'accepted',
  'preparing',
  'ready',
  'out_for_delivery',
  'picked_up',
  'delivered',
  'rejected',
  'cancelled',
  'cancelled_by_store',
  'refunded'
);
create type public.payment_status as enum (
  'requires_payment', 'authorized', 'succeeded', 'failed',
  'partially_refunded', 'refunded', 'pay_at_store'
);
create type public.actor_role as enum ('customer', 'staff', 'manager', 'owner', 'system', 'driver');
create type public.ticket_status as enum ('open', 'resolved', 'closed');

create type public.promotion_type as enum (
  'percent_off', 'amount_off', 'free_item', 'bogo', 'free_delivery'
);
create type public.reward_type as enum ('free_item', 'amount_off', 'percent_off', 'free_delivery');
create type public.expiry_policy as enum ('inactivity', 'rolling');
-- PRD §6: every loyalty change is one of these ledger entries.
create type public.ledger_type as enum (
  'earn_pending', 'earn_confirm', 'earn_void',
  'redeem_reserve', 'redeem_capture', 'redeem_release',
  'expire', 'adjust', 'bonus', 'referral', 'birthday'
);
create type public.ledger_status as enum ('pending', 'available', 'reserved', 'void');
create type public.notification_channel as enum ('push', 'email', 'sms');
create type public.outbox_status as enum ('queued', 'sent', 'failed', 'skipped');

-- ---------------------------------------------------------------- helpers
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- Fills `location` from lat/lng so clients only send numbers.
create or replace function public.sync_point_from_lat_lng()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.lat is not null and new.lng is not null then
    new.location := extensions.st_setsrid(
      extensions.st_makepoint(new.lng, new.lat), 4326
    )::extensions.geography;
  else
    new.location := null;
  end if;
  return new;
end;
$$;

-- Readable order codes without 0/O/1/I ("#A7K2").
create or replace function public.generate_short_code(len int default 4)
returns text
language plpgsql
volatile
set search_path = ''
as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  code text := '';
begin
  for i in 1..len loop
    code := code || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
  end loop;
  return code;
end;
$$;
