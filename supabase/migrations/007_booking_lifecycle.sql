-- Apply after the existing schema through migration 006. Run in the SQL Editor.
begin;

alter table public.notifications add column if not exists booking_id uuid
  references public.bookings(id) on delete set null;
create index if not exists notifications_booking_idx on public.notifications(booking_id)
  where booking_id is not null;

create or replace function app_private.guard_notification_booking() returns trigger
language plpgsql security definer set search_path = '' as $fn$
begin
  if new.booking_id is not null and not exists (
    select 1 from public.bookings b where b.id = new.booking_id and b.user_id = new.user_id
  ) then
    raise exception 'Notification must reference its recipient''s booking' using errcode = '23514';
  end if;
  return new;
end;
$fn$;
revoke all on function app_private.guard_notification_booking() from public, anon, authenticated;
drop trigger if exists guard_notification_booking on public.notifications;
create trigger guard_notification_booking before insert or update of booking_id, user_id on public.notifications
for each row execute function app_private.guard_notification_booking();

create or replace function app_private.notify_booking_status() returns trigger
language plpgsql security definer set search_path = '' as $fn$
declare
  room_name text;
  booking_start timestamp := new.start_time at time zone 'Asia/Kuala_Lumpur';
  booking_end timestamp := new.end_time at time zone 'Asia/Kuala_Lumpur';
begin
  select name into room_name from public.rooms where id = new.room_id;
  insert into public.notifications(user_id, title, body, type, booking_id)
  values (new.user_id, 'Booking ' || new.status::text,
    coalesce(room_name, 'Room') || ', ' || to_char(booking_start, 'DD Mon HH24:MI') ||
    '-' || to_char(booking_end, 'HH24:MI') || ' has been ' || new.status::text || '.',
    'booking_status', new.id);
  return new;
end;
$fn$;
revoke all on function app_private.notify_booking_status() from public, anon, authenticated;
drop trigger if exists notify_booking_status on public.bookings;
create trigger notify_booking_status after update of status on public.bookings
for each row when (old.status is distinct from new.status)
execute function app_private.notify_booking_status();

-- Keep the same app time windows authoritative when writing through REST.
-- Lock the booking so a concurrent status change cannot invalidate the check.
create or replace function app_private.guard_check_in() returns trigger
language plpgsql security definer set search_path = '' as $fn$
declare
  booking public.bookings%rowtype;
  checked_at timestamptz := statement_timestamp();
begin
  if auth.uid() is not null and not public.is_admin() then
    select * into booking from public.bookings b where b.id = new.booking_id for update;
    if not found or booking.user_id is distinct from auth.uid() or booking.status <> 'approved' then
      raise exception 'Check-in/out requires your approved booking' using errcode = '42501';
    end if;
    if tg_op = 'INSERT' then
      if checked_at < booking.start_time - interval '30 minutes' or checked_at > booking.end_time then
        raise exception 'Check-in is available from 30 minutes before the booking until it ends' using errcode = '23514';
      end if;
      new.checked_in_at := checked_at;
      new.checked_out_at := null;
    else
      if new.booking_id is distinct from old.booking_id or new.checked_in_at is distinct from old.checked_in_at
        or old.checked_out_at is not null or new.checked_out_at is null then
        raise exception 'Only a first checkout is allowed' using errcode = '42501';
      end if;
      if checked_at < old.checked_in_at or checked_at > booking.end_time + interval '30 minutes' then
        raise exception 'Checkout is available until 30 minutes after the booking ends' using errcode = '23514';
      end if;
      new.checked_out_at := checked_at;
    end if;
  end if;
  return new;
end;
$fn$;
revoke all on function app_private.guard_check_in() from public, anon, authenticated;

do $fn$
declare
  table_name text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach table_name in array array['bookings', 'notifications', 'check_ins'] loop
      if not exists (select 1 from pg_publication_tables
        where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = table_name) then
        execute format('alter publication supabase_realtime add table public.%I', table_name);
      end if;
    end loop;
  end if;
end;
$fn$;

notify pgrst, 'reload schema';
commit;
