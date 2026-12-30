-- Run as the migration owner. All fixture changes, network queue requests,
-- notifications and test bookings are rolled back at the end.
begin;
do $test$
declare token text; claim jsonb; other jsonb; result jsonb; payload jsonb; candidate jsonb;
 run uuid; lease uuid; old_lease uuid; actor uuid; digest text; before_digest text;
 fixture_start timestamptz; fixture_minute integer; fixture_booking uuid; room text:='DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR';
 checked integer:=0; initial_bookings integer;
begin
 select decrypted_secret into token from vault.decrypted_secrets where name='timetable_sync_token';
 select count(*) into initial_bookings from public.bookings;
 if app_private.timetable_horizon(date '2026-12-14',date '2027-01-24')<>date '2027-01-13' then raise exception 'Rolling horizon is still fixed'; end if;
 if app_private.timetable_horizon(date '2027-01-13',date '2027-01-24')<>date '2027-01-24' then raise exception 'Teaching boundary ignored'; end if;
 if has_function_privilege('authenticated','public.claim_timetable_sync(text)','execute')
 or has_function_privilege('anon','public.finish_timetable_sync(text,uuid,uuid,jsonb,text)','execute') then raise exception 'Worker API exposed'; end if;
 if public.claim_timetable_sync(repeat('0',64))->>'status'<>'unauthorized' then raise exception 'Bad token accepted'; end if;
 if app_private.request_timetable_sync() is not null then raise exception 'Completed daily job not idempotent'; end if;
 select md5(string_agg(to_jsonb(s)::text,',' order by schedule_id)) into before_digest from public.timetable_schedules s;
 select jsonb_object_agg(room_id,records) into candidate from
 (select room_id,jsonb_agg(jsonb_build_object('day_of_week',day_of_week,'start_minute',start_minute,'end_minute',end_minute,'course_code',course_code,'group_code',group_code) order by schedule_id) records from public.timetable_schedules group by room_id) s;
 -- Include completely empty rooms as explicit successful parses.
 select jsonb_object_agg(r.room_id,coalesce(candidate->r.room_id,'[]'::jsonb)) into candidate from public.timetable_rooms r where coverage_status='parsed';
 update app_private.timetable_sync_runs set status='retry',results='{}',lease_id=null,lease_until=null where day=(now() at time zone 'Asia/Kuala_Lumpur')::date;
 claim:=public.claim_timetable_sync(token); run:=(claim->>'run_id')::uuid;lease:=(claim->>'lease_id')::uuid;
 if claim->>'status'<>'claimed' then raise exception 'Could not claim run'; end if;
 if public.claim_timetable_sync(token)->>'status'<>'busy' then raise exception 'Duplicate worker claim accepted'; end if;
 update public.timetable_settings set metadata=jsonb_set(metadata,'{semester}','"TEST_SEMESTER"');
 result:=public.finish_timetable_sync(token,run,lease,'[]','SOURCE_HTTP_503');
 if result->>'code'<>'SEMESTER_CHANGED' then raise exception 'Mixed-semester run accepted'; end if;
 if app_private.timetable_covers(room,'2026-12-14 08:00+08','2026-12-14 09:00+08') then raise exception 'Old classes advertised under a new semester'; end if;
 update public.timetable_settings set metadata=jsonb_set(metadata,'{semester}',to_jsonb(claim->>'semester'));
 update app_private.timetable_sync_runs set status='retry',lease_until=null where id=run;
 claim:=public.claim_timetable_sync(token);lease:=(claim->>'lease_id')::uuid;
 result:=public.finish_timetable_sync(token,run,lease,'[]','SOURCE_HTTP_503');
 if result->>'status'<>'retry' then raise exception 'Failed source not retried'; end if;
 select md5(string_agg(to_jsonb(s)::text,',' order by schedule_id)) into digest from public.timetable_schedules s;
 if digest<>before_digest then raise exception 'Failed source changed live timetable'; end if;
 update app_private.timetable_sync_runs set lease_until=now()-interval '1 second' where id=run;
 old_lease:=lease;claim:=public.claim_timetable_sync(token);lease:=(claim->>'lease_id')::uuid;
 if public.finish_timetable_sync(token,run,old_lease,'[]',null)->>'status'<>'stale' then raise exception 'Stale worker accepted'; end if;
 -- Stage a complete valid candidate that newly clashes with a future request.
 select p.id into actor from public.profiles p where is_active order by
 (select count(*) from public.bookings b where b.user_id=p.id and b.status in ('pending','approved') and b.end_time>now()) limit 1;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',json_build_object('sub',actor,'role','authenticated')::text,true);
 select a.id, (d::date+make_interval(hours=>h)) at time zone 'Asia/Kuala_Lumpur' into room,fixture_start
 from generate_series(((now() at time zone 'Asia/Kuala_Lumpur')::date+1)::timestamp,
 least((now() at time zone 'Asia/Kuala_Lumpur')::date+30,(select (metadata->>'teaching_to')::date from public.timetable_settings))::timestamp,interval '1 day') d
 cross join generate_series(8,17) h
 cross join lateral public.get_available_rooms((d::date+make_interval(hours=>h)) at time zone 'Asia/Kuala_Lumpur',(d::date+make_interval(hours=>h+1)) at time zone 'Asia/Kuala_Lumpur') a limit 1;
 if fixture_start is null then raise exception 'No covered future interval for write fixture; check the approved teaching calendar'; end if;
 fixture_minute:=extract(hour from fixture_start at time zone 'Asia/Kuala_Lumpur')::int*60;
 insert into public.bookings(user_id,room_id,start_time,end_time,purpose,attendees,status)
 values(actor,room,fixture_start,fixture_start+interval '1 hour','Automatic timetable rollback validation',1,'pending') returning id into fixture_booking;
 candidate:=candidate || jsonb_build_object(room,(candidate->room)||jsonb_build_array(jsonb_build_object('day_of_week',extract(isodow from fixture_start at time zone 'Asia/Kuala_Lumpur')::int,'start_minute',fixture_minute,'end_minute',fixture_minute+60,'course_code','TEST 0000','group_code','G01')));
 loop
   select jsonb_agg(jsonb_build_object('room_id',value,'records',candidate->value)) into payload from jsonb_array_elements_text(claim->'rooms');
   result:=public.finish_timetable_sync(token,run,lease,payload,null);
   checked:=checked+1;
   exit when result->>'status'<>'staged';
   if checked>10 then raise exception 'Batch did not terminate'; end if;
   claim:=public.claim_timetable_sync(token);lease:=(claim->>'lease_id')::uuid;
 end loop;
 if result->>'status'<>'review' or result->>'code'<>'EXISTING_BOOKING_CONFLICT' then raise exception 'Existing request overwritten: %',result; end if;
 if not exists(select 1 from public.bookings where id=fixture_booking and status='pending') then raise exception 'Existing request changed'; end if;
 select md5(string_agg(to_jsonb(s)::text,',' order by schedule_id)) into digest from public.timetable_schedules s;
 if digest<>before_digest then raise exception 'Conflicting source replaced live classes'; end if;
 -- Remove the synthetic candidate class, retain the test request, then publish.
 candidate:=jsonb_set(candidate,array[room],(candidate->room)- (jsonb_array_length(candidate->room)-1));
 update app_private.timetable_sync_runs set status='retry',results='{}',lease_id=null,lease_until=null where id=run;
 checked:=0;
 loop
   claim:=public.claim_timetable_sync(token);lease:=(claim->>'lease_id')::uuid;
   select jsonb_agg(jsonb_build_object('room_id',value,'records',candidate->value)) into payload from jsonb_array_elements_text(claim->'rooms');
   result:=public.finish_timetable_sync(token,run,lease,payload,null);checked:=checked+1;
   exit when result->>'status'<>'staged';
   if checked>10 then raise exception 'Publishing did not terminate'; end if;
 end loop;
 if result->>'status'<>'complete' then raise exception 'Valid source not published: %',result; end if;
 if (select metadata->>'verified_content_md5' from public.timetable_settings) is distinct from app_private.weekly_timetable_digest() then raise exception 'Published provenance hash stale'; end if;
 if (select count(*) from public.bookings)<>initial_bookings+1 then raise exception 'Publishing changed bookings'; end if;
 if app_private.request_timetable_sync() is not null then raise exception 'Completed refresh scheduled again'; end if;
 if not exists(select 1 from cron.job where jobname='smartroom-timetable-sync' and schedule='*/5 * * * *' and active) then raise exception 'Scheduler missing'; end if;
end $test$;
rollback;
