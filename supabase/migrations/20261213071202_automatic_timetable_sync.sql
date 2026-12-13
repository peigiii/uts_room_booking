begin;
create extension if not exists pg_cron;
create extension if not exists pg_net with schema extensions;

create table app_private.timetable_sync_runs (
 id uuid primary key default gen_random_uuid(), day date not null unique,
 status text not null default 'running', expected_rooms jsonb not null,
 results jsonb not null default '{}'::jsonb,
 lease_id uuid, lease_until timestamptz, claimed_rooms jsonb,
 attempts integer not null default 0, last_error text,
 started_at timestamptz not null default now(), finished_at timestamptz,
 previous_schedules jsonb
);
alter table app_private.timetable_sync_runs enable row level security;
revoke all on app_private.timetable_sync_runs from public,anon,authenticated;

do $$begin
 if not exists(select 1 from vault.secrets where name='timetable_sync_token') then
  perform vault.create_secret(encode(extensions.gen_random_bytes(32),'hex'),'timetable_sync_token','Private timetable scheduler authentication');
 end if;
end$$;

create function app_private.sync_token_valid(p_token text) returns boolean
language sql stable security definer set search_path='' as $$
 select length(p_token)=64 and extensions.digest(p_token,'sha256')=
 (select extensions.digest(decrypted_secret,'sha256') from vault.decrypted_secrets where name='timetable_sync_token' limit 1);
$$;
revoke all on function app_private.sync_token_valid(text) from public,anon,authenticated;

create function app_private.timetable_horizon(p_today date,p_teaching_to date) returns date
language sql immutable set search_path='' as $$ select least(p_today+30,p_teaching_to); $$;
revoke all on function app_private.timetable_horizon(date,date) from public,anon,authenticated;

create function app_private.roll_timetable_horizon() returns void
language plpgsql security definer set search_path='' as $$
declare cfg public.timetable_settings; today date := (now() at time zone 'Asia/Kuala_Lumpur')::date; target date; verified timestamptz;
begin
 select * into cfg from public.timetable_settings where id=true for update;
 if cfg.metadata->>'coverage_mode' <> 'semester_weekly_projection' then return; end if;
 select max(finished_at) into verified from app_private.timetable_sync_runs where status='complete';
 verified:=coalesce(verified,((cfg.metadata->>'source_verified_on')::date)::timestamp at time zone 'Asia/Kuala_Lumpur');
 -- Source outages retain the last published snapshot but cannot extend it forever.
 if verified < now()-interval '72 hours' then return; end if;
 target:=app_private.timetable_horizon(today,(cfg.metadata->>'teaching_to')::date);
 if target < cfg.valid_from then return; end if;
 update public.timetable_settings set valid_to=target,
 metadata=metadata || jsonb_build_object('projection_to',target,'rolling_target_to',today+30,'auto_sync_enabled',true,'coverage_gap',target<today+30)
 where id=true;
end;
$$;
revoke all on function app_private.roll_timetable_horizon() from public,anon,authenticated;

create function app_private.request_timetable_sync() returns bigint
language plpgsql security definer set search_path='' as $$
declare request_id bigint; today date := (now() at time zone 'Asia/Kuala_Lumpur')::date;
begin
 perform app_private.roll_timetable_horizon();
 if exists(select 1 from app_private.timetable_sync_runs where day=today and
   (status in ('complete','review') or lease_until>now())) then return null; end if;
 select net.http_post(
  url:='https://ukjcdxbtihslzlmbqjqc.supabase.co/functions/v1/timetable-sync',
  headers:=jsonb_build_object('Content-Type','application/json','x-sync-token',
   (select decrypted_secret from vault.decrypted_secrets where name='timetable_sync_token' limit 1)),
  body:='{}'::jsonb, timeout_milliseconds:=120000) into request_id;
 return request_id;
end;
$$;
revoke all on function app_private.request_timetable_sync() from public,anon,authenticated;

create function public.claim_timetable_sync(p_token text) returns jsonb
language plpgsql security definer set search_path='' as $$
declare r app_private.timetable_sync_runs; ids jsonb; today date := (now() at time zone 'Asia/Kuala_Lumpur')::date;
begin
 if not coalesce(app_private.sync_token_valid(p_token),false) then return '{"status":"unauthorized"}'::jsonb; end if;
 if not pg_try_advisory_xact_lock(61489023) then return '{"status":"busy"}'::jsonb; end if;
 insert into app_private.timetable_sync_runs(day,expected_rooms)
 select today,jsonb_agg(room_id order by room_id) from public.timetable_rooms where coverage_status='parsed'
 on conflict(day) do nothing;
 select * into r from app_private.timetable_sync_runs where day=today for update;
 if r.status in ('complete','review') then return jsonb_build_object('status',r.status); end if;
 if r.lease_until>now() then return '{"status":"busy"}'::jsonb; end if;
 select jsonb_agg(value order by value) into ids from
 (select value from jsonb_array_elements_text(r.expected_rooms) where not (r.results ? value) order by value limit 6) s;
 if ids is null then return '{"status":"review"}'::jsonb; end if;
 update app_private.timetable_sync_runs set lease_id=gen_random_uuid(),lease_until=now()+interval '3 minutes',
 claimed_rooms=ids,status='running',attempts=attempts+1 where id=r.id returning * into r;
 return jsonb_build_object('status','claimed','run_id',r.id,'lease_id',r.lease_id,'rooms',ids,
 'semester',(select metadata->>'semester' from public.timetable_settings where id=true));
end;
$$;
revoke all on function public.claim_timetable_sync(text) from public,anon,authenticated;
grant execute on function public.claim_timetable_sync(text) to service_role;

create function public.finish_timetable_sync(p_token text,p_run uuid,p_lease uuid,p_rooms jsonb,p_error text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r app_private.timetable_sync_runs; item jsonb; rec jsonb; room text; staged jsonb;
 old_count integer; new_count integer; collisions integer; today date := (now() at time zone 'Asia/Kuala_Lumpur')::date;
begin
 if not coalesce(app_private.sync_token_valid(p_token),false) then return '{"status":"unauthorized"}'::jsonb; end if;
 select * into r from app_private.timetable_sync_runs where id=p_run for update;
 if r.id is null or r.lease_id is distinct from p_lease or r.status<>'running' or r.day<>today then return '{"status":"stale"}'::jsonb; end if;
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
 update public.timetable_settings set metadata=metadata || jsonb_build_object('source_verified_on',today,'last_verified_on',today,
 'schedule_count',new_count,'verified_weekly_records',new_count,'sync_last_success',now(),'auto_sync_enabled',true) where id=true;
 perform app_private.roll_timetable_horizon();
 delete from app_private.timetable_sync_runs where day<today-60;
 return jsonb_build_object('status','complete','rooms',jsonb_array_length(r.expected_rooms),'classes',new_count);
end;
$$;
revoke all on function public.finish_timetable_sync(text,uuid,uuid,jsonb,text) from public,anon,authenticated;
grant execute on function public.finish_timetable_sync(text,uuid,uuid,jsonb,text) to service_role;

create function public.get_timetable_sync_status() returns jsonb
language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Admin required' using errcode='42501'; end if;
 return jsonb_build_object('latest',(select jsonb_build_object('status',status,'checked_rooms',(select count(*) from jsonb_object_keys(results)),
 'expected_rooms',jsonb_array_length(expected_rooms),'last_error',last_error,'attempts',attempts,'started_at',started_at,'finished_at',finished_at)
 from app_private.timetable_sync_runs order by day desc limit 1),
 'last_success',(select max(finished_at) from app_private.timetable_sync_runs where status='complete'),
 'target_to',((now() at time zone 'Asia/Kuala_Lumpur')::date+30),
 'covered_to',(select valid_to from public.timetable_settings where id=true),
 'teaching_to',(select metadata->>'teaching_to' from public.timetable_settings where id=true));
end;
$$;
revoke all on function public.get_timetable_sync_status() from public,anon;
grant execute on function public.get_timetable_sync_status() to authenticated;

create function public.request_timetable_sync() returns bigint
language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Admin required' using errcode='42501'; end if;
 return app_private.request_timetable_sync();
end;
$$;
revoke all on function public.request_timetable_sync() from public,anon;
grant execute on function public.request_timetable_sync() to authenticated;

select cron.schedule('smartroom-timetable-sync','*/5 * * * *',$job$select app_private.request_timetable_sync();$job$);
-- First network invocation is triggered only after the worker has been deployed.
commit;
