-- Published semester weekday template, explicitly distinguished from a dated snapshot.
-- No class rows or bookings are replaced. Projection ends at the current 30-day horizon.
begin;

create or replace function app_private.guard_timetable_settings() returns trigger
language plpgsql set search_path='' as $fn$
begin
 if new.metadata->>'coverage_mode' = 'semester_weekly_projection' then
   if new.metadata->>'projection_from' is null or new.metadata->>'projection_to' is null
     or new.metadata->>'teaching_from' is null or new.metadata->>'teaching_to' is null
     or new.metadata->>'source_verified_on' is null
     or new.valid_from < (new.metadata->>'projection_from')::date
     or new.valid_to > (new.metadata->>'projection_to')::date
     or new.valid_from < (new.metadata->>'teaching_from')::date
     or new.valid_to > (new.metadata->>'teaching_to')::date
     or jsonb_typeof(new.metadata->'excluded_dates') is distinct from 'array' then
     raise exception 'Projection must stay within its documented teaching and projection ranges' using errcode='23514';
   end if;
 else
   if new.metadata->>'week_start' is null or new.metadata->>'week_end' is null
     or new.valid_from < (new.metadata->>'week_start')::date
     or new.valid_to > (new.metadata->>'week_end')::date then
     raise exception 'Validity must stay within the exported timetable week' using errcode='23514';
   end if;
 end if;
 return new;
end;
$fn$;
revoke all on function app_private.guard_timetable_settings() from public,anon,authenticated;

create or replace function app_private.timetable_covers(p_room text,p_from timestamptz,p_to timestamptz)
returns boolean language sql stable security definer set search_path='' as $fn$
 select exists (
   select 1 from public.timetable_settings cfg
   join public.timetable_rooms r on r.room_id=p_room and r.coverage_status='parsed'
   where (p_from at time zone 'Asia/Kuala_Lumpur')::date >= cfg.valid_from
   and ((p_to-interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date <= cfg.valid_to
   and (p_from at time zone 'Asia/Kuala_Lumpur')::date = ((p_to-interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date
   and not (coalesce(cfg.metadata->'excluded_dates','[]'::jsonb) ? ((p_from at time zone 'Asia/Kuala_Lumpur')::date)::text)
 );
$fn$;
revoke all on function app_private.timetable_covers(text,timestamptz,timestamptz) from public,anon,authenticated;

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
 if not app_private.timetable_covers(p_room_id,p_from,p_to) then
   return query select p_from,p_from,'unknown'::text;
 end if;
end;
$fn$;
revoke all on function public.get_room_busy_slots(text,timestamptz,timestamptz) from public,anon;
grant execute on function public.get_room_busy_slots(text,timestamptz,timestamptz) to authenticated;

create or replace function app_private.guard_timetable_coverage() returns trigger
language plpgsql security definer set search_path='' as $fn$
begin
 if tg_op='INSERT' or (new.status in ('pending','approved') and
   (new.status is distinct from old.status or new.room_id is distinct from old.room_id
     or new.start_time is distinct from old.start_time or new.end_time is distinct from old.end_time)) then
   if new.status in ('pending','approved') and (
     not app_private.timetable_covers(new.room_id,new.start_time,new.end_time)
     or (new.start_time at time zone 'Asia/Kuala_Lumpur')::time < time '08:00'
     or (new.end_time at time zone 'Asia/Kuala_Lumpur')::time > time '23:00'
     or (new.start_time at time zone 'Asia/Kuala_Lumpur')::date <> (new.end_time at time zone 'Asia/Kuala_Lumpur')::date
   ) then
     raise exception 'Timetable coverage unavailable for this room or date' using errcode='23514';
   end if;
 end if;
 return new;
end;
$fn$;
revoke all on function app_private.guard_timetable_coverage() from public,anon,authenticated;

-- The verified metadata JSON and atomic assertions are appended by the import preparation.

update public.timetable_settings set valid_from=date '2026-12-07', valid_to=date '2027-01-12', metadata=metadata || '{"coverage_mode": "semester_weekly_projection", "projection_from": "2026-12-07", "projection_to": "2027-01-12", "teaching_from": "2026-12-07", "teaching_to": "2027-01-24", "excluded_dates": ["2026-12-25", "2027-01-01"], "source_verified_on": "2026-12-13", "verified_rooms": 33, "verified_weekly_records": 619, "verified_content_md5": "d6fff56d1511baa83b8f55d311100e4a", "projected_occurrences": 2496, "room_source": "https://uts.timetablehub.com/local/sis/public/timetable/room.php", "procedure_source": "https://cqa.uts.edu.my/wp-content/uploads/2024/08/Time-Tabling-Guidelines-UTS-AAR-P11-TTG-Rev-00.pdf", "calendar_source": "https://uts.edu.my/storage/2025/12/Undergraduate-Academic-Calendar-2026-2027.pdf", "calendar_access": "Official document search-index extract; direct PDF retrieval unavailable (HTTP 403).", "limitation": "Weekday expansion of published semester master timetable, not independently verified sessions for every future date. Exceptions, other semesters and last-minute changes may differ. Requests require admin approval.", "last_verified_on": "2026-12-13"}'::jsonb where id=true;

do $verify$
declare room text := 'DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR';
 actor uuid; digest text;
begin
 select md5(string_agg(line,E'\n' order by line collate "C")) into digest from
 (select room_id||'|'||day_of_week||'|'||start_minute||'|'||end_minute||'|'||coalesce(course_code,'')||'|'||coalesce(group_code,'') as line from public.timetable_schedules) s;
 if digest <> 'd6fff56d1511baa83b8f55d311100e4a' then raise exception 'Source verification hash differs; re-check before projecting'; end if;
 if not app_private.timetable_covers(room,'2026-12-14 00:00+08','2026-12-15 00:00+08') then raise exception 'Next week not covered'; end if;
 if not app_private.timetable_covers(room,'2027-01-12 08:00+08','2027-01-12 09:00+08') then raise exception 'Projection end missing'; end if;
 if app_private.timetable_covers(room,'2027-01-13 08:00+08','2027-01-13 09:00+08') then raise exception 'Projection exceeds horizon'; end if;
 if app_private.timetable_covers(room,'2026-12-25 08:00+08','2026-12-25 09:00+08') or app_private.timetable_covers(room,'2027-01-01 08:00+08','2027-01-01 09:00+08') then raise exception 'Holiday incorrectly covered'; end if;
 select id into actor from public.profiles where is_active limit 1;
 if actor is null then raise exception 'No active verification actor'; end if;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',json_build_object('sub',actor,'role','authenticated')::text,true);
 if exists(select 1 from public.get_room_busy_slots(room,'2026-12-14 00:00+08','2026-12-15 00:00+08') where source='unknown') then raise exception 'RPC still unknown'; end if;
 if not exists(select 1 from public.get_room_busy_slots(room,'2026-12-14 14:00+08','2026-12-14 15:00+08') where source='class') then raise exception 'Projected class missing'; end if;
 if exists(select 1 from public.get_available_rooms('2026-12-14 14:00+08','2026-12-14 15:00+08') where id=room) then raise exception 'Class incorrectly bookable'; end if;
 if not exists(select 1 from public.get_available_rooms('2026-12-14 08:00+08','2026-12-14 09:00+08') where id=room) then raise exception 'Free interval missing'; end if;
 if exists(select 1 from public.get_available_rooms('2026-12-25 08:00+08','2026-12-25 09:00+08')) then raise exception 'Holiday returned available'; end if;
end;
$verify$;
commit;
