-- All successful test inserts are rolled back inside a subtransaction.
-- Failed assertions roll back the entire query; no test bookings are retained.
do $test$
declare actor uuid; room text:='DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR';
 accepted boolean:=false; class_rejected boolean:=false; holiday_rejected boolean:=false; boundary_rejected boolean:=false;
begin
 select p.id into actor from public.profiles p where p.is_active order by
 (select count(*) from public.bookings b where b.user_id=p.id and b.status in ('pending','approved') and b.end_time>now()) limit 1;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',json_build_object('sub',actor,'role','authenticated')::text,true);
 begin
  insert into public.bookings(user_id,room_id,start_time,end_time,purpose,attendees,status)
  values(actor,room,'2026-12-14 08:00+08','2026-12-14 09:00+08','Projection rollback validation',1,'pending');
  accepted:=true;
  raise exception using errcode='P9001',message='rollback verification';
 exception when sqlstate 'P9001' then null;
 end;
 begin
  insert into public.bookings(user_id,room_id,start_time,end_time,purpose,attendees,status)
  values(actor,room,'2026-12-14 14:00+08','2026-12-14 15:00+08','Projection rollback validation',1,'pending');
 exception when exclusion_violation then class_rejected:=true;
 end;
 begin
  insert into public.bookings(user_id,room_id,start_time,end_time,purpose,attendees,status)
  values(actor,room,'2026-12-25 08:00+08','2026-12-25 09:00+08','Projection rollback validation',1,'pending');
 exception when check_violation or exclusion_violation then holiday_rejected:=true;
 end;
 begin
  update public.timetable_settings set valid_to='2027-01-13';
 exception when check_violation then boundary_rejected:=true;
 end;
 if not (accepted and class_rejected and holiday_rejected and boundary_rejected) then
  raise exception 'Rollback verification failed: free %, class %, holiday %, boundary %',accepted,class_rejected,holiday_rejected,boundary_rejected;
 end if;
end $test$;
select 'passed: free request accepted then rolled back; class/holiday/out-of-range rejected' as rollback_verification,
 (select count(*) from public.bookings) as retained_bookings;
