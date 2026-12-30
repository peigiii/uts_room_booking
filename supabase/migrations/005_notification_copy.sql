-- Run manually in the Supabase SQL Editor. Changes future status notifications.
begin;
create or replace function app_private.notify_booking_status() returns trigger
language plpgsql security definer set search_path = '' as $fn$
declare
  room_name text;
  booking_start timestamp := new.start_time at time zone 'Asia/Kuala_Lumpur';
  booking_end timestamp := new.end_time at time zone 'Asia/Kuala_Lumpur';
begin
  select name into room_name from public.rooms where id = new.room_id;
  insert into public.notifications(user_id, title, body, type)
  values (new.user_id, 'Booking ' || new.status::text,
    coalesce(room_name, 'Room') || ', ' || to_char(booking_start, 'DD Mon HH24:MI') ||
    '-' || to_char(booking_end, 'HH24:MI') || ' has been ' || new.status::text || '.',
    'booking_status');
  return new;
end;
$fn$;
revoke all on function app_private.notify_booking_status() from public, anon, authenticated;
drop trigger if exists notify_booking_status on public.bookings;
create trigger notify_booking_status after update of status on public.bookings
for each row when (old.status is distinct from new.status)
execute function app_private.notify_booking_status();
commit;
