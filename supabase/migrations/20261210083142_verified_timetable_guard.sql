-- A one-week export is not evidence of a recurring schedule.
begin;
update public.timetable_settings
set valid_from = greatest(valid_from, (metadata->>'week_start')::date),
    valid_to = least(valid_to, (metadata->>'week_end')::date)
where metadata ? 'week_start' and metadata ? 'week_end'
  and greatest(valid_from, (metadata->>'week_start')::date) <= least(valid_to, (metadata->>'week_end')::date);

create or replace function app_private.guard_timetable_settings() returns trigger
language plpgsql set search_path = '' as $fn$
begin
  if new.metadata->>'week_start' is null or new.metadata->>'week_end' is null
    or new.valid_from < (new.metadata->>'week_start')::date
    or new.valid_to > (new.metadata->>'week_end')::date then
    raise exception 'Validity must stay within the exported timetable week' using errcode = '23514';
  end if;
  return new;
end;
$fn$;
revoke all on function app_private.guard_timetable_settings() from public, anon, authenticated;
drop trigger if exists guard_timetable_settings on public.timetable_settings;
create trigger guard_timetable_settings before insert or update on public.timetable_settings
for each row execute function app_private.guard_timetable_settings();

create or replace function public.get_room_busy_slots(p_room_id text,p_from timestamptz,p_to timestamptz)
returns table(start_time timestamptz,end_time timestamptz,source text)
language plpgsql stable security definer set search_path='' as $fn$
begin
 if not public.is_active_user() then raise exception 'Active authentication required' using errcode='42501'; end if;
 if p_room_id is null or p_from is null or p_to is null or not isfinite(p_from) or not isfinite(p_to) or p_to<=p_from then raise exception 'Invalid time range' using errcode='22023'; end if;
 return query
 with raw as (
 select b.start_time a,b.end_time z,'booking'::text src from public.bookings b where b.room_id=p_room_id and b.status in ('pending','approved')
 union all select b.start_time,b.end_time,'block' from public.room_blocks b where b.room_id=p_room_id
 union all select c.start_time,c.end_time,'class' from app_private.class_slots(p_room_id,p_from,p_to) c
 ), clipped as (select greatest(a,p_from) a,least(z,p_to) z,src from raw where a<p_to and z>p_from),
 boundaries as (select a t from clipped union select z from clipped),
 segments as (select t,lead(t) over(order by t) e from boundaries)
 select s.t,s.e,(select c.src from clipped c where c.a<s.e and c.z>s.t order by case c.src when 'class' then 0 when 'block' then 1 else 2 end limit 1)
 from segments s where s.e>s.t and exists(select 1 from clipped c where c.a<s.e and c.z>s.t);
 if not exists(select 1 from public.timetable_settings cfg join public.timetable_rooms r on r.room_id=p_room_id and r.coverage_status='parsed'
   where (p_from at time zone 'Asia/Kuala_Lumpur')::date>=cfg.valid_from
   and ((p_to-interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date<=cfg.valid_to) then
   return query select p_from,p_from,'unknown'::text;
 end if;
end;
$fn$;
revoke all on function public.get_room_busy_slots(text,timestamptz,timestamptz) from public,anon,authenticated;
grant execute on function public.get_room_busy_slots(text,timestamptz,timestamptz) to authenticated;

create or replace function app_private.guard_timetable_coverage() returns trigger
language plpgsql security definer set search_path = '' as $fn$
begin
  if tg_op = 'INSERT' or (new.status in ('pending','approved') and
      (new.status is distinct from old.status or new.room_id is distinct from old.room_id
       or new.start_time is distinct from old.start_time or new.end_time is distinct from old.end_time)) then
    if new.status in ('pending','approved') and not exists (
      select 1 from public.timetable_settings s
      join public.timetable_rooms r on r.room_id = new.room_id and r.coverage_status = 'parsed'
      where (new.start_time at time zone 'Asia/Kuala_Lumpur')::date >= s.valid_from
        and ((new.end_time - interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date <= s.valid_to
        and (new.start_time at time zone 'Asia/Kuala_Lumpur')::date >= (s.metadata->>'week_start')::date
        and ((new.end_time - interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date <= (s.metadata->>'week_end')::date
        and (new.start_time at time zone 'Asia/Kuala_Lumpur')::time >= time '08:00'
        and (new.end_time at time zone 'Asia/Kuala_Lumpur')::time <= time '23:00'
        and (new.start_time at time zone 'Asia/Kuala_Lumpur')::date = ((new.end_time - interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date
    ) then
      raise exception 'Timetable coverage unavailable for this room or date' using errcode = '23514';
    end if;
  end if;
  return new;
end;
$fn$;
revoke all on function app_private.guard_timetable_coverage() from public, anon, authenticated;
drop trigger if exists guard_timetable_coverage on public.bookings;
create trigger guard_timetable_coverage before insert or update on public.bookings
for each row execute function app_private.guard_timetable_coverage();
commit;
