begin;
create or replace function public.request_timetable_sync() returns bigint
language plpgsql security definer set search_path='' as $$
begin
 if not public.is_admin() then raise exception 'Admin required' using errcode='42501'; end if;
 -- Explicit admin retries still revalidate the entire candidate before publishing.
 update app_private.timetable_sync_runs set
 results=case when status='review' then '{}'::jsonb else results end,
 status='retry',lease_id=null,lease_until=null
 where day=(now() at time zone 'Asia/Kuala_Lumpur')::date and status in ('review','retry');
 return app_private.request_timetable_sync();
end;
$$;
revoke all on function public.request_timetable_sync() from public,anon;
grant execute on function public.request_timetable_sync() to authenticated;
commit;
