begin;

-- Room IDs are text in this project's schema.
create function public.rooms_busy_today(room_ids text[])
returns table (room_id text, start_minute integer, end_minute integer)
language plpgsql stable security definer set search_path = '' as $$
declare
  campus_day date := (current_timestamp at time zone 'Asia/Kuala_Lumpur')::date;
  day_start timestamptz := campus_day::timestamp at time zone 'Asia/Kuala_Lumpur';
  day_end timestamptz := (campus_day + 1)::timestamp at time zone 'Asia/Kuala_Lumpur';
begin
  if not public.is_active_user() then
    raise exception 'Active authentication required' using errcode = '42501';
  end if;
  if room_ids is null then
    raise exception 'Room IDs required' using errcode = '22023';
  end if;
  return query
    select ranges.room_id,
      floor(extract(epoch from (greatest(ranges.start_time, day_start) - day_start)) / 60)::integer,
      ceil(extract(epoch from (least(ranges.end_time, day_end) - day_start)) / 60)::integer
    from (
      select b.room_id, b.start_time, b.end_time
      from public.bookings b
      join public.rooms r on r.id = b.room_id
      where r.is_active and r.id = any(room_ids)
        and b.status in ('pending', 'approved')
        and b.start_time < day_end and b.end_time > day_start
      union all
      select rb.room_id, rb.start_time, rb.end_time
      from public.room_blocks rb
      join public.rooms r on r.id = rb.room_id
      where r.is_active and r.id = any(room_ids)
        and rb.start_time < day_end and rb.end_time > day_start
    ) ranges
    order by ranges.room_id, ranges.start_time;
end;
$$;

revoke all on function public.rooms_busy_today(text[]) from public, anon, authenticated;
grant execute on function public.rooms_busy_today(text[]) to authenticated;

commit;
