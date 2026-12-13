-- Phase 1 clean-start catalogue. Safe to run again: no duplicate seed rows.
-- Exactly the six sample rooms and their facilities from room_model.dart.
begin;

-- Verified coordinates for four buildings; Administration Block remains unknown.
insert into public.buildings(id, name, lat, lng) values
  ('10000000-0000-4000-8000-000000000001', 'School of Computing & Creative Media', 2.341218070323312, 111.84520400040708),
  ('10000000-0000-4000-8000-000000000002', 'School of Engineering (Mechanical Engineering & Technology)', 2.3406393233937006, 111.8444812023989),
  ('10000000-0000-4000-8000-000000000003', 'Administration Block', null, null),
  ('10000000-0000-4000-8000-000000000004', 'Academic Resources Centre', 2.341261694017686, 111.84606379740927),
  ('10000000-0000-4000-8000-000000000005', 'Tun Abdul Taib Mahmud Chancellor Hall', 2.342182985919405, 111.84333321704203)
on conflict do nothing;

-- TODO(user): room coordinates, floors, descriptions and images are unknown.
-- R003 originally had isAvailable=false. Keep is_active=true: availability is
-- computed from pending/approved bookings and room_blocks, not a static flag.
insert into public.rooms(id, building_id, name, type, capacity, is_active) values
  ('R001', '10000000-0000-4000-8000-000000000001', 'Lecture Hall A', 'Lecture Hall', 100, true),
  ('R002', '10000000-0000-4000-8000-000000000002', 'Computer Lab 1', 'Computer Lab', 40, true),
  ('R003', '10000000-0000-4000-8000-000000000003', 'Meeting Room A', 'Meeting Room', 12, true),
  ('R004', '10000000-0000-4000-8000-000000000004', 'Study Room 1', 'Study Room', 8, true),
  ('R005', '10000000-0000-4000-8000-000000000005', 'Seminar Room A', 'Seminar Room', 60, true),
  ('R006', '10000000-0000-4000-8000-000000000001', 'Classroom A101', 'Classroom', 35, true)
on conflict do nothing;

insert into public.facilities(name) values
  ('Projector'), ('Air Conditioning'), ('Microphone'), ('Computers'), ('Wi-Fi'),
  ('Display Screen'), ('Whiteboard'), ('Power Outlets')
on conflict do nothing;

insert into public.room_facilities(room_id, facility_id)
select source.room_id, f.id from (values
  ('R001', 'Projector'), ('R001', 'Air Conditioning'), ('R001', 'Microphone'),
  ('R002', 'Computers'), ('R002', 'Projector'), ('R002', 'Wi-Fi'),
  ('R003', 'Display Screen'), ('R003', 'Wi-Fi'), ('R003', 'Whiteboard'),
  ('R004', 'Wi-Fi'), ('R004', 'Whiteboard'), ('R004', 'Power Outlets'),
  ('R005', 'Projector'), ('R005', 'Microphone'), ('R005', 'Air Conditioning'),
  ('R006', 'Projector'), ('R006', 'Whiteboard'), ('R006', 'Air Conditioning')
) as source(room_id, facility_name)
join public.facilities f on f.name = source.facility_name
on conflict do nothing;

insert into public.booking_rules(key, value) values
  ('max_hours_per_booking', '3'::jsonb),
  ('max_days_ahead', '30'::jsonb),
  ('max_active_bookings', '3'::jsonb)
on conflict do nothing;

-- No users, bookings or historic device records are migrated or fabricated.
commit;
