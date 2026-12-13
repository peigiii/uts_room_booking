-- Phase 1. Run once in a fresh Supabase project's SQL Editor, then run seed.sql.
-- No credentials are needed. All timestamps are timestamptz; ranges are [start,end).
begin;

create schema if not exists extensions;
create extension if not exists btree_gist with schema extensions;
set local search_path = public, extensions, pg_catalog;
create schema app_private;
revoke all on schema app_private from public, anon, authenticated;
grant usage on schema app_private to authenticated;

create type public.profile_role as enum ('student', 'lecturer', 'admin');
create type public.booking_status as enum ('pending', 'approved', 'rejected', 'cancelled', 'completed');
create type public.report_status as enum ('open', 'in_progress', 'resolved');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  student_staff_id text,
  role public.profile_role not null default 'student',
  phone text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);
create table public.buildings (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (btrim(name) <> ''),
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  check ((lat is null) = (lng is null))
);
create table public.rooms (
  -- Text IDs preserve the six source catalogue IDs R001..R006.
  id text primary key check (btrim(id) <> ''),
  building_id uuid not null references public.buildings(id),
  name text not null check (btrim(name) <> ''),
  type text not null check (btrim(type) <> ''),
  capacity integer not null check (capacity > 0),
  floor text,
  description text,
  image_url text,
  is_active boolean not null default true,
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  check ((lat is null) = (lng is null))
);
create table public.facilities (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (btrim(name) <> '')
);
create table public.room_facilities (
  room_id text not null references public.rooms(id) on delete cascade,
  facility_id uuid not null references public.facilities(id) on delete cascade,
  primary key (room_id, facility_id)
);
create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id),
  room_id text not null references public.rooms(id),
  start_time timestamptz not null,
  end_time timestamptz not null,
  purpose text not null check (btrim(purpose) <> ''),
  attendees integer not null check (attendees > 0),
  status public.booking_status not null default 'pending',
  admin_note text,
  qr_token uuid not null unique default gen_random_uuid(),
  created_at timestamptz not null default now(),
  check (isfinite(start_time) and isfinite(end_time) and end_time > start_time),
  constraint bookings_no_overlap exclude using gist (
    room_id with =, tstzrange(start_time, end_time, '[)') with &&
  ) where (status in ('pending', 'approved'))
);
create table public.booking_documents (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete cascade,
  file_path text not null unique,
  file_name text not null check (btrim(file_name) <> ''),
  size bigint not null check (size > 0 and size <= 20971520),
  check (lower(file_name) ~ '\.(pdf|doc|docx)$')
);
create table public.check_ins (
  booking_id uuid primary key references public.bookings(id) on delete cascade,
  checked_in_at timestamptz not null default now(),
  checked_out_at timestamptz,
  check (checked_out_at is null or checked_out_at >= checked_in_at)
);
create table public.room_blocks (
  room_id text not null references public.rooms(id) on delete cascade,
  start_time timestamptz not null,
  end_time timestamptz not null,
  reason text not null check (btrim(reason) <> ''),
  primary key (room_id, start_time, end_time),
  check (isfinite(start_time) and isfinite(end_time) and end_time > start_time)
);
create table public.room_reports (
  id uuid primary key default gen_random_uuid(),
  room_id text not null references public.rooms(id),
  user_id uuid not null references public.profiles(id),
  description text not null check (btrim(description) <> ''),
  image_path text,
  status public.report_status not null default 'open',
  created_at timestamptz not null default now()
);
create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  type text not null,
  created_at timestamptz not null default now()
);
create table public.booking_rules (
  key text primary key check (btrim(key) <> ''),
  value jsonb not null,
  check (case when key in ('max_hours_per_booking', 'max_days_ahead', 'max_active_bookings')
    then case when jsonb_typeof(value) = 'number'
      then (value #>> '{}')::numeric > 0 and
        (key = 'max_hours_per_booking' or (value #>> '{}')::numeric = trunc((value #>> '{}')::numeric))
      else false end
    else true end)
);

create index rooms_building_idx on public.rooms(building_id);
create index room_facilities_facility_idx on public.room_facilities(facility_id);
create index bookings_user_status_idx on public.bookings(user_id, status, end_time);
create index room_reports_user_idx on public.room_reports(user_id);
create index room_reports_room_idx on public.room_reports(room_id);
create index notifications_user_created_idx on public.notifications(user_id, created_at desc);
create index booking_documents_booking_idx on public.booking_documents(booking_id);

-- Fixed search paths and schema-qualified references prevent object substitution.
-- Profile access in these functions bypasses RLS, avoiding recursive policies.
create function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
    where id = (select auth.uid()) and role = 'admin' and is_active);
$$;
create function public.is_active_user() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
    where id = (select auth.uid()) and is_active);
$$;

create function app_private.handle_signup() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, full_name, student_staff_id, role, phone)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'student_staff_id',
    case when new.raw_user_meta_data ->> 'role' = 'lecturer'
      then 'lecturer'::public.profile_role else 'student'::public.profile_role end,
    new.raw_user_meta_data ->> 'phone');
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
for each row execute function app_private.handle_signup();

create function app_private.guard_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  -- Direct SQL Editor administration has no JWT; RLS still blocks API guests.
  if auth.uid() is not null and not public.is_admin() then
    if new.id is distinct from old.id or new.role is distinct from old.role
      or new.is_active is distinct from old.is_active
      or new.created_at is distinct from old.created_at then
      raise exception 'Only admins may change profile role, activation or identity' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
create trigger guard_profile before update on public.profiles
for each row execute function app_private.guard_profile();

create function app_private.guard_booking() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  room_record public.rooms%rowtype;
  hours_limit numeric;
  days_limit numeric;
  active_limit numeric;
  validate_request boolean;
begin
  if auth.uid() is not null and not public.is_admin() then
    if tg_op = 'INSERT' then
      if new.user_id is distinct from auth.uid() or new.status <> 'pending' or new.admin_note is not null then
        raise exception 'Users may create only their own pending bookings' using errcode = '42501';
      end if;
      new.created_at := now();
      new.qr_token := gen_random_uuid();
    else
      if old.user_id is distinct from auth.uid()
        or old.status not in ('pending', 'approved') or old.start_time <= statement_timestamp()
        or new.status <> 'cancelled'
        or (to_jsonb(new) - 'status') is distinct from (to_jsonb(old) - 'status') then
        raise exception 'Users may only cancel their own future pending/approved bookings' using errcode = '42501';
      end if;
    end if;
  end if;
  if tg_op = 'UPDATE' and (new.id is distinct from old.id or new.qr_token is distinct from old.qr_token
      or new.created_at is distinct from old.created_at) then
    raise exception 'Booking identity, QR token and creation time are immutable';
  end if;

  -- Lock the owner first: concurrent inserts cannot exceed the per-user limit.
  perform 1 from public.profiles where id = new.user_id for update;
  -- Both bookings and maintenance changes lock the same parent room. Under
  -- Supabase's READ COMMITTED isolation the following queries see the lock winner.
  -- Lock old/new rooms in a stable order when an admin moves a booking.
  if tg_op = 'UPDATE' then
    perform 1 from public.rooms where id in (old.room_id, new.room_id) order by id for update;
  else
    perform 1 from public.rooms where id = new.room_id for update;
  end if;
  select * into room_record from public.rooms where id = new.room_id;
  if new.status in ('pending', 'approved') then
    if exists (select 1 from public.room_blocks b where b.room_id = new.room_id
      and tstzrange(b.start_time, b.end_time, '[)') && tstzrange(new.start_time, new.end_time, '[)')) then
      raise exception 'Booking overlaps a maintenance block' using errcode = '23P01';
    end if;
  end if;
  validate_request := tg_op = 'INSERT';
  if tg_op = 'UPDATE' then
    validate_request := new.user_id is distinct from old.user_id or new.room_id is distinct from old.room_id
      or new.start_time is distinct from old.start_time or new.end_time is distinct from old.end_time
      or new.attendees is distinct from old.attendees
      or (old.status not in ('pending', 'approved') and new.status in ('pending', 'approved'));
  end if;
  if validate_request and new.status in ('pending', 'approved') then
    if not room_record.is_active or not exists
      (select 1 from public.profiles where id = new.user_id and is_active) then
      raise exception 'Room and booking owner must be active';
    end if;
    if new.attendees > room_record.capacity then raise exception 'Attendees exceed room capacity'; end if;
    select (value #>> '{}')::numeric into hours_limit from public.booking_rules where key = 'max_hours_per_booking';
    select (value #>> '{}')::numeric into days_limit from public.booking_rules where key = 'max_days_ahead';
    select (value #>> '{}')::numeric into active_limit from public.booking_rules where key = 'max_active_bookings';
    if hours_limit is null or days_limit is null or active_limit is null then
      raise exception 'Booking rules are missing; run seed.sql first';
    end if;
    if new.start_time <= statement_timestamp()
      or new.start_time > statement_timestamp() + days_limit * interval '1 day'
      or new.end_time - new.start_time > hours_limit * interval '1 hour' then
      raise exception 'Booking must be in the future and within the configured duration/advance limits';
    end if;
    if (select count(*) from public.bookings where user_id = new.user_id and id <> new.id
      and status in ('pending', 'approved') and end_time > statement_timestamp()) >= active_limit then
      raise exception 'Maximum active bookings reached';
    end if;
  end if;
  return new;
end;
$$;
create trigger guard_booking before insert or update on public.bookings
for each row execute function app_private.guard_booking();

create function app_private.guard_room_block() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    perform 1 from public.rooms where id in (old.room_id, new.room_id) order by id for update;
  else
    perform 1 from public.rooms where id = new.room_id for update;
  end if;
  if exists (select 1 from public.bookings b where b.room_id = new.room_id
    and b.status in ('pending', 'approved')
    and tstzrange(b.start_time, b.end_time, '[)') && tstzrange(new.start_time, new.end_time, '[)')) then
    raise exception 'Maintenance overlaps a pending/approved booking; resolve the booking first' using errcode = '23P01';
  end if;
  return new;
end;
$$;
create trigger guard_room_block before insert or update on public.room_blocks
for each row execute function app_private.guard_room_block();

create function app_private.notify_booking_status() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications(user_id, title, body, type)
  values (new.user_id, 'Booking ' || new.status::text,
    'Booking ' || new.id::text || ' for ' || new.room_id || ' is now ' || new.status::text || '.',
    'booking_status');
  return new;
end;
$$;
create trigger notify_booking_status after update of status on public.bookings
for each row when (old.status is distinct from new.status)
execute function app_private.notify_booking_status();

create function app_private.guard_report() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    if tg_op = 'INSERT' then
      if new.user_id is distinct from auth.uid() or new.status <> 'open' then
        raise exception 'Users may insert only their own open reports' using errcode = '42501';
      end if;
      new.created_at := now();
    elsif old.status <> 'open' or
      (to_jsonb(new) - 'description') is distinct from (to_jsonb(old) - 'description') then
      raise exception 'Users may edit only the description of an open report' using errcode = '42501';
    end if;
  end if;
  if new.image_path is not null and (split_part(new.image_path, '/', 1) <> new.user_id::text
      or split_part(new.image_path, '/', 2) <> new.id::text
      or new.image_path !~ '^[^/]+/[^/]+/[^/]+$') then
    raise exception 'Report image path must be <user_id>/<report_id>/<filename>';
  end if;
  return new;
end;
$$;
create trigger guard_report before insert or update on public.room_reports
for each row execute function app_private.guard_report();

create function app_private.guard_notification() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and not public.is_admin()
    and (to_jsonb(new) - 'is_read') is distinct from (to_jsonb(old) - 'is_read') then
    raise exception 'Users may change only notification is_read' using errcode = '42501';
  end if;
  return new;
end;
$$;
create trigger guard_notification before update on public.notifications
for each row execute function app_private.guard_notification();

create function app_private.guard_check_in() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    if not exists (select 1 from public.bookings where id = new.booking_id
      and user_id = auth.uid() and status = 'approved') then
      raise exception 'Check-in/out requires your approved booking' using errcode = '42501';
    end if;
    if tg_op = 'INSERT' then
      new.checked_in_at := statement_timestamp();
      new.checked_out_at := null;
    else
      if new.booking_id is distinct from old.booking_id or new.checked_in_at is distinct from old.checked_in_at
        or old.checked_out_at is not null or new.checked_out_at is null then
        raise exception 'Only a first checkout is allowed' using errcode = '42501';
      end if;
      new.checked_out_at := statement_timestamp();
    end if;
  end if;
  return new;
end;
$$;
create trigger guard_check_in before insert or update on public.check_ins
for each row execute function app_private.guard_check_in();

-- Storage paths: <owner UUID>/<booking UUID>/<filename>. Locking the booking
-- serializes uploads so the three-object limit also holds for concurrent uploads.
create function app_private.can_upload_booking_document(object_name text) returns boolean
language plpgsql volatile security definer set search_path = '' as $$
declare parent_booking public.bookings%rowtype;
begin
  if not public.is_active_user()
    or lower(object_name) !~ '^[^/]+/[^/]+/[^/]+\.(pdf|doc|docx)$' then return false; end if;
  select * into parent_booking from public.bookings
    where id::text = split_part(object_name, '/', 2) for update;
  if not found or split_part(object_name, '/', 1) <> parent_booking.user_id::text
    or not (parent_booking.user_id = auth.uid() or public.is_admin()) then return false; end if;
  return (select count(*) < 3 from storage.objects where bucket_id = 'booking-documents'
    and split_part(name, '/', 1) = parent_booking.user_id::text
    and split_part(name, '/', 2) = parent_booking.id::text);
end;
$$;
create function app_private.guard_document() returns trigger
language plpgsql security definer set search_path = '' as $$
declare owner_id uuid;
begin
  select user_id into owner_id from public.bookings where id = new.booking_id for update;
  if new.file_path !~ '^[^/]+/[^/]+/[^/]+$'
    or split_part(new.file_path, '/', 1) <> owner_id::text
    or split_part(new.file_path, '/', 2) <> new.booking_id::text
    or lower(new.file_path) !~ '\.(pdf|doc|docx)$' then
    raise exception 'Document path must be <user_id>/<booking_id>/<filename.pdf|doc|docx>';
  end if;
  if (select count(*) from public.booking_documents where booking_id = new.booking_id and id <> new.id) >= 3 then
    raise exception 'Maximum three documents per booking';
  end if;
  if not exists (select 1 from storage.objects where bucket_id = 'booking-documents' and name = new.file_path
    and (metadata ->> 'size')::bigint = new.size) then
    raise exception 'Upload the document first; metadata size must match the stored object';
  end if;
  return new;
end;
$$;
create trigger guard_document before insert or update on public.booking_documents
for each row execute function app_private.guard_document();

-- Enable RLS explicitly on every application table. No anonymous table access.
alter table public.profiles enable row level security;
alter table public.buildings enable row level security;
alter table public.rooms enable row level security;
alter table public.facilities enable row level security;
alter table public.room_facilities enable row level security;
alter table public.bookings enable row level security;
alter table public.booking_documents enable row level security;
alter table public.check_ins enable row level security;
alter table public.room_blocks enable row level security;
alter table public.room_reports enable row level security;
alter table public.notifications enable row level security;
alter table public.booking_rules enable row level security;

revoke all on public.profiles, public.buildings, public.rooms, public.facilities, public.room_facilities,
  public.bookings, public.booking_documents, public.check_ins, public.room_blocks, public.room_reports,
  public.notifications, public.booking_rules from anon, authenticated;
grant select, insert, update, delete on public.profiles, public.buildings, public.rooms, public.facilities,
  public.room_facilities, public.bookings, public.booking_documents, public.check_ins, public.room_blocks,
  public.room_reports, public.notifications, public.booking_rules to authenticated;
grant all on public.profiles, public.buildings, public.rooms, public.facilities, public.room_facilities,
  public.bookings, public.booking_documents, public.check_ins, public.room_blocks, public.room_reports,
  public.notifications, public.booking_rules to service_role;

create policy profiles_read on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select public.is_admin()));
create policy profiles_update on public.profiles for update to authenticated
  using ((id = (select auth.uid()) and (select public.is_active_user())) or (select public.is_admin()))
  with check ((id = (select auth.uid()) and (select public.is_active_user())) or (select public.is_admin()));
-- Profile inserts belong exclusively to the signup trigger; no client deletion.

create policy buildings_read on public.buildings for select to authenticated using ((select public.is_active_user()));
create policy buildings_admin on public.buildings for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy rooms_read on public.rooms for select to authenticated using ((select public.is_active_user()));
create policy rooms_admin on public.rooms for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy facilities_read on public.facilities for select to authenticated using ((select public.is_active_user()));
create policy facilities_admin on public.facilities for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy room_facilities_read on public.room_facilities for select to authenticated using ((select public.is_active_user()));
create policy room_facilities_admin on public.room_facilities for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy blocks_read on public.room_blocks for select to authenticated using ((select public.is_active_user()));
create policy blocks_admin on public.room_blocks for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy rules_read on public.booking_rules for select to authenticated using ((select public.is_active_user()));
create policy rules_admin on public.booking_rules for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));

create policy bookings_read on public.bookings for select to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy bookings_insert on public.bookings for insert to authenticated
  with check ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy bookings_update on public.bookings for update to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())))
  with check ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
-- Preserve booking history: cancel instead of deleting, including for admins.

create policy documents_read on public.booking_documents for select to authenticated
  using ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
create policy documents_insert on public.booking_documents for insert to authenticated
  with check ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
create policy documents_delete on public.booking_documents for delete to authenticated
  using ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
-- Replace an attachment by deleting metadata/object, then uploading again.

create policy check_ins_read on public.check_ins for select to authenticated
  using ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
create policy check_ins_insert on public.check_ins for insert to authenticated
  with check ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
create policy check_ins_update on public.check_ins for update to authenticated
  using ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))))
  with check ((select public.is_active_user()) and exists (select 1 from public.bookings b
    where b.id = booking_id and (b.user_id = (select auth.uid()) or (select public.is_admin()))));

create policy reports_read on public.room_reports for select to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy reports_insert on public.room_reports for insert to authenticated
  with check ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy reports_update on public.room_reports for update to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())))
  with check ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));

create policy notifications_read on public.notifications for select to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy notifications_update on public.notifications for update to authenticated
  using ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())))
  with check ((select public.is_active_user()) and (user_id = (select auth.uid()) or (select public.is_admin())));
create policy notifications_admin_insert on public.notifications for insert to authenticated with check ((select public.is_admin()));

-- Trigger functions are not callable through the API. Only policy helpers are
-- executable by authenticated users; no SECURITY DEFINER function is public.
revoke all on function public.is_admin(), public.is_active_user() from public, anon, authenticated;
grant execute on function public.is_admin(), public.is_active_user() to authenticated;
revoke all on all functions in schema app_private from public, anon, authenticated;
grant execute on function app_private.can_upload_booking_document(text) to authenticated;

-- Supabase already owns storage.objects and enables its RLS. Do not alter that
-- managed table's ownership or triggers. Bucket restrictions are enforced by
-- the Storage API; metadata constraints above provide a second check.
insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values
  ('booking-documents', 'booking-documents', false, 20971520,
    array['application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document']),
  ('room-images', 'room-images', true, null, array['image/*']),
  ('report-images', 'report-images', false, null, array['image/*']);

create policy booking_objects_read on storage.objects for select to authenticated
using (bucket_id = 'booking-documents' and (select public.is_active_user()) and exists (
  select 1 from public.bookings b where b.id::text = split_part(name, '/', 2)
    and b.user_id::text = split_part(name, '/', 1)
    and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
create policy booking_objects_insert on storage.objects for insert to authenticated
with check (bucket_id = 'booking-documents' and app_private.can_upload_booking_document(name));
create policy booking_objects_delete on storage.objects for delete to authenticated
using (bucket_id = 'booking-documents' and (select public.is_active_user()) and exists (
  select 1 from public.bookings b where b.id::text = split_part(name, '/', 2)
    and b.user_id::text = split_part(name, '/', 1)
    and (b.user_id = (select auth.uid()) or (select public.is_admin()))));
-- No UPDATE policy: upserts/renames cannot bypass the path/count validation.

create policy room_images_read on storage.objects for select to anon, authenticated
using (bucket_id = 'room-images');
create policy room_images_insert on storage.objects for insert to authenticated
with check (bucket_id = 'room-images' and (select public.is_admin()));
create policy room_images_update on storage.objects for update to authenticated
using (bucket_id = 'room-images' and (select public.is_admin()))
with check (bucket_id = 'room-images' and (select public.is_admin()));
create policy room_images_delete on storage.objects for delete to authenticated
using (bucket_id = 'room-images' and (select public.is_admin()));

create policy report_images_read on storage.objects for select to authenticated
using (bucket_id = 'report-images' and (select public.is_active_user())
  and (split_part(name, '/', 1) = (select auth.uid())::text or (select public.is_admin())));
create policy report_images_insert on storage.objects for insert to authenticated
with check (bucket_id = 'report-images' and (select public.is_active_user())
  and name ~ '^[^/]+/[^/]+/[^/]+$' and split_part(name, '/', 1) = (select auth.uid())::text);
-- Report images are immutable to owners; this matches description-only edits.

commit;

-- Phase 1 clean-start catalogue. Safe to run again: no duplicate seed rows.
-- Exactly the six sample rooms and their facilities from room_model.dart.
begin;

-- TODO(user): supply verified building coordinates. NULL means unknown, never 0,0.
insert into public.buildings(id, name, lat, lng) values
  ('10000000-0000-4000-8000-000000000001', 'Academic Block A', null, null),
  ('10000000-0000-4000-8000-000000000002', 'Academic Block B', null, null),
  ('10000000-0000-4000-8000-000000000003', 'Administration Block', null, null),
  ('10000000-0000-4000-8000-000000000004', 'Library', null, null),
  ('10000000-0000-4000-8000-000000000005', 'Academic Block C', null, null)
on conflict do nothing;

-- TODO(user): room coordinates, floors, descriptions and images are unknown.
-- R003 originally had isAvailable=false. Keep is_active=true: availability is
-- computed from pending/approved bookings and room_blocks, not a static flag.
insert into public.rooms(id, building_id, name, type, capacity, is_active) values
  ('R001', '10000000-0000-4000-8000-000000000001', 'Lecture Hall A', 'Lecture Hall', 100, true),
  ('R002', '10000000-0000-4000-8000-000000000002', 'Computer Lab 1', 'Computer Lab', 40, true),
  ('R003', '10000000-0000-4000-8000-000000000003', 'Meeting Room A', 'Meeting Room', 12, true),
  ('R004', '10000000-0000-4000-8000-000000000004', 'Study Room 1', 'Study Room', 8, true),
  ('R005', '10000000-0000-4000-8000-000000000005', 'Seminar Room A', 'Seminar Room', 60, true),
  ('R006', '10000000-0000-4000-8000-000000000001', 'Classroom A101', 'Classroom', 35, true)
on conflict do nothing;

insert into public.facilities(name) values
  ('Projector'), ('Air Conditioning'), ('Microphone'), ('Computers'), ('Wi-Fi'),
  ('Display Screen'), ('Whiteboard'), ('Power Outlets')
on conflict do nothing;

insert into public.room_facilities(room_id, facility_id)
select source.room_id, f.id from (values
  ('R001', 'Projector'), ('R001', 'Air Conditioning'), ('R001', 'Microphone'),
  ('R002', 'Computers'), ('R002', 'Projector'), ('R002', 'Wi-Fi'),
  ('R003', 'Display Screen'), ('R003', 'Wi-Fi'), ('R003', 'Whiteboard'),
  ('R004', 'Wi-Fi'), ('R004', 'Whiteboard'), ('R004', 'Power Outlets'),
  ('R005', 'Projector'), ('R005', 'Microphone'), ('R005', 'Air Conditioning'),
  ('R006', 'Projector'), ('R006', 'Whiteboard'), ('R006', 'Air Conditioning')
) as source(room_id, facility_name)
join public.facilities f on f.name = source.facility_name
on conflict do nothing;

insert into public.booking_rules(key, value) values
  ('max_hours_per_booking', '3'::jsonb),
  ('max_days_ahead', '30'::jsonb),
  ('max_active_bookings', '3'::jsonb)
on conflict do nothing;

-- No users, bookings or historic device records are migrated or fabricated.
commit;

-- Explicit Data API grants. The migration already grants authenticated CRUD on all application tables.
grant usage on schema public to anon, authenticated;
grant select on public.rooms, public.buildings, public.facilities, public.room_facilities to anon, authenticated;

-- Final verification: room count and RLS status for every public table.
select (select count(*) from public.rooms) as room_count;
select schemaname, tablename, rowsecurity
from pg_catalog.pg_tables
where schemaname = 'public'
order by tablename;