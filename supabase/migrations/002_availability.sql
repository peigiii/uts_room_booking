-- Phase 2b: privacy-safe room availability. Room IDs are text in 001_init.sql.
begin;

create function public.get_room_busy_slots(
  p_room_id text, p_from timestamptz, p_to timestamptz
)
returns table (start_time timestamptz, end_time timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_active_user() then
    raise exception 'Active authentication required' using errcode = '42501';
  end if;
  if p_room_id is null or p_from is null or p_to is null
     or not isfinite(p_from) or not isfinite(p_to) or p_to <= p_from then
    raise exception 'Invalid room or time range' using errcode = '22023';
  end if;
  return query
    select b.start_time, b.end_time
    from public.bookings b
    join public.rooms r on r.id = b.room_id
    where r.id = p_room_id and r.is_active
      and b.status in ('pending', 'approved')
      and b.start_time < p_to and b.end_time > p_from
    union all
    select block.start_time, block.end_time
    from public.room_blocks block
    join public.rooms r on r.id = block.room_id
    where r.id = p_room_id and r.is_active
      and block.start_time < p_to and block.end_time > p_from;
end;
$$;

revoke all on function public.get_room_busy_slots(text, timestamptz, timestamptz) from public, anon, authenticated;
grant execute on function public.get_room_busy_slots(text, timestamptz, timestamptz) to authenticated;

commit;
