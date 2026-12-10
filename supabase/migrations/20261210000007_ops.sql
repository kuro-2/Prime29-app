-- P2 · Ops tables, storage buckets, updated_at triggers, realtime.

create table public.audit_log (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid references public.restaurants (id) on delete cascade,
  actor_user_id uuid references auth.users (id) on delete set null,
  action text not null,
  entity text not null,
  entity_id uuid,
  before jsonb,
  after jsonb,
  created_at timestamptz not null default now()
);
create index audit_log_restaurant_idx on public.audit_log (restaurant_id, created_at desc);

create table public.notifications_outbox (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete cascade,
  channel public.notification_channel not null,
  template text not null,
  payload jsonb not null default '{}'::jsonb,
  status public.outbox_status not null default 'queued',
  attempts int not null default 0,
  last_error text,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index notifications_outbox_queue_idx on public.notifications_outbox (status, created_at)
  where status = 'queued';

alter table public.audit_log enable row level security;
alter table public.notifications_outbox enable row level security;

create policy audit_log_select on public.audit_log
  for select to authenticated using (public.is_member(restaurant_id, 'manager'));
-- notifications_outbox: service role only (no policies).

-- ---------------------------------------------------------------- storage
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('restaurant-media', 'restaurant-media', true, 5242880,
   array['image/jpeg', 'image/png', 'image/webp']),
  ('rating-photos', 'rating-photos', false, 5242880,
   array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

-- Returns null instead of raising for non-uuid folder names.
create or replace function public.try_uuid(t text)
returns uuid language plpgsql immutable set search_path = ''
as $$
begin
  return t::uuid;
exception when invalid_text_representation then
  return null;
end;
$$;

-- restaurant-media/<restaurant_id>/...: public read; managers upload.
create policy restaurant_media_read on storage.objects
  for select to anon, authenticated using (bucket_id = 'restaurant-media');
create policy restaurant_media_write on storage.objects
  for all to authenticated
  using (bucket_id = 'restaurant-media'
         and public.is_member(public.try_uuid((storage.foldername(name))[1]), 'manager'))
  with check (bucket_id = 'restaurant-media'
              and public.is_member(public.try_uuid((storage.foldername(name))[1]), 'manager'));

-- rating-photos/<user_id>/...: owner uploads and reads.
create policy rating_photos_own on storage.objects
  for all to authenticated
  using (bucket_id = 'rating-photos'
         and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'rating-photos'
              and (storage.foldername(name))[1] = (select auth.uid())::text);

-- ---------------------------------------------------------------- updated_at
do $$
declare t record;
begin
  for t in
    select c.table_name
    from information_schema.columns c
    join information_schema.tables tb
      on tb.table_schema = c.table_schema and tb.table_name = c.table_name
    where c.table_schema = 'public' and c.column_name = 'updated_at'
      and tb.table_type = 'BASE TABLE'
  loop
    execute format(
      'create trigger %1$s_updated_at before update on public.%1$s
         for each row execute function public.set_updated_at()', t.table_name);
  end loop;
end;
$$;

-- ---------------------------------------------------------------- realtime
-- Tracker + order board subscribe to these (RLS applies to realtime too).
alter publication supabase_realtime add table public.orders, public.order_events;
