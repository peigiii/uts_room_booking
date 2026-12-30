-- Re-fetched all 33 public room pages on 2026-12-10 using a public guest session.
-- Exactly one class interval differed. No existing bookings overlap the new interval.
begin;
do $refresh$
declare changed integer;
begin
  perform 1 from public.rooms where id = 'BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS' for update;
  update public.timetable_schedules set start_minute=900, end_minute=1080
  where room_id='BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS'
    and day_of_week=4 and course_code='MTM 3373' and group_code='G01'
    and (start_minute,end_minute) in ((1020,1200),(900,1080));
  get diagnostics changed = row_count;
  if changed <> 1 then raise exception 'Expected exactly one verified class record, got %', changed; end if;
end;
$refresh$;
update public.timetable_settings set metadata=metadata || '{"last_verified_on":"2026-12-10","verified_room_count":33,"verified_schedule_count":619,"verified_time_corrections":1}'::jsonb;
commit;
