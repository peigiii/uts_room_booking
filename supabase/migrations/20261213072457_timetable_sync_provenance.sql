begin;
create function app_private.weekly_timetable_digest() returns text language sql stable set search_path='' as $$
 select md5(string_agg(line,E'\n' order by line collate "C")) from
 (select room_id||'|'||day_of_week||'|'||start_minute||'|'||end_minute||'|'||coalesce(course_code,'')||'|'||coalesce(group_code,'') as line from public.timetable_schedules) s;
$$;
revoke all on function app_private.weekly_timetable_digest() from public,anon,authenticated;
create or replace function public.finish_timetable_sync(p_token text,p_run uuid,p_lease uuid,p_rooms jsonb,p_error text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r app_private.timetable_sync_runs; item jsonb; rec jsonb; room text; staged jsonb;
 old_count integer; new_count integer; collisions integer; today date := (now() at time zone 'Asia/Kuala_Lumpur')::date;
begin
 if not coalesce(app_private.sync_token_valid(p_token),false) then return '{"status":"unauthorized"}'::jsonb; end if;
 select * into r from app_private.timetable_sync_runs where id=p_run for update;
 if r.id is null or r.lease_id is distinct from p_lease or r.status<>'running' or r.day<>today then return '{"status":"stale"}'::jsonb; end if;
 if r.semester is distinct from (select metadata->>'semester' from public.timetable_settings where id=true) then
   update app_private.timetable_sync_runs set status='review',last_error='SEMESTER_CHANGED',lease_id=null,lease_until=null,finished_at=now() where id=r.id;
   return '{"status":"review","code":"SEMESTER_CHANGED"}'::jsonb;
 end if;
 if p_error is not null then
   update app_private.timetable_sync_runs set status='retry',last_error=left(regexp_replace(p_error,'[^A-Z_0-9]','','g'),80),lease_until=now()+interval '10 minutes',lease_id=null where id=r.id;
   return '{"status":"retry"}'::jsonb;
 end if;
 if jsonb_typeof(p_rooms) is distinct from 'array' or jsonb_array_length(p_rooms)<>jsonb_array_length(r.claimed_rooms) then raise exception 'Invalid sync batch'; end if;
 staged:=r.results;
 for item in select value from jsonb_array_elements(p_rooms) loop
   room:=item->>'room_id';
   if not (r.claimed_rooms ? room) or staged ? room or jsonb_typeof(item->'records') is distinct from 'array' then raise exception 'Unexpected sync room'; end if;
   for rec in select value from jsonb_array_elements(item->'records') loop
     if rec->>'day_of_week' is null or rec->>'start_minute' is null or rec->>'end_minute' is null
       or (rec - array['day_of_week','start_minute','end_minute','course_code','group_code']) <> '{}'::jsonb
       or (rec->>'day_of_week')::int not between 1 and 7
       or (rec->>'start_minute')::int < 480 or (rec->>'end_minute')::int > 1380
       or (rec->>'start_minute')::int >= (rec->>'end_minute')::int
       or (rec->>'start_minute')::int % 30 <> 0 or (rec->>'end_minute')::int % 30 <> 0
       or rec->>'course_code' is null or length(rec->>'course_code')>80
       or rec->>'group_code' is null or length(rec->>'group_code')>80
       or rec ? 'raw_label' then raise exception 'Invalid sanitized timetable record'; end if;
   end loop;
   staged:=staged || jsonb_build_object(room,item->'records');
 end loop;
 update app_private.timetable_sync_runs set results=staged,lease_id=null,lease_until=null,last_error=null where id=r.id;
 if (select count(*) from jsonb_object_keys(staged)) < jsonb_array_length(r.expected_rooms) then
   perform app_private.request_timetable_sync();
   return jsonb_build_object('status','staged','rooms',(select count(*) from jsonb_object_keys(staged)));
 end if;
 -- Lock parent rooms in booking-trigger order before replacing occupancy data.
 perform 1 from public.rooms where id in (select value from jsonb_array_elements_text(r.expected_rooms)) order by id for update;
 select count(*) into old_count from public.timetable_schedules;
 select count(*) into new_count from jsonb_each(staged) e cross join lateral jsonb_array_elements(e.value) s;
 if new_count < old_count*0.5 or new_count > old_count*2 then
   update app_private.timetable_sync_runs set status='review',last_error='LARGE_SOURCE_CHANGE',finished_at=now() where id=r.id;
   return '{"status":"review","code":"LARGE_SOURCE_CHANGE"}'::jsonb;
 end if;
 select count(*) into collisions from public.bookings b join lateral
 (select e.key as room_id, s.value as cls from jsonb_each(staged) e cross join lateral jsonb_array_elements(e.value) s) c
 on c.room_id=b.room_id and (c.cls->>'day_of_week')::int=extract(isodow from b.start_time at time zone 'Asia/Kuala_Lumpur')
 where b.status in ('pending','approved') and b.end_time>now()
 and (b.start_time at time zone 'Asia/Kuala_Lumpur')::date between today and
 (select (metadata->>'teaching_to')::date from public.timetable_settings where id=true)
 and (b.start_time at time zone 'Asia/Kuala_Lumpur')::time < time '00:00'+make_interval(mins=>(c.cls->>'end_minute')::int)
 and (b.end_time at time zone 'Asia/Kuala_Lumpur')::time > time '00:00'+make_interval(mins=>(c.cls->>'start_minute')::int);
 if collisions>0 then
   update app_private.timetable_sync_runs set status='review',last_error='EXISTING_BOOKING_CONFLICT',finished_at=now() where id=r.id;
   return jsonb_build_object('status','review','code','EXISTING_BOOKING_CONFLICT','conflicts',collisions);
 end if;
 update app_private.timetable_sync_runs set previous_schedules=(select jsonb_agg(to_jsonb(s)) from public.timetable_schedules s) where id=r.id;
 delete from public.timetable_schedules where room_id in (select value from jsonb_array_elements_text(r.expected_rooms));
 insert into public.timetable_schedules(schedule_id,room_id,day_of_week,start_minute,end_minute,course_code,group_code)
 select md5(r.id::text||e.key||s.ordinality),e.key,(s.value->>'day_of_week')::int,
 (s.value->>'start_minute')::int,(s.value->>'end_minute')::int,s.value->>'course_code',s.value->>'group_code'
 from jsonb_each(staged) e cross join lateral jsonb_array_elements(e.value) with ordinality s;
 update app_private.timetable_sync_runs set status='complete',finished_at=now() where id=r.id;
 update public.timetable_settings set metadata=metadata || jsonb_build_object('source_verified_on',today,'last_verified_on',today,'last_verified_semester',r.semester,
 'schedule_count',new_count,'verified_weekly_records',new_count,'sync_last_success',now(),'auto_sync_enabled',true,'sync_snapshot_id',r.id,'verified_content_md5',app_private.weekly_timetable_digest()) where id=true;
 perform app_private.roll_timetable_horizon();
 delete from app_private.timetable_sync_runs where day<today-60;
 return jsonb_build_object('status','complete','rooms',jsonb_array_length(r.expected_rooms),'classes',new_count);
end;
$$;
update public.timetable_settings set metadata=metadata || jsonb_build_object('verified_content_md5',app_private.weekly_timetable_digest(),'sync_snapshot_id',(select id from app_private.timetable_sync_runs where status='complete' order by finished_at desc limit 1)) where id=true;
commit;
