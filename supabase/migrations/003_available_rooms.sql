-- Active room IDs free for the requested half-open interval; no user data.
begin;

create function public.get_available_rooms(p_start timestamptz, p_end timestamptz)
returns table (id text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_active_user() then
    raise exception 'Active authentication required' using errcode = '42501';
  end if;
  if p_start is null or p_end is null or not isfinite(p_start)
     or not isfinite(p_end) or p_end <= p_start then
    raise exception 'Invalid time range' using errcode = '22023';
  end if;
  return query
    select r.id from public.rooms r
    where r.is_active
      and not exists (
        select 1 from public.bookings b
        where b.room_id = r.id and b.status in ('pending', 'approved')
          and b.start_time < p_end and b.end_time > p_start
      )
      and not exists (
        select 1 from public.room_blocks rb
        where rb.room_id = r.id
          and rb.start_time < p_end and rb.end_time > p_start
      );
end;
$$;

revoke all on function public.get_available_rooms(timestamptz, timestamptz) from public, anon, authenticated;
grant execute on function public.get_available_rooms(timestamptz, timestamptz) to authenticated;

commit;
