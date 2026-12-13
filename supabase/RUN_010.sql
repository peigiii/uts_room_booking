begin;
alter table public.buildings add column if not exists is_active boolean not null default true;
create table public.timetable_settings (
 id boolean primary key default true check(id), metadata jsonb not null,
 valid_from date not null, valid_to date not null, check(valid_from<=valid_to));
create table public.timetable_rooms (
 room_id text primary key references public.rooms(id), source_room_id text unique not null,
 snapshot_id text not null, location text not null, coverage_status text not null);
create table public.timetable_schedules (
 schedule_id text primary key, room_id text not null references public.timetable_rooms(room_id),
 day_of_week integer not null check(day_of_week between 1 and 7),
 start_minute integer not null, end_minute integer not null,
 course_code text, group_code text,
 check(480<=start_minute and start_minute<end_minute and end_minute<=1380));
create index on public.timetable_schedules(room_id,day_of_week);
alter table public.timetable_settings enable row level security;
revoke all on public.timetable_settings from anon, authenticated;
grant select,insert,update,delete on public.timetable_settings to authenticated;
create policy active_read on public.timetable_settings for select to authenticated using(public.is_active_user());
create policy admin_write on public.timetable_settings for all to authenticated using(public.is_admin()) with check(public.is_admin());
alter table public.timetable_rooms enable row level security;
revoke all on public.timetable_rooms from anon, authenticated;
grant select,insert,update,delete on public.timetable_rooms to authenticated;
create policy active_read on public.timetable_rooms for select to authenticated using(public.is_active_user());
create policy admin_write on public.timetable_rooms for all to authenticated using(public.is_admin()) with check(public.is_admin());
alter table public.timetable_schedules enable row level security;
revoke all on public.timetable_schedules from anon, authenticated;
grant select,insert,update,delete on public.timetable_schedules to authenticated;
create policy active_read on public.timetable_schedules for select to authenticated using(public.is_active_user());
create policy admin_write on public.timetable_schedules for all to authenticated using(public.is_admin()) with check(public.is_admin());
insert into public.timetable_settings values(true,'{"schema_version": 1, "snapshot_id": "aef6a6d5dd94c87418a0126f", "semester": "2026/27SEP", "week_start": "2026-12-07", "week_end": "2026-12-13", "timezone": "Asia/Kuching", "source_week_parameter": 1796590800, "include_overlapping_semesters": false, "department_filter": "", "empty_rooms_only": false, "window_start": "08:00", "window_end": "23:00", "slot_minutes": 30, "room_count": 33, "physical_room_count": 33, "parsed_room_count": 33, "schedule_count": 619, "source_sha256": "aef6a6d5dd94c87418a0126fc837bb3cf4e0419a82204c37ca577b4687dfda1d", "source_filename": "UTS_room_timetable.json", "calendar_date_interpretation": "Dates are assigned from the week selector and weekday labels; actual per-session recurrence/validity is not present in the export."}','2026-12-07','2027-01-03') on conflict do nothing;
insert into public.buildings(id,name,lat,lng) values('b6dc7ce3-d7df-541c-86ba-2e0aa93893b0','Academic Resource Centre',2.341261694017686,111.84606379740927) on conflict do nothing;
-- TODO(user): verify coordinates for BLOCK
insert into public.buildings(id,name,lat,lng) values('96185efe-6181-52dd-bb65-71e80529b0d2','BLOCK',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 1 - Civil Engineering
insert into public.buildings(id,name,lat,lng) values('ad9859e3-3d88-59dd-91ed-47a3bd58c5e7','Block 1 - Civil Engineering',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 13 - School Of Foundation Studies
insert into public.buildings(id,name,lat,lng) values('3f3108bc-16ba-56b0-88a1-78388871ad4c','Block 13 - School Of Foundation Studies',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 2 - Electrical & Electronics
insert into public.buildings(id,name,lat,lng) values('abf20bbf-d4de-5f71-a6dc-b2d3a4afac63','Block 2 - Electrical & Electronics',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 4
insert into public.buildings(id,name,lat,lng) values('030413e5-7b01-5733-b48b-9e2d976379cf','Block 4',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 4 - Built Environment
insert into public.buildings(id,name,lat,lng) values('1bdb0d3e-85c6-5def-bdb5-051b192d0167','Block 4 - Built Environment',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 5 - Mechanical Engineering
insert into public.buildings(id,name,lat,lng) values('d8abdc33-d1de-5dd1-8075-32995a1eb1ac','Block 5 - Mechanical Engineering',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 5 - Built Environment
insert into public.buildings(id,name,lat,lng) values('31f81717-d002-5ff9-82da-100742f3a67f','Block 5 - Built Environment',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 7 - School Of Business And Management
insert into public.buildings(id,name,lat,lng) values('32cbf046-e3f3-5814-b3c2-02f79c11547c','Block 7 - School Of Business And Management',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 8
insert into public.buildings(id,name,lat,lng) values('ca9b6eb4-1a4f-5342-bd9d-b5a29a8795a7','Block 8',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for Block 9 - Food Technology
insert into public.buildings(id,name,lat,lng) values('c88442d6-a692-5b71-95bf-1f1aecbfcf87','Block 9 - Food Technology',null,null) on conflict do nothing;
-- TODO(user): verify coordinates for DCTATM
insert into public.buildings(id,name,lat,lng) values('9374a5ed-aad6-55a8-9f43-1be00733265c','DCTATM',null,null) on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','b6dc7ce3-d7df-541c-86ba-2e0aa93893b0','DISCUSSION ROOM 2','DR',14,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','aef6a6d5dd94c87418a0126f','ACADEMIC RESOURCE CENTRE LEVEL 1','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','b6dc7ce3-d7df-541c-86ba-2e0aa93893b0','DISCUSSION ROOM 3','DR',12,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','aef6a6d5dd94c87418a0126f','ACADEMIC RESOURCE CENTRE LEVEL 1','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','b6dc7ce3-d7df-541c-86ba-2e0aa93893b0','DISCUSSION ROOM 4','DR',10,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','aef6a6d5dd94c87418a0126f','ACADEMIC RESOURCE CENTRE LEVEL 1','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','b6dc7ce3-d7df-541c-86ba-2e0aa93893b0','DISCUSSION ROOM 5','DR',11,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR','aef6a6d5dd94c87418a0126f','ACADEMIC RESOURCE CENTRE LEVEL 1','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('LTC@BLOCK@UTS@THEATHER','96185efe-6181-52dd-bb65-71e80529b0d2','LTC','THEATHER',350,null,true) on conflict do nothing;
insert into public.timetable_rooms values('LTC@BLOCK@UTS@THEATHER','LTC@BLOCK@UTS@THEATHER','aef6a6d5dd94c87418a0126f','BLOCK','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','ad9859e3-3d88-59dd-91ed-47a3bd58c5e7','R111','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 1 LEVEL 1 CIVIL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','ad9859e3-3d88-59dd-91ed-47a3bd58c5e7','R112','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 1 LEVEL 1 CIVIL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','ad9859e3-3d88-59dd-91ed-47a3bd58c5e7','R121','CLASS',60,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 1 LEVEL 2 CIVIL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','ad9859e3-3d88-59dd-91ed-47a3bd58c5e7','R122','CLASS',60,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 1 LEVEL 2 CIVIL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS','3f3108bc-16ba-56b0-88a1-78388871ad4c','BUSINESS MANAGEMENT ROOM','CLASS',80,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB','3f3108bc-16ba-56b0-88a1-78388871ad4c','COMPUTER LABORATORY 5','COMP LAB',48,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB','aef6a6d5dd94c87418a0126f','BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','abf20bbf-d4de-5f71-a6dc-b2d3a4afac63','R221','CLASS',60,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','abf20bbf-d4de-5f71-a6dc-b2d3a4afac63','R222','CLASS',60,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','abf20bbf-d4de-5f71-a6dc-b2d3a4afac63','R223','CLASS',74,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('LTA@BLOCK 4@UTS@THEATHER','030413e5-7b01-5733-b48b-9e2d976379cf','LTA','THEATHER',157,null,true) on conflict do nothing;
insert into public.timetable_rooms values('LTA@BLOCK 4@UTS@THEATHER','LTA@BLOCK 4@UTS@THEATHER','aef6a6d5dd94c87418a0126f','BLOCK 4','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('LTB@BLOCK 4@UTS@THEATHER','030413e5-7b01-5733-b48b-9e2d976379cf','LTB','THEATHER',172,null,true) on conflict do nothing;
insert into public.timetable_rooms values('LTB@BLOCK 4@UTS@THEATHER','LTB@BLOCK 4@UTS@THEATHER','aef6a6d5dd94c87418a0126f','BLOCK 4','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS','1bdb0d3e-85c6-5def-bdb5-051b192d0167','R412','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 4 LEVEL 1 BUILT ENVIRONMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS','d8abdc33-d1de-5dd1-8075-32995a1eb1ac','R501','CLASS',60,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB','31f81717-d002-5ff9-82da-100742f3a67f','SBE COMPUTER LAB','COMP LAB',66,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB','aef6a6d5dd94c87418a0126f','BLOCK 5 LEVEL 1 BUILT ENVIRONMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS','d8abdc33-d1de-5dd1-8075-32995a1eb1ac','R511','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','32cbf046-e3f3-5814-b3c2-02f79c11547c','R701','CLASS',60,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','32cbf046-e3f3-5814-b3c2-02f79c11547c','R702','CLASS',60,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','32cbf046-e3f3-5814-b3c2-02f79c11547c','R703','CLASS',60,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','32cbf046-e3f3-5814-b3c2-02f79c11547c','COMPUTER LABORATORY 3','COMP LAB',30,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','aef6a6d5dd94c87418a0126f','BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','32cbf046-e3f3-5814-b3c2-02f79c11547c','COMPUTER LABORATORY 4','COMP LAB',36,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB','aef6a6d5dd94c87418a0126f','BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','32cbf046-e3f3-5814-b3c2-02f79c11547c','R711','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','32cbf046-e3f3-5814-b3c2-02f79c11547c','R712','CLASS',60,'LEVEL 1',true) on conflict do nothing;
insert into public.timetable_rooms values('R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS','ca9b6eb4-1a4f-5342-bd9d-b5a29a8795a7','R801-R803','CLASS',200,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 8 GROUND FLOOR','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS','ca9b6eb4-1a4f-5342-bd9d-b5a29a8795a7','R804-R806','CLASS',200,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 8 GROUND FLOOR','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS','c88442d6-a692-5b71-95bf-1f1aecbfcf87','R901','CLASS',60,'GROUND FLOOR',true) on conflict do nothing;
insert into public.timetable_rooms values('R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','c88442d6-a692-5b71-95bf-1f1aecbfcf87','R922','CLASS',60,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 9 LEVEL 2 FOOD TECHNOLOGY','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','c88442d6-a692-5b71-95bf-1f1aecbfcf87','R923-R925','CLASS',200,'LEVEL 2',true) on conflict do nothing;
insert into public.timetable_rooms values('R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS','aef6a6d5dd94c87418a0126f','BLOCK 9 LEVEL 2 FOOD TECHNOLOGY','parsed') on conflict do nothing;
insert into public.rooms(id,building_id,name,type,capacity,floor,is_active) values('HIBISCUS HALL@DCTATM@UTS@CLASS','9374a5ed-aad6-55a8-9f43-1be00733265c','HIBISCUS HALL','CLASS',150,null,true) on conflict do nothing;
insert into public.timetable_rooms values('HIBISCUS HALL@DCTATM@UTS@CLASS','HIBISCUS HALL@DCTATM@UTS@CLASS','aef6a6d5dd94c87418a0126f','DCTATM','parsed') on conflict do nothing;
update public.rooms set is_active=false where id in ('R001','R002','R003','R004','R005','R006');
update public.buildings set is_active=false where id in (select building_id from public.rooms where id in ('R001','R002','R003','R004','R005','R006'));
insert into public.timetable_schedules values
('35902c357f3b7eeb614e13cf','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,840,1020,'ETF 3513','G01'),
('871e8fd3170fd07b68188e26','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,540,720,'ETF 3583','G01'),
('8ebb488b6a779e453bc44513','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,840,1050,'MCM 4313','G01'),
('faa7645655a3b1adbe3e9039','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,480,660,'ETF 3484','G01'),
('0ba6f26c59ba2cc1d9a7c35f','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,780,900,'ETM 3213','G01'),
('49088e9021a473929b1bba38','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,900,1020,'ETM 3452','G01'),
('922d7939771a29e4f564d99f','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,540,720,'ETF 3413','G01'),
('197dee37fe6396806ab27590','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,720,840,'ETM 3323','G01'),
('f58b5f78b947c954d8d23ef4','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,960,1080,'EEE 3873','G01'),
('3703a25e571230dd834df9c4','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,480,600,'ETM 3343','G01'),
('635f774c26c6aff7cf2cc53f','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBB 3733','G01'),
('283f6df676709d2427b57815','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBB 3743','G01'),
('b04b50096fb28f66c2868f7e','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBM 3913','G01'),
('936300f35d37f0a3eb577d6d','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBM 3923','G01'),
('2f859d48372d30c7d0c31b88','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MTM 3293','G01'),
('6a1798e045e7f113af84ae66','DISCUSSION ROOM 2@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MTM 3323','G01'),
('777f17d75d2fbc9a056e7e8c','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,480,660,'ETF 3453','G01'),
('0786678f7c6069370ffc6cef','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,840,1020,'ETF 3573','G01'),
('9dfb91a34b758afcf070b9d3','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,540,720,'ETF 3563','G01'),
('eee43013294599275a6f7ce3','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,780,960,'ETF 3523','G01'),
('3f6814861ad2a6771ada4f9f','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,960,1080,'ETM 3333','G01'),
('654b8b51c63be3cb0b6e6889','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,540,720,'MMB 4213','G02'),
('4272b58fd80916340f9cdb86','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,840,1050,'MCM 4424','G03'),
('1bd7e09644b1a53cdbf2e69c','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,540,720,'ETF 3613','G01'),
('221d71a10ab25e787b0b92a7','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,780,960,'ETF 3443','G01'),
('7d7ba72f016e984c9bc36b5f','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,960,1080,'ETM 3343','G01'),
('f7ff5b261c2cc9de0490a76b','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,540,720,'MMB 4243','G02'),
('d1c5dcf1149162557a1df6cb','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBM 3143','G01'),
('9332b81653de8194c904f4e8','DISCUSSION ROOM 3@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,870,1050,'MBM 3142','G01'),
('ef8d2d791f7eaa719ae9bd39','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,780,900,'ETM 3333','G01'),
('e5d7bdbcbaae461b28bc2dcf','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,900,1080,'ETM 3123','G01'),
('dbde77c7e5cb43638335cdce','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,480,600,'ETM 3323','G01'),
('292d41647ab9d11d85624c78','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,600,780,'MPM 4113','G01'),
('613c1bc193ef419e2c1ee7fc','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,780,960,'ETF 3433','G01'),
('8b7bc2923f73707ce47f5647','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,480,660,'ETF 3124','G01'),
('5f4b2262d4d295640e53d287','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,840,1020,'MBM 3413','G01'),
('87985a83002a7498acb1fc35','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,540,660,'CMD 3516','G01'),
('e70ae8b674627ff42a723594','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,660,840,'MPM 4313','G01'),
('03cfa53d4016cd932758b1ef','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,840,1020,'CMD 3353','G01'),
('99c1e55a90657663220ce425','DISCUSSION ROOM 4@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',5,540,720,'MPM 4323','G01'),
('198c8e5fc3a57b897b4dc663','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,480,600,'ETM 3213','G01'),
('53cb4850f3b586b342bf234b','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',1,840,1020,'CMD 3133','G01'),
('2118a30e593b68ddecea0697','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,480,660,'ETM 3113','G01'),
('832891ce17724cad02bbf426','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',2,840,1020,'CMD 3313','G01'),
('6466c7db583d364957b4669e','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,540,720,'ETF 3643','G01'),
('7de84ab542e0c4f5d1121807','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',3,840,1020,'ETF 3623','G01'),
('305bbf58489f4700099e5084','DISCUSSION ROOM 5@ACADEMIC RESOURCE CENTRE LEVEL 1@UTS@DR',4,840,1050,'UCS 4713','G02'),
('db24a0941d481076476e4017','LTC@BLOCK@UTS@THEATHER',1,960,1080,'CSS 3613','G01'),
('a124c422ea38a67e3eec57b5','LTC@BLOCK@UTS@THEATHER',3,1020,1200,'MBC 3183','G01'),
('741a646c50e637bb35821650','LTC@BLOCK@UTS@THEATHER',4,1020,1200,'MTM 3143','G01'),
('a043b907a192b51440ed2f88','LTC@BLOCK@UTS@THEATHER',4,1200,1320,'UCS 3162','G01'),
('081eeead72500b07ad93c263','LTC@BLOCK@UTS@THEATHER',5,480,660,'MTM 3933','G01'),
('8be3228d74c8d8e6022788c0','LTC@BLOCK@UTS@THEATHER',5,870,1050,'MTM 3123','G01'),
('be304891f7306a1a4711818c','LTC@BLOCK@UTS@THEATHER',5,1050,1170,'UCS 3162','G02'),
('795e40dd2a39ead49acb1fd2','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,480,600,'ETF 3113','G01'),
('df7e9a15eaa923a4b814ca8e','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,600,720,'ETF 3473','G01'),
('602f09257cc14db4a6ceb9c1','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,720,840,'EEC 3313','G01'),
('987bf1d792a88c4ee6385434','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,840,960,'EEE 3163','G01'),
('851c8029cf0dcd43626a8ae9','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,1080,1200,'CSS 3933','G01'),
('c5b1c55dcb1c23afc0fb5737','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,480,600,'CSS 3413','G01'),
('bc445733963fa3c656cf2139','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,660,780,'CSS 3413','G02'),
('7ce52ec523c4fb247418b752','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,780,960,'ETF 3213','G01'),
('e9484d9682890e15cc0de653','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,960,1080,'CSS 3453','G02'),
('024b6c6b255708a1466edb71','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,600,780,'ETF 3143','G01'),
('0532fcdf58cef5aa7cbecbe7','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,780,900,'EEM 3113','G02'),
('9d669f0336cf1719a7364ec6','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,1020,1200,'ESH 3563','G03'),
('22a855a2187257e616af0c2a','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,780,900,'EEM 3113','G02'),
('90a014a0cd66a1744357de60','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,600,810,'BSP 3123','G01'),
('8c02586850b3599bce63f931','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,1080,1200,'CSS 3233','G01'),
('9e8de2ed9e954742e4ed05c1','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,600,810,'BSP 3123','G01'),
('7b02fcbbcba4890b130573eb','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,480,600,'EEM 3323','G01'),
('361c72d51876401f96b74ab2','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,600,720,'EEE 3883','G01'),
('3a75c53501b60d1c44fbca46','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,870,1050,'EEM 3373','G01'),
('215a0e888583735d792ef81d','R111@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,870,1050,'EEM 4323','G02'),
('81391cece58976fbd8404b7e','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,480,660,'ESH 3213','G04'),
('057e43aee82c342f8f266dff','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,660,780,'EEM 3432','G01'),
('07cb1e21bc6a1ed1f6e4e135','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,840,1020,'ETF 3013','G01'),
('44e8e7375fc49273fdad6b2a','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',1,1020,1230,'BSQ 3363','G01'),
('f08eca2224cb5b8fe04f140d','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,480,660,'ETF 3324','G01'),
('d188a89f5d291370ea0eba1d','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,660,780,'EES 3653','G01'),
('ddc1325744cd254a6621f486','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,840,1020,'MTM 3453','G01'),
('a54426fbe2c0787024698034','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,1020,1140,'EEC 3453','G01'),
('634414dfa44a950a15faf24f','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,480,660,'ETF 3324','G01'),
('5720ed1d1f4c518651648d8c','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',2,660,780,'EEC 3653','G01'),
('19b8d518fd92d6bd2df33e0b','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,480,600,'CSS 3172','G01'),
('14e77b005e37da103dfb9736','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,600,780,'ETM 3143','G01'),
('75b5f48bbe955f3c2ced4b7a','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',3,780,900,'EEE 3413','G01'),
('9003fc9430cefce92b80f98d','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,600,660,'EEC 3913','G01'),
('8302d8b387df9855b307775f','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,660,840,'ESH 3163','G02'),
('e28a0f8b5cab33024f2d78e5','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,840,960,'CSS 3153','G01'),
('c583a6c79db3964e621dc2a0','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,960,1080,'MPU 3312','G01'),
('41d30d715eff2792eb6c4fd2','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,1080,1260,'MTM 3483','G01'),
('ad446a60b51ed8270d9f23b4','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',4,600,660,'EEC 3923','G01'),
('27ac557a41ebc3f788017cc0','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,480,600,'CSS 3513','G01'),
('c0701e1df0a25a9ddbc41141','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,870,1050,'CSS 3714','G01'),
('68f7a9346c2181089672a8e4','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,1050,1170,'EEE 3433','G01'),
('4811abdcb308f2c94fb2e324','R112@BLOCK 1 LEVEL 1 CIVIL ENGINEERING@UTS@CLASS',5,870,1050,'CSS 3714','G01'),
('e11c9ebf6ead76169c9e8668','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,480,660,'ETF 3033','G01'),
('a32af33576c5b17bad13e835','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,660,840,'ESH 3563','G04'),
('aee52ca26d9264b10cb1bf24','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,900,1020,'EEE 3273','G01'),
('15a109790a5725a45a946e95','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,1020,1140,'EEE 3313','G01'),
('eb1148951552cfa690d11815','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,480,660,'ETF 3464','G01'),
('7023b19e3e8229ca8adb0c2a','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,840,1050,'BSP 3513','G01'),
('cf6c5f2db634bbb82813a255','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,840,1050,'BSP 3513','G01'),
('dbc589dfc81ab9251eff080c','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,480,600,'EEE 3103','G01'),
('d8d42409e44d84382b39afe2','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,600,720,'CSS 3233','G02'),
('688325a81941e73c450da65d','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,780,900,'EEC 3313','G01'),
('28041da6196de56c73b8c1fe','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,1020,1200,'MBE 3023','G01'),
('2933cb288d2b711f62964976','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,1020,1200,'MTM 3463','G01'),
('766a2515892e81368902cb7e','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,480,660,'ETF 3134','G01'),
('19dc3eef3f828a56ac331376','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,660,780,'EEM 3153','G01'),
('bbd771367347c1ac8473b010','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,780,900,'EEC 3413','G01'),
('9cb994bfc6a1fc994b3d850a','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,480,660,'ETF 3134','G01'),
('31cf7d0da930187d6939c81d','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,480,660,'ESH 3113','G04'),
('00ea802b435dabfdc24c40d3','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,660,720,'EEM 3343','G01'),
('613a885a295bde3faab70cae','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,870,990,'EEC 3443','G01'),
('77909d7ea9268676de98e49f','R121@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,990,1110,'EEC 3543','G01'),
('d90ad174b5b7b2706ff649b6','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,480,600,'EEM 3453','G01'),
('21cd7ec781d8146619756e75','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,660,780,'ESH 3234','G01'),
('291e792d2dd19a0bd50a6894','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,780,960,'EEM 3243','G01'),
('7a751c978001d3eb7b6f54b6','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,960,1140,'EEC 3533','G01'),
('8f05239a3feaec609cb45502','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',1,480,600,'EEM 3483','G01'),
('099f9acce8865697f103e627','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,480,600,'CSS 3613','G02'),
('e6d54314d5bd7b2bfdd93382','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,600,780,'EEC 3213','G01'),
('f75de231fd3387f6dc7d1d04','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,840,1020,'ESH 3213','G01'),
('c39eda44a781110358bdff73','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,1020,1140,'EEE 3203','G01'),
('20c86af9a558876648547aa8','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,600,780,'EEC 3213','G01'),
('43084e67942147eb5c9a8561','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',2,1020,1140,'EEE 3243','G01'),
('717da18f8b8d00afacfbddfc','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,480,600,'CSS 3213','G01'),
('edc8f88652a704cc8b4b3b0a','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,600,810,'BSP 3653','G01'),
('0ef2a076c3efa5e6951314c6','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,840,960,'CSS 3523','G01'),
('bdd12efaffe630f1aea992c6','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,960,1170,'BSP 3143','G01'),
('bb1cee4f23955aa7ba266c27','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',3,960,1170,'BSP 3143','G01'),
('e4bf1e654398c3c7b294f6ef','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,480,600,'EEM 3453','G01'),
('91edf3155a858c9cd8b0d4c3','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,600,810,'BSP 3333','G01'),
('24b94a72d17ec8b458733503','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,840,1020,'ETF 3314','G01'),
('5907af526625f371f23437e1','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,480,600,'EEM 3483','G01'),
('68a68c6653dc9309dd9601bd','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,600,810,'BSP 3333','G01'),
('01d3a2feea798ddc6b594375','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',4,840,1020,'ETF 3314','G01'),
('824f12a6aa06d5587f9c7e1d','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,480,660,'MBB 3813','G01'),
('3be9263979ac5f662e82fede','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,870,990,'EEM 3333','G01'),
('1926276e7c557d519766316a','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,990,1170,'ESH 3243','G01'),
('25811e5e5f3240cb386e7ee0','R122@BLOCK 1 LEVEL 2 CIVIL ENGINEERING@UTS@CLASS',5,480,660,'MBM 3613','G01'),
('2b0ca04b67ffd2d608f533fc','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',1,480,660,'MBC 3233','G01'),
('65c1277594cc50c18c997aec','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',1,660,840,'MBC 3413','G01'),
('a15ca52a42fe4534fc21639a','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',1,840,960,'EEC 3653','G01'),
('5111e40caa3370b9d9c90c6a','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',1,960,1140,'MBC 3143','G01'),
('a153f56abeb62b2cf9b9a6f4','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',1,840,960,'EES 3653','G01'),
('d289106ec73aff8f7f46cb84','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',2,480,660,'MBC 3573','G01'),
('b87fd974b8671809d610c8aa','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',2,720,900,'MBC 3323','G01'),
('e6ad51a40a764ed0b0bfef64','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',2,900,1020,'EEE 3233','G01'),
('824df9d6f93ebbd8be0eae44','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',2,1020,1230,'BSQ 3713','G01'),
('0dd6a03baec1932eeca25515','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',3,600,720,'EEC 3723','G01'),
('6979d6970d051c0fd9b14293','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',3,720,900,'EEE 3712','G01'),
('c3fafc11a6706cf11c384aac','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',3,1020,1230,'BSQ 3323','G01'),
('0ff28ffb32d38e3161f355b8','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',3,720,900,'EES 3512','G03'),
('a20526f32aea6789b1800b4e','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',4,600,720,'EEE 3163','G01'),
('2487fb90d1c1b8911559dfcb','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',4,720,900,'MBC 3213','G01'),
('8fc2aa56b393bb7b3621c2cd','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',4,1020,1200,'MTM 3373','G01'),
('b8401bff16bead45872a20bc','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',5,480,660,'MTM 3423','G01'),
('ea00ee49ebf1dfdbc1d19efb','BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS',5,660,720,'CSS 3632','G01'),
('71095b7859fa5ba37169fc1d','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',1,480,660,'EES 3622','G03'),
('0e0617ebd697fd4101009f46','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',1,900,1020,'EEE 3193','G01'),
('46260b950afc11bdb8db0d4e','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',2,480,690,'BSP 3533','G01'),
('243c9962a7f7801b129710c3','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',2,900,1080,'EES 3632','G02'),
('89abe3867e641a4a9deb16be','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',2,1080,1260,'MBC 3853','G01'),
('aa3ab6e062a45aba17a6eab2','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',3,480,660,'EES 3622','G01'),
('7566c93f110adc72e2514a47','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',3,840,1020,'EES 3632','G01'),
('139a575985d5d8e846dfd5cc','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',3,1020,1200,'MBB 3123','G01'),
('334c51da7215cb08e47ab10f','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',4,480,660,'MBC 3293','G01'),
('dd85c876e57bb1d1c0021073','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',4,660,780,'EEC 3413','G01'),
('9bd7d7e4711fb34ffedd1b3d','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',4,780,900,'CSS 3113','G02'),
('53deade437fb4396793ad217','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',4,900,1110,'BSP 3313','G01'),
('4e54de1ee2a437c197a302c6','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',4,900,1110,'BSP 3313','G01'),
('639f8f5902573173d9d6016a','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',5,480,660,'EES 3632','G03'),
('85a384fe08cfb25b5c1d9ce1','COMPUTER LABORATORY 5@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@COMP LAB',5,870,1050,'MTM 3473','G01'),
('551f4707ec69c8ab1cf0bd68','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,480,600,'EES 3663','G02'),
('efec1017e1c05864e86b4d5c','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,720,840,'EEC 3723','G01'),
('f834074eb02ca0638c10b27e','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,900,1020,'EEE 3153','G01'),
('57127ce4f06e2f001ebb7f28','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,1020,1140,'EEC 3613','G01'),
('78ca3138df588d9a7ce218d3','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,480,600,'EEC 3663','G02'),
('0dc8af2af6949efc98e7d629','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,480,600,'EEE 3243','G01'),
('ac9395956733d9fe6b575ad9','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,600,780,'EEM 3133','G01'),
('a14186796c8d3a37a7b35341','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,840,1020,'ESH 3443','G01'),
('b96406e359e9b9631092ad5d','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,1020,1200,'MTM 3193','G01'),
('fc1942593fd355ac9d64e036','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,480,600,'EEE 3203','G01'),
('e6b94a2aeab3819a453b52bf','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,1020,1200,'MTM 3193','G01'),
('737b0e2e12d613932d12dcb0','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,480,660,'ESH 3133','G02'),
('ad4ddf841edd1451a11e8aa1','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,660,840,'MTM 3313','G01'),
('3a70e8c9da2a105fb3f1a170','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,840,1020,'ESH 3453','G01'),
('c9e21ef7e7fabb8f53ba41d1','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,1020,1140,'EEC 3323','G01'),
('f8c765f3c41d6795cf5c382a','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,480,600,'EEE 3323','G01'),
('65428beacc6f305e5132ec2b','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,660,840,'EEC 3512','G01'),
('9a92acfd49c7139948e6dd5f','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,840,1020,'ESH 3193','G01'),
('562394b968d12576f342cce6','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,1020,1200,'MTM 3343','G01'),
('bdbe9a036fa7ff15f10eae74','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,480,600,'EEE 3333','G01'),
('62ebb4e11208f1e6ab911e84','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,480,690,'BSP 3833','G01'),
('dce72898ab778eaf3a2e2e1c','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,870,990,'EEE 3233','G01'),
('a685101ad38b754c1649fd03','R221@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,480,690,'BSP 3833','G01'),
('5e1bfc43b452ddb7b8eb29d7','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,480,600,'CSS 3523','G01'),
('c933ccc06c1dc33b69635d81','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,600,780,'EEM 4513','G01'),
('b2897dde8b7f30806adf2a09','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,780,960,'MTM 3023','G01'),
('1d96ff67471ce463e9449dfd','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,480,690,'BSP 3223','G01'),
('80e9715ef5621daffe4fed69','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,720,840,'CSS 3993','G01'),
('d526aebd8de637b266a23ec7','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,840,1050,'BSP 3143','G01'),
('c8a5b8901314f28817660f65','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,840,1050,'BSP 3143','G01'),
('b47fb884ac38a2892e4d2e0e','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,480,660,'ESH 3333','G01'),
('1ceb3bbd92110666baaede4a','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,660,780,'EEC 3223','G01'),
('42eed19833ac104fb351fab6','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,840,1020,'MBC 3553','G01'),
('ecfb0d2ce3b70354e6cfcaae','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,1020,1200,'ETM 3313','G01'),
('e311ef367769f6e68326eb1c','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,480,660,'ESH 3333','G01'),
('6c3b448307d9c9e329780f68','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,1020,1200,'EEM 3313','G01'),
('14e570c17e648ef4cf62ea4a','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,480,660,'ESH 3243','G03'),
('54b2828fa63f59303c48d978','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,660,900,'EEC 3823','G01'),
('bf8b8b56c1792fe6b143d07b','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,900,1080,'MBB 3463','G01'),
('c3a3126cd353c056f3831f8a','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,1080,1200,'CSS 3933','G01'),
('7707c9049fb2a21450c117b1','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,480,660,'ESH 3553','G03'),
('f1ada6612defbcadc7ce697c','R222@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,870,1050,'MBM 3743','G01'),
('36636d88f6ef7487d207dfec','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,480,600,'EEC 3663','G03'),
('df9eba62e235e3ffc28f7971','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,780,960,'MBB 3353','G01'),
('576d54758e5d679c61b85b22','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,960,1170,'BSP 3433','G01'),
('0cd00b702647a92ed26f2640','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',1,480,600,'EES 3663','G03'),
('e023eacad35f2f7d2cb58a1f','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,480,600,'CSS 3453','G01'),
('88a14f7d0fa7fcd218f4c515','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,600,720,'EEC 3543','G01'),
('1a5bb63d5a3a8290356eb399','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,720,900,'MBB 3333','G01'),
('e7330ef780f888f42a1b3710','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,900,1020,'EEC 3153','G01'),
('96959e7769e2ad31531f435d','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',2,1020,1140,'EEM 3223','G01'),
('0d752e6c289b666451ee182d','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,480,600,'EEC 3113','G01'),
('90c0f3d74b88f667228bf13b','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,600,780,'MBC 3253','G01'),
('92e0195fee76b1c9d7fad596','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,780,900,'EEM 3113','G01'),
('8398e8190cd3e1ac9f272a57','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,900,1080,'MBB 3433','G01'),
('3b65230886625fb45de71396','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,1080,1260,'ESH 3413','G01'),
('fc4765efa939431591e05274','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',3,900,1080,'MBM 3333','G01'),
('ae1e018930825b5bbfa08343','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,480,600,'ESH 3532','G01'),
('8a8906d640522616b50d282b','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,600,720,'EEE 3263','G01'),
('3948def663e916095ff2e790','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,720,840,'EEM 3113','G01'),
('5a998a6ec7cc362a41c68c11','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,840,1020,'MBM 3753','G01'),
('f30c82f83a73454058240309','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,1020,1200,'MBC 3343','G01'),
('561f54d7f0affa1d3daae1e1','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,480,600,'ESH 3532','G01'),
('dd771aa773b9463fa8eb4910','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,600,720,'EEE 3293','G01'),
('86fa05b36db837ec8a0cc2ea','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',4,840,1020,'MBB 3253','G01'),
('04ae79dc7d154b4dee5e84b0','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,480,660,'ESH 3183','G01'),
('9325c5010cabd2dacd259a10','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,870,1050,'MBC 3433','G01'),
('d487644267382c025caeee16','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,1050,1170,'EEE 3203','G02'),
('ad5bda2eb97cf4ad83ebfad5','R223@BLOCK 2 LEVEL 2 ELECTRICAL & ELECTRONICS@UTS@CLASS',5,1050,1170,'EEE 3243','G02'),
('4ce4fb95de7f4fa0e8894a99','LTA@BLOCK 4@UTS@THEATHER',1,600,720,'CSS 3423','G01'),
('aaa63124f19d9832e3f9f5f9','LTA@BLOCK 4@UTS@THEATHER',1,1020,1260,'ESH 3544','G01'),
('212dc1761facbf95b71dbcc7','LTA@BLOCK 4@UTS@THEATHER',2,900,1080,'MBM 3313','G01'),
('6922665a499ffd82c882deaa','LTA@BLOCK 4@UTS@THEATHER',2,1080,1260,'MPU 3193','G01'),
('32f6440e478b4e68d9c32f5c','LTA@BLOCK 4@UTS@THEATHER',2,900,1080,'MBB 3423','G01'),
('784d87ce2bf96b57b12fe720','LTA@BLOCK 4@UTS@THEATHER',3,1140,1260,'MPU 3322','G02'),
('86699b42fdc7f06c457e0c12','LTA@BLOCK 4@UTS@THEATHER',4,480,660,'MBC 3563','G01'),
('3dfe93f6fd7dab9bf2a7d253','LTA@BLOCK 4@UTS@THEATHER',4,1020,1140,'CSS 3513','G02'),
('c4172cd54a202af1f49c45fc','LTA@BLOCK 4@UTS@THEATHER',5,480,660,'MTM 3133','G01'),
('bb7adcb30555160ef29615b8','LTA@BLOCK 4@UTS@THEATHER',5,870,1050,'MBC 3713','G01'),
('6b3c46cd9d943c7cc8e1db24','LTA@BLOCK 4@UTS@THEATHER',5,1110,1230,'MPU 3212','G02'),
('5fda258f0ca402232cbfe5e7','LTA@BLOCK 4@UTS@THEATHER',5,480,660,'MBB 3133','G01'),
('6119cabc2f7ad9b4fd7c8b75','LTB@BLOCK 4@UTS@THEATHER',1,1020,1200,'MBB 3923','G01'),
('b10436bb9d90ec533a729a48','LTB@BLOCK 4@UTS@THEATHER',1,1020,1200,'MBM 3733','G01'),
('5b38722a146b468e5b72679c','LTB@BLOCK 4@UTS@THEATHER',2,780,900,'CSS 3163','G01'),
('2265c61b466eb1c0edfd2904','LTB@BLOCK 4@UTS@THEATHER',2,900,1020,'CSS 3113','G01'),
('57189a37cbc3c3b47f0a0545','LTB@BLOCK 4@UTS@THEATHER',2,1080,1260,'MPU 3193','G02'),
('e5f445cd04dc54af7b17729b','LTB@BLOCK 4@UTS@THEATHER',3,1020,1200,'EEE 3683','G01'),
('a9603f87b366d20fa8166c9d','LTB@BLOCK 4@UTS@THEATHER',3,1020,1200,'EEE 3612','G01'),
('324c505a1aec6d8c1c1fae6d','LTB@BLOCK 4@UTS@THEATHER',4,1020,1200,'ESH 3423','G01'),
('b16f54f8d66612e19f1246d3','LTB@BLOCK 4@UTS@THEATHER',5,480,660,'MBC 3203','G01'),
('35d4fb4e06561c324905d055','LTB@BLOCK 4@UTS@THEATHER',5,1050,1230,'MPU 3183','G02'),
('7aecdcfe2986d041a106feee','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',1,480,600,'EEE 3413','G01'),
('9575afdbe38a36c81474fa83','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',1,600,720,'EEE 3823','G01'),
('8ad2d4e17c3708dadd222405','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',1,780,960,'ESH 3253','G02'),
('1f26fab39d40b483636cc37d','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',1,1080,1200,'EEM 3323','G01'),
('274de33c002848648ac9bf3e','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',2,480,750,'BSQ 3154','G01'),
('9f97c2f4d56231a8522c2c17','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',2,840,1110,'BSQ 3154','G02'),
('cc32f77cff423643322bf5a8','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',3,480,690,'BSP 3833','G01'),
('529384fb6d149e55e73de3dd','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',3,780,900,'EEM 3232','G01'),
('8738227ee07b9556ca2ff64a','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',3,900,1020,'EEC 3443','G01'),
('5a543fc736a23eb9f2b0e488','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',3,1020,1140,'ESH 3234','G01'),
('8695047c9f717aa80d1c553b','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',3,480,690,'BSP 3833','G01'),
('ad80e6c699fc60c12cd7dd2a','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,480,600,'EEC 3113','G01'),
('7ea321afaa7692f0fdeaee5d','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,600,720,'EEE 3433','G01'),
('ad74b31cdcb480068eeee91c','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,720,900,'ETF 3023','G01'),
('aae22d9b7d5ed7006de22a74','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,900,1080,'MBC 3453','G01'),
('3ab6fd199525a82c1bc0770c','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,1080,1200,'EEE 3223','G02'),
('357c7cb29bc93e8999eb7232','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',4,1080,1200,'EEE 3253','G02'),
('d39a089f7b0a3c81e63a2f0f','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',5,480,600,'EEC 3353','G01'),
('05c6173291299e48a9239498','R412@BLOCK 4 LEVEL 1 BUILT ENVIRONMENT@UTS@CLASS',5,870,1050,'EEC 3332','G01'),
('8dd8387716650daad3c03e93','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,480,660,'ESH 3143','G02'),
('5c710b83a2bf4a4a6222ac6a','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,660,780,'EEC 3423','G01'),
('3a6ebdac04961818531c3c62','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,780,900,'CSS 3172','G01'),
('6bde449f182c7e6f27ae2fb3','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,900,1080,'EEM 3523','G01'),
('caca77c028e9f76df1128d69','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,1080,1200,'EES 3663','G01'),
('4f74787040b47244dae55de8','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',1,1080,1200,'EEC 3663','G01'),
('8aa212376f80830b359bbb41','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',2,480,750,'BSQ 3164','G01'),
('3e53cfe5be8269f2c3d2927c','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',2,780,900,'EEC 3143','G01'),
('7e3eaa97bb6d77b31237c3ff','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',2,1080,1260,'ESH 3523','G02'),
('67ca27b79cc4c80f6ad700f8','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,480,600,'EEM 3512','G01'),
('f628ea9c6ba0d10ddd535d80','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,600,720,'EES 3552','G01'),
('e2a05f2c68e048041455c69c','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,720,840,'EEM 3512','G02'),
('7127788fc0adeb22e1655dae','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,840,1020,'EEM 3343','G01'),
('f68818340b57e59ee10c8749','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,1020,1290,'BSQ 3334','G01'),
('688d6c8d61ce845493ff2cbd','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,480,600,'EES 3512','G01'),
('5bcffd7ba7972866fbac1861','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,600,720,'EES 3552','G01'),
('8c711af8e03c06f72572854d','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,720,840,'EES 3512','G02'),
('446af7fabafc9d5ae535c996','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,600,720,'EEC 3552','G01'),
('e5d3490c40ba3028ba0d9b28','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',3,600,720,'EEC 3552','G01'),
('5528f0888006c9aeb8908a58','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',4,480,690,'BSQ 3123','G01'),
('e3c2114bce657f9907e50213','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',4,720,900,'MBC 3543','G01'),
('4ab5bb3105a4ce21f4d9ae55','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',4,900,1080,'EEM 3613','G01'),
('f9e22c6114d3d16dec071f0e','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',4,900,1080,'EES 3613','G01'),
('735b98ee338065b0452b6c0b','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',5,480,660,'EES 3672','G02'),
('39af2ea316536ae28d08ec77','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',5,870,1050,'MBB 3183','G01'),
('0ec93b6d15de384517f53e0c','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',5,480,660,'EES 3672','G03'),
('7b5261f8ee2a1f7561783144','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',5,480,660,'EEC 3672','G02'),
('4e9f0c0e8df1080d33dc2c8a','R501@BLOCK 5 GROUND FLOOR MECHANICAL ENGINEERING@UTS@CLASS',5,480,660,'EEC 3672','G03'),
('989a99eca77becccec68e319','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',1,480,750,'BSQ 3354','G01'),
('e3f53ce84e66099efa897d5b','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',1,780,990,'BSP 3613','G01'),
('a3d53fbcc1f25292e9d3774c','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',1,1020,1230,'BSP 3724','G01'),
('10298e84d080ca07d7cb9767','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',1,480,750,'BSQ 3354','G01'),
('86e288ea0f37de7d4692c5bb','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',2,540,720,'BAI 3423','G01'),
('6f17ff363682f456dca1904e','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',2,780,1020,'BSQ 3822','G01'),
('9daf82b0a63d9c449dbdc7a9','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',2,540,720,'BAI 3423','G01'),
('6b8fc5f327d037164760fe82','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',3,480,660,'BSA 3323','G01'),
('b628d82f8af80a6e4153c10c','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',3,840,1020,'BSA 3333','G01'),
('cfb59056c05204bcc75c5dae','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',3,480,660,'BSA 3323','G01'),
('4a8f1c9274a17dd69b1cf4d8','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',4,480,690,'BSQ 3813','G01'),
('715af4f607e7d098a1454f70','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',4,780,990,'BSQ 3813','G02'),
('7ad6587bcd300660ddbdbd29','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',4,1020,1230,'BSQ 3123','G02'),
('550b99e83cbeb4f0ab0f11e8','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',5,480,690,'BSP 3643','G01'),
('ed138fe758449ed1781f863a','SBE COMPUTER LAB@BLOCK 5 LEVEL 1 BUILT ENVIRONMENT@UTS@COMP LAB',5,870,1080,'BSQ 3353','G01'),
('71dfada576a517d36c6653a0','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',1,480,690,'BSQ 3113','G01'),
('05630fa7f0484bbdd13bbd51','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',1,900,1020,'EEM 3333','G01'),
('568bba0b1e78b0da2ac94b40','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',1,1020,1230,'BSQ 3573','G01'),
('25753eaf32426ccb13be07da','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',1,1020,1230,'BSQ 3573','G01'),
('fdb8217a4cafc292875f641d','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',2,480,600,'EEE 3103','G01'),
('f485c5a21dea214a48daef81','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',2,600,780,'MBC 3273','G01'),
('c88f5507de69fce6a83d4c74','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',2,780,990,'BSP 3213','G01'),
('b2cf0e34cd336878b5bf0e64','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',2,1020,1140,'EEE 3413','G02'),
('55b78dbdb6f046576950ed86','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',2,1140,1320,'MBC 3813','G01'),
('7c229873fb44141444faa5c4','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',3,480,660,'MBC 3423','G01'),
('183bb79d1b6dc2700ae60297','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',3,660,840,'MBC 3263','G01'),
('7894952aaf8531ce8ca6fa38','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',3,840,1020,'EEM 4523','G01'),
('a861806fa38d13743390c043','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',3,1020,1140,'CSS 3613','G01'),
('82487aa867e40cb066cc1445','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',4,480,690,'BSQ 3523','G01'),
('9ca825896d1d6f5c356b537b','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',4,720,840,'EEM 3113','G02'),
('7fe8f3f4ea466542976cb8f3','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',4,840,1050,'BSQ 3523','G02'),
('0ce1e33e95375dac81c3d958','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',4,720,840,'EEM 3113','G02'),
('ac35fbe369827542e81bfedd','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',5,480,660,'ESH 3513','G01'),
('09047654363bb134ef74b493','R511@BLOCK 5 LEVEL 1 MECHANICAL ENGINEERING@UTS@CLASS',5,870,1080,'BSP 3113','G01'),
('19566eda0990a07ed777fd22','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'ESH 3113','G03'),
('6dd3dca64734619b28987808','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,720,840,'EEE 3133','G01'),
('4916d4329d46985f16d399ec','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,840,1020,'MBC 3583','G01'),
('8c9c78a5bce441555938869b','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,1080,1290,'MCM 4614','G04'),
('1c321387e3a89b50b576a59f','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,660,'ESH 3143','G01'),
('00624781c9b319ad7b3f885b','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,660,840,'MBM 3783','G01'),
('a8356aaddc94f448fc525024','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,840,1020,'MBC 3333','G01'),
('b3f8feda87efbb3c0eddc93c','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1020,1230,'BSQ 3443','G01'),
('429ab2e53a9884e2f24d18ba','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,480,660,'ESH 3113','G01'),
('9478b7a6a01c5777ee57d2ce','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,660,840,'ESH 3173','G01'),
('307da7d060abc310b5d1a10a','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,840,1080,'EEC 3914','G01'),
('f91196f7a53292a1b55e7696','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,1080,1200,'CSS 3953','G01'),
('8eb65f19202be3d5a68c9420','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,480,600,'ETM 3552','G01'),
('141e47502faab945eb2684ad','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,840,1080,'EEC 3914','G01'),
('b94a7f4cdefff12ca4dd20c9','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,480,660,'ESH 3553','G04'),
('74bf12f8eb15e19dadca45f1','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,660,780,'EEC 3663','G02'),
('259ef2da91f6a08405d591b0','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,840,1050,'BSQ 3563','G01'),
('7b7f5d4c33b2db8b2a44e4aa','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1080,1290,'MCM 4523','G06'),
('27346148bf669811000cf002','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,660,780,'EES 3663','G02'),
('59c9aa4a8f8d303cd21e7d86','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1080,1290,'MCM 4523','G06'),
('e52d4aa97fda0a3e36f647a0','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,660,'MBM 3773','G01'),
('1937976cab42ba11f57134ef','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1050,'MBC 3533','G01'),
('48650d43821d4de136bf09b2','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,1050,1230,'MBM 3343','G01'),
('eba280fc3bcf7f89b6fb3e0e','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,750,'MCM 4533','G07'),
('95b13b4fd519e577ea38d8bc','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1050,'MCM 4513','G05'),
('4f0795175e86f1a4fde8144c','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MMB 4213','G01'),
('444480ba01e3417982d9c1a2','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MMB 4213','G01'),
('4320f9a8d53ecac894ad571a','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MPM 4123','G01'),
('077185a5ccac0e62c6c23be2','R701@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MPM 4123','G01'),
('62f5fa1cede2df729ff0a6e0','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'MBB 3343','G01'),
('4dc7e333b6bd39f604e8e2cc','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,660,780,'EEC 3133','G01'),
('84595f693e53fd0498133128','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,780,960,'ESH 3253','G01'),
('5b58bf902a41e5f5951c9c4e','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,1020,1140,'EEM 3153','G01'),
('30238ae9aa4b1b04ffb6642a','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,660,'ESH 3243','G04'),
('0051f9bce5519aebdc7f84f7','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,660,900,'MTM 3484','G01'),
('24fb8ca50fc5664e70ace9c3','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,900,1020,'EEE 3123','G01'),
('374541f41c227b6558a79407','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1020,1290,'BSQ 3174','G01'),
('dfe0447eb12cb1003031bdbe','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,480,660,'ESH 3213','G02'),
('1ec6950b2acbbc9e9032cd6e','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,660,900,'MTM 3004','G01'),
('0068ea9f7ee67b8a42fd6925','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,900,1080,'MBB 3493','G01'),
('665ff639089ca461966e95f2','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,1080,1260,'MBB 3523','G01'),
('ea665b2a83521d0657856266','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,900,1080,'MBM 3323','G01'),
('f93aaa82f6a7cfae320a18f6','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,480,660,'MBM 3793','G01'),
('63f9e91c50819c27748d7561','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,720,840,'EEE 3183','G01'),
('df0cc387592fe5e680f5f7f8','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,840,960,'EEM 3212','G02'),
('b6d2aac9f85f3f30eb8732bb','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,960,1080,'EEE 3233','G02'),
('80c3be60e2e931b3d9413a14','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1080,1200,'EEC 3423','G01'),
('233c46e2f94bd70f690ecb69','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,660,'ESH 3563','G01'),
('58614e7fea89d7ea9bbbcfaf','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1050,'ESH 3513','G02'),
('ac75b0723f2c8cc4337c0925','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,660,'ETF 3213','G02'),
('360ed1e65a8802bc6a258024','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,720,'UCS 4403','G01'),
('e04534179c7e9a55d612ec67','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1020,'UCS 4403','G01'),
('2474d5ea317b8dbdfcec86f5','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,720,'MMB 4243','G01'),
('67309afa41e5a6d56b21fd54','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1020,'MMB 4243','G01'),
('18466b0603d7b522bf1897a0','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MMB 4323','G01'),
('42cb55ad99e80cace9459cc0','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MPM 4953','G01'),
('47977cb631bd309a1b1400f5','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MPM 4953','G01'),
('d5d35cca6da0463b2fc0d4fe','R702@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MMB 4323','G01'),
('897a069aff40b77364dbc06d','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'MTM 3993','G01'),
('5b6134757c10bee5bd8a8e45','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,660,840,'MBB 3513','G01'),
('a7d7129ef7cb632ee7fbf3da','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,840,960,'EEC 3323','G01'),
('2e1431b9a96ce5b4fc6d4c44','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,960,1080,'EEC 3353','G01'),
('64729f73d9508e3b1285edc1','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,690,'BSP 3833','G01'),
('d614679458356095003dc94c','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1080,1260,'ESH 3163','G01'),
('b1e9cf90ef7c245d98be762d','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,690,'BSP 3833','G01'),
('a46237780732ff7712014001','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,600,780,'MBB 3313','G01'),
('ca3a7f86b8494883d6002527','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,780,900,'CSS 3983','G01'),
('f00155bcc4346870cca7544a','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,1020,1200,'MBM 3723','G01'),
('a0176bb79716cd81a7f1ece8','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,600,780,'MBB 3313','G01'),
('dc392b39a1141d71bf81932a','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,600,780,'MBM 3223','G01'),
('32ca566315a6bd44d73a5d13','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,480,660,'ESH 3553','G02'),
('c591ff4453fcf9036f8ea97b','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,660,900,'EEC 3343','G01'),
('bbf1419870cdbbceecf9a343','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,900,1020,'EEC 3123','G01'),
('26e359ac3ae86e2db4c0022a','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1020,1140,'EEC 3143','G01'),
('93f8bdf435c9bd6f30a6c551','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,600,'EEE 3153','G01'),
('cd26aed86ca0d3a1e592fb75','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,660,780,'MTM 3961','G01'),
('3a412dc0721d49df46c06ffb','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1080,'BSP 3313','G01'),
('e8cd43a7601e4a9d07921531','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,1110,1320,'BSP 3313','G01'),
('c162e8f43f8fb1224de9a707','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1080,'BSP 3313','G01'),
('f958dea16723015fd39a041c','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,1110,1320,'BSP 3313','G01'),
('35bf446da251f64cf7e856b7','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,720,'MMB 4153','G01'),
('1663e00ceef88756221f01c7','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1020,'MMB 4153','G01'),
('d0973954c05a8c5498a71ac4','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MMB 4133','G01'),
('f75f3536f088822b89fb1957','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MMB 4133','G01'),
('be6fc2784b26e7ad8dcf7524','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,540,720,'MPM 4343','G01'),
('94de1136f985899ffc5c4ab0','R703@BLOCK 7 GROUND FLOOR SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',7,840,1020,'MPM 4343','G01'),
('11627ee72472ab42cfb321c3','COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',1,540,720,'CMD 3843','G01'),
('d65ef67aa61e964da94358b6','COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',1,780,900,'CSS 3993','G01'),
('4308fee520eac7e54457dd5b','COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',3,900,1020,'CSS 3313','G01'),
('3f31617ce8b64741c039810e','COMPUTER LABORATORY 3@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',5,600,660,'CSS 3642','G01'),
('cdae9bd2e8678e8f156af9bb','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',1,480,660,'CMD 3113','G01'),
('7112738eb75254906e64490c','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',1,840,1020,'CMD 3523','G01'),
('91423ede747202a0b1107126','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',1,1080,1200,'CSS 3353','G01'),
('a54e38138ac5013a5bc1e2e1','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',2,540,720,'CMD 3833','G01'),
('0b21fedd4ad49633b1444bdc','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',3,540,720,'CMD 3123','G01'),
('5fc6fba6e48d5159ee0cbf2a','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',3,900,1020,'CSS 3353','G01'),
('79156184a0759fe79e134da5','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',4,480,660,'CMD 3343','G01'),
('496097a694eeaec607a5baa5','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',4,660,780,'CSS 3213','G01'),
('737fe0fa45c521f50b52c9db','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',4,960,1080,'CSS 3983','G01'),
('6b4e22bff080d7cd12fe231f','COMPUTER LABORATORY 4@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@COMP LAB',5,600,720,'CSS 3243','G01'),
('ae0ec0f6c337aed21dcb7de4','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'MBB 3323','G01'),
('6959ad4abf5f2ea4f6cbb844','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,660,780,'EEC 3453','G01'),
('8e83c35276c21d6b10d25360','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,780,990,'BSP 3143','G01'),
('83bab98eef047a2c0934ca51','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'MBM 3213','G01'),
('9ddc98f9dfa9b70cfce7e6ed','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,780,990,'BSP 3143','G01'),
('2c504d38d935b581b8ca6da7','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,600,'EEC 3613','G01'),
('4c69e91d9f7b677b1c54922a','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,600,780,'ESH 3433','G01'),
('37f337c704824d178f79e145','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,780,900,'EEE 3823','G01'),
('60d8eb41a24c043c2475906f','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,900,1020,'EEC 3223','G01'),
('6dc14a45f13846818ab28a00','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1020,1200,'MBB 3143','G01'),
('aa3250967e34b2bf06a9c7a3','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1020,1200,'MBM 3123','G01'),
('e7f2aee4fe7e31ce9d91159e','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,480,600,'EEC 3123','G01'),
('3f7a659c16c899efce0caf8d','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,780,900,'EEC 3523','G01'),
('4307c551028c1c7fc130f425','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,1020,1200,'MBC 3893','G01'),
('90446969c3aa0f0a81784c5d','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,480,660,'ESH 3133','G01'),
('6cd21a45404b98de9d7150c4','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,660,840,'MBB 3163','G01'),
('f2654074b90c04591faafa0e','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,840,1020,'ESH 3413','G02'),
('c0d3c741789bc49f48174977','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1080,1200,'UCS 3132','G01'),
('255e7ec20d51004ba945179e','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,660,840,'MBM 3163','G01'),
('7485a849c3d230311af641a6','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,690,'BSQ 3233','G01'),
('b15f4a5e397a48db3f56bca8','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,990,'MPU 3222','G01'),
('08736e663ea80ed7f3615c0f','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,720,'MMB 4223','G01'),
('1975e3c5514b89fdafc847d4','R711@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1020,'MMB 4223','G01'),
('1656df9f91e3d00846b30238','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,480,660,'ESH 3263','G01'),
('49733759df11ff79a1c995ed','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,840,1020,'ETF 3533','G01'),
('a312b23cbaeb6b587b1592b9','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',1,1020,1200,'MTM 3183','G01'),
('5b0b0b06866d3df379e2c478','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,660,'MBB 3933','G01'),
('3c22e80b885ef2cb76196896','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,660,780,'EES 3663','G03'),
('431687a934227191025362ae','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,840,1020,'MBB 3913','G01'),
('dfdfa7e1dc0d1b817c755318','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1020,1140,'EEE 3123','G01'),
('0b6390740b7c7bfff79193cd','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,1140,1260,'EEE 3313','G02'),
('7ce6fabc071e4829e0452764','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,480,660,'MBM 3823','G01'),
('6e8d171a04be8dcc81b244b6','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,660,780,'EEC 3663','G03'),
('eb123ed8774d0b9da616a64a','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',2,840,1020,'MTM 3253','G01'),
('1da523556e3c74692a96ec70','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,600,780,'MBB 3193','G01'),
('4e75055e2a06a831058d7e95','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,840,1020,'ETF 3424','G01'),
('d5e44d7f9f0f939f04461506','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',3,1020,1140,'EEC 3523','G01'),
('ba01ef701af3e53b7db856b1','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,480,600,'EEE 3193','G01'),
('7abbc4963f01b04c547f6cb0','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,600,780,'MTM 3843','G01'),
('a538baacf935175af5a230a0','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,840,1020,'ESH 3563','G02'),
('9042b44ed59c164593bdf092','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',4,1020,1290,'BSQ 3264','G01'),
('291f0175b8946a1145249eea','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,690,'BSP 3313','G01'),
('b1d206c7ed1bc88ee3d465a7','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1080,'BSP 3133','G01'),
('0aa2aa57602b05a3b33411bc','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,690,'BSP 3313','G01'),
('a4d6d98b48af747f15fa0397','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,870,1080,'BSP 3133','G01'),
('f61c69f3da9592610f3e162d','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,690,'BSP 3313','G01'),
('f9852b3a0445323fe39a83fc','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',5,480,690,'BSP 3313','G01'),
('0733ea5e3b7aacef7f3acd72','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,540,720,'MPM 4133','G01'),
('e8d276d9bdb28f3ec8f89898','R712@BLOCK 7 LEVEL 1 SCHOOL OF BUSINESS AND MANAGEMENT@UTS@CLASS',6,840,1020,'MPM 4133','G01'),
('2f3b7be788fc134fbe1e1642','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,660,780,'CSS 3413','G01'),
('e1b38b788e5bcdf9e93587c7','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,780,900,'CSS 3642','G01'),
('9a1ef338f9613b0c5686fe8c','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,900,1020,'EEE 3273','G03'),
('fe0b1fc2fbfbf963d2015eda','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,1020,1200,'EES 3022','G01'),
('981b3c7b3cc44882f08574e0','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,480,720,'EEE 3283','G01'),
('561b7f17b6ac36c7edbb4fcc','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,720,840,'EEM 3442','G01'),
('f5fa844d7cc6cafdffe461cc','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1020,1140,'CSS 3563','G01'),
('c4cafb25b67827d008eab08b','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1140,1260,'EEE 3253','G01'),
('f8dc96e7f298ddffa1566a19','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,720,840,'EEM 3442','G01'),
('d9bdc10f03508817323d37c4','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1140,1260,'EEE 3223','G01'),
('87b6aa5bfe99efd90d29ee2e','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,780,900,'EEE 3273','G02'),
('d887cb99c96cae41fccb8c72','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,960,1080,'EES 3643','G01'),
('a1a623309d8a9a85aacbb28a','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,960,1080,'EEC 3643','G01'),
('0cc34414887711459c20dc59','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',4,840,960,'EEE 3273','G01'),
('69e921855705cd4ced0b16f2','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',4,960,1080,'CSS 3163','G02'),
('9bac697c1641c6ead0ad3621','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,480,660,'MBC 3243','G01'),
('9ef82c90c739edc00eb2257a','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,870,990,'EEE 3293','G02'),
('349c7a4225df66d4528b0ba5','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,990,1110,'CSS 3513','G01'),
('dbf3e5b0ca394a7475f649d7','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,1110,1230,'MPU 3212','G01'),
('4a024f8484eb7b7a32476abe','R801-R803@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,870,990,'EEE 3263','G02'),
('45bd189600eb8b1f7a8dca3a','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,660,780,'EEC 3643','G01'),
('7ec00c0adc701fc947a2314c','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,1140,1320,'MBC 3723','G01'),
('8852defdce361fdddbfc62a0','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',1,660,780,'EES 3643','G01'),
('9b8b566c77494a018d42f29b','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,660,840,'MBE 3043','G01'),
('5495e7a6342ac3418f0e604d','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1020,1200,'MBE 3053','G01'),
('4f82b275bee7be754d017feb','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,660,840,'MBB 3963','G01'),
('97e598ccd2bd5b8899e21e90','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1020,1200,'MTM 3943','G01'),
('c7801bcce4edad58c7f0f59b','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',2,1020,1200,'MBB 3943','G01'),
('ee6d7a4ef5e74db573b8e669','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,960,1080,'EEC 3653','G02'),
('ca5b9c327d88fa89d7ea0976','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,1080,1200,'EEM 3223','G01'),
('5ce2d012ef0915f8d5ea3381','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',3,960,1080,'EES 3653','G02'),
('444490047568514a8f2b0bea','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',4,720,840,'CSS 3243','G01'),
('27b04295ed4931b119eae47f','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',4,1020,1200,'ESH 3323','G01'),
('7b97d2d5a215356ab3aa9cfb','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',4,1020,1200,'ESH 3323','G01'),
('39316742b44a909da2bbf8b4','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,480,600,'CSS 3163','G01'),
('5131455bee6c87ecdd3fbe54','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,870,990,'EES 3643','G02'),
('054ad3a2f2836cc6eadf46e4','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,990,1110,'EEC 3653','G02'),
('0e93ee72e4192eabf239dfc2','R804-R806@BLOCK 8 GROUND FLOOR@UTS@CLASS',5,990,1110,'EES 3653','G02'),
('752f5d5147732e1c1f3646b9','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',1,480,660,'MTM 3523','G01'),
('43a25b5264f1654ce7746ef2','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',1,660,840,'MBB 3973','G01'),
('cc98a3d900ac3082ae97867e','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',1,840,1020,'MBM 3513','G01'),
('234fbbf43167b99d4984d7c0','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',1,1020,1200,'ESH 3263','G02'),
('515655f9409c8f74a8157577','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',1,660,840,'MBE 3013','G01'),
('7bea7415397c2a1281765183','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',2,480,600,'EEM 3123','G01'),
('6cb4f3688c0a413c1d719b35','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',2,840,1020,'MBC 3443','G01'),
('be6c0dca5d8a9019a99a52e9','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',2,1020,1140,'CSS 3953','G01'),
('b4f53c32219751d756720eab','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',2,480,600,'EEM 3123','G01'),
('d9ecd4a0ebfd8bffa174f69f','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,480,600,'EEE 3263','G01'),
('3603e59889d74b171a253b00','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,600,720,'EEE 3313','G01'),
('39be8e6a75db426a6d9c592a','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,840,900,'CSS 3632','G02'),
('8dbde83c9f94722bf523b14a','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,1020,1200,'MTM 3333','G01'),
('3a8713772e750fcd217f5850','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,480,600,'EEE 3293','G01'),
('2a27203a1207c407c59add25','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',3,1020,1200,'MTM 3333','G01'),
('81aeb78fba399158541ed042','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,480,660,'EEM 3283','G01'),
('4ad2970cb700fcf79500fee0','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,660,780,'EEM 3123','G01'),
('e917a9d49a758b9e93e563c7','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,780,900,'EEC 3433','G01'),
('e7cb01457d76de95e7a5cc9c','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,900,1020,'EEC 3153','G01'),
('449fe26a9a90cff34e69b32a','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,1020,1200,'EES 3672','G01'),
('4d350e4fa8896f30b972654a','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,480,660,'EEM 4243','G02'),
('9a22f6d0c80c6194806dc819','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,660,780,'EEM 3123','G01'),
('55fa1fa400c398fc6797bb09','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',4,1020,1200,'EEC 3672','G01'),
('366f62e11b5d1a0c62ceadf1','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',5,480,660,'EEM 3463','G01'),
('137dc2deca542f8f75c549e5','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',5,870,1050,'MBM 3813','G01'),
('9d8a9f21d505280b791fef00','R901@BLOCK 9 GROUND FLOOR FOOD TECHNOLOGY@UTS@CLASS',5,1050,1230,'MBM 3763','G01'),
('a37bfe8f10e0c2d689945b77','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,480,720,'EEC 3924','G01'),
('0508564686514a9761580438','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,720,870,'EEE 3143','G01'),
('23339dac10bc6f5194610be5','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,900,1080,'MBC 3873','G01'),
('5e460acb0613edc12a68bb9e','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,1080,1200,'EEE 3223','G01'),
('f0543a98e81cd79aa3a0b2cf','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,480,720,'EEC 3924','G01'),
('f060aa071cac9ecb5bb19e75','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,1080,1200,'EEE 3253','G01'),
('72c3311289104f98a42df0e4','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,480,660,'MBB 3173','G01'),
('217b6685d0fe8444ae09dc3c','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,660,780,'EEE 3883','G01'),
('81e24b170515dc91cf56437e','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,840,1050,'BSQ 3423','G01'),
('f65b8a628b19b68179a40a4c','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,1080,1200,'CSS 3313','G01'),
('5d6cdb2c73f4620b0e25ac8f','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,600,720,'EEC 3433','G01'),
('3c6b60f020efe703eade9fdd','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,720,840,'EEE 3143','G01'),
('b9b9a548e780bb5e7efe9bf7','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,1020,1230,'BSQ 3413','G01'),
('5fb0b14ec9f36f4edbaec50c','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,600,810,'BSP 3543','G01'),
('748163c75b443447dc27c050','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,840,1020,'EEM 3353','G01'),
('34b4e545f31566f656797164','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,1020,1200,'MBB 3213','G01'),
('a01c2612b8f05ad020144867','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,1020,1200,'MBM 3713','G01'),
('82e590719ce9db0af8da3156','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,480,660,'ESH 3113','G02'),
('04b7025e383ba369f6086f04','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,870,1050,'EEE 3722','G01'),
('a0fd7117f97a531290171c5c','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,1050,1230,'ESH 3213','G03'),
('328e6f0d4051f66aae939591','R922@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,870,1050,'ETE 3722','G01'),
('18397c74ae2a5d1df6ec8159','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,660,780,'CSS 3453','G01'),
('81baf915ed7eabe6e2dce883','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',1,1020,1200,'ESH 3523','G01'),
('e050169190e67d33807af312','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,600,720,'CSS 3632','G01'),
('85d1e162eb498fa2996d5be0','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,720,840,'EES 3712','G01'),
('8537f302434311dc4798f761','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,1140,1260,'CSS 3153','G01'),
('80767f50d442fbdcc0d71e9f','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',2,720,840,'EEC 3712','G01'),
('8a9f63d9ee0428422c1e5eae','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,900,1020,'MPU 3412','G01'),
('e6c1592e06c60050a57da5cf','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,1020,1140,'EES 3643','G03'),
('8f0698add0f9d3b7f967054f','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,1140,1260,'MPU 3322','G01'),
('013ab17eadb51569a3bed41e','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',3,1020,1140,'EES 3643','G03'),
('8796fccce4107fa359f9fe36','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,480,600,'EES 3643','G02'),
('b839ea910ec82056f4649964','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,1020,1140,'EES 3643','G03'),
('0bfa7d7bf6e5e1f97daaa371','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,1140,1320,'ESH 3553','G01'),
('3cea1d76d8f79c518bdfcab7','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',4,1020,1140,'EES 3643','G03'),
('4ab11829a308a50c21d66c58','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,480,660,'EES 3002','G01'),
('595d9f317ccea145cf014265','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,870,1050,'EES 3012','G01'),
('e000bdee18e04b07eda3d39d','R923-R925@BLOCK 9 LEVEL 2 FOOD TECHNOLOGY@UTS@CLASS',5,1110,1230,'CSS 3233','G01'),
('74ba8f25078d68525bce17ad','HIBISCUS HALL@DCTATM@UTS@CLASS',1,840,960,'MPU 3322','G03'),
('27874a8542481b7ef0e35fde','HIBISCUS HALL@DCTATM@UTS@CLASS',2,480,660,'MPU 3183','G01'),
('44a54a93196787a3bf95d486','HIBISCUS HALL@DCTATM@UTS@CLASS',2,660,840,'MPU 3183','G03'),
('a55014e2da52cee115c303ef','HIBISCUS HALL@DCTATM@UTS@CLASS',3,480,600,'CSS 3344','G01'),
('e24e6b3f581ac9c225f12cc1','HIBISCUS HALL@DCTATM@UTS@CLASS',3,600,720,'MPU 3212','G03'),
('22342237da3a424a93a4713c','HIBISCUS HALL@DCTATM@UTS@CLASS',3,720,840,'CSS 3563','G01'),
('c766f85d32df1e47b1666969','HIBISCUS HALL@DCTATM@UTS@CLASS',3,840,1020,'MTM 3113','G01'),
('8a41e23ba07db848741dec6a','HIBISCUS HALL@DCTATM@UTS@CLASS',3,1020,1200,'MTM 3103','G01'),
('823e5b9fe6f78c2aa6fdb557','HIBISCUS HALL@DCTATM@UTS@CLASS',4,480,600,'EEC 3653','G03'),
('47abba59c441081f2d3abfbb','HIBISCUS HALL@DCTATM@UTS@CLASS',4,600,720,'CSS 3153','G02'),
('156a5b023ce4afe5ce1fb558','HIBISCUS HALL@DCTATM@UTS@CLASS',4,840,1020,'MBC 3223','G01'),
('9977ac7de719806b1131bd70','HIBISCUS HALL@DCTATM@UTS@CLASS',4,480,600,'EEC 3653','G03'),
('4f7cf803e10cf831bfbb8993','HIBISCUS HALL@DCTATM@UTS@CLASS',4,480,600,'EES 3653','G03'),
('d180aca1818e282b5de56a13','HIBISCUS HALL@DCTATM@UTS@CLASS',4,480,600,'EES 3653','G03'),
('18f66b9f17d6bfc8ac507d6d','HIBISCUS HALL@DCTATM@UTS@CLASS',5,540,720,'BID 3513','G01'),
('4122439c58da8259679f15ca','HIBISCUS HALL@DCTATM@UTS@CLASS',5,870,990,'EEC 3653','G03'),
('615ab3b083f0353353c6999a','HIBISCUS HALL@DCTATM@UTS@CLASS',5,1050,1230,'MTM 3163','G01'),
('4574c36dde7aefa3325b3077','HIBISCUS HALL@DCTATM@UTS@CLASS',5,870,990,'EEC 3653','G03'),
('045a7a8a8a9b9ec8bdfb0f4d','HIBISCUS HALL@DCTATM@UTS@CLASS',5,870,990,'EES 3653','G03'),
('dd31d65f37070cf776526f5a','HIBISCUS HALL@DCTATM@UTS@CLASS',5,870,990,'EES 3653','G03') on conflict do nothing;

create function app_private.class_slots(p_room text,p_from timestamptz,p_to timestamptz)
returns table(start_time timestamptz,end_time timestamptz)
language sql stable security definer set search_path='' as $fn$
 select (d::date + make_interval(mins=>s.start_minute)) at time zone 'Asia/Kuala_Lumpur',
        (d::date + make_interval(mins=>s.end_minute)) at time zone 'Asia/Kuala_Lumpur'
 from public.timetable_settings cfg
 cross join lateral generate_series(greatest(cfg.valid_from,(p_from at time zone 'Asia/Kuala_Lumpur')::date)::timestamp,
 least(cfg.valid_to,(p_to at time zone 'Asia/Kuala_Lumpur')::date)::timestamp,interval '1 day') d
 join public.timetable_schedules s on s.room_id=p_room and s.day_of_week=extract(isodow from d)
 where (d::date + make_interval(mins=>s.start_minute)) at time zone 'Asia/Kuala_Lumpur'<p_to
 and (d::date + make_interval(mins=>s.end_minute)) at time zone 'Asia/Kuala_Lumpur'>p_from;
$fn$;
revoke all on function app_private.class_slots(text,timestamptz,timestamptz) from public,anon,authenticated;
-- PostgreSQL requires dropping a function to extend its TABLE return type.
drop function public.get_room_busy_slots(text,timestamptz,timestamptz);
create function public.get_room_busy_slots(p_room_id text,p_from timestamptz,p_to timestamptz)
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
 -- A coverage marker carries unknown status even when there are no occupied rows.
 if not exists(select 1 from public.timetable_settings where (p_from at time zone 'Asia/Kuala_Lumpur')::date>=valid_from and ((p_to-interval '1 microsecond') at time zone 'Asia/Kuala_Lumpur')::date<=valid_to) then
 return query select p_from,p_from,'unknown'::text;
 end if;
end;
$fn$;
revoke all on function public.get_room_busy_slots(text,timestamptz,timestamptz) from public,anon,authenticated;
grant execute on function public.get_room_busy_slots(text,timestamptz,timestamptz) to authenticated;
create or replace function public.get_available_rooms(p_start timestamptz,p_end timestamptz)
returns table(id text) language plpgsql stable security definer set search_path='' as $fn$
begin
 if not public.is_active_user() then raise exception 'Active authentication required' using errcode='42501'; end if;
 if p_start is null or p_end is null or not isfinite(p_start) or not isfinite(p_end) or p_end<=p_start then raise exception 'Invalid time range' using errcode='22023'; end if;
 return query select r.id from public.rooms r where r.is_active
 and (p_start at time zone 'Asia/Kuala_Lumpur')::time>='08:00' and (p_end at time zone 'Asia/Kuala_Lumpur')::time<='23:00'
 and not exists(select 1 from public.get_room_busy_slots(r.id,p_start,p_end));
end;
$fn$;
create function app_private.reject_class_booking() returns trigger language plpgsql security definer set search_path='' as $fn$
begin
 if new.status in ('pending','approved') and exists(select 1 from app_private.class_slots(new.room_id,new.start_time,new.end_time)) then
 raise exception 'Booking overlaps a scheduled timetable class' using errcode='23P01'; end if;
 return new;
end;
$fn$;
revoke all on function app_private.reject_class_booking() from public,anon,authenticated;
create trigger booking_timetable_guard before insert or update on public.bookings for each row execute function app_private.reject_class_booking();

create or replace function public.rooms_busy_today(room_ids text[])
returns table(room_id text,start_minute integer,end_minute integer)
language plpgsql stable security definer set search_path='' as $fn$
declare
 d date := (current_timestamp at time zone 'Asia/Kuala_Lumpur')::date;
 a timestamptz := d::timestamp at time zone 'Asia/Kuala_Lumpur';
 z timestamptz := (d+1)::timestamp at time zone 'Asia/Kuala_Lumpur';
begin
 if not public.is_active_user() then raise exception 'Active authentication required' using errcode='42501'; end if;
 if room_ids is null then raise exception 'Room IDs required' using errcode='22023'; end if;
 return query select r.id,
 case when b.source='unknown' then 0 else floor(extract(epoch from(b.start_time-a))/60)::integer end,
 case when b.source='unknown' then 1440 else ceil(extract(epoch from(b.end_time-a))/60)::integer end
 from public.rooms r cross join lateral public.get_room_busy_slots(r.id,a,z) b
 where r.is_active and r.id=any(room_ids);
end;
$fn$;

commit;
