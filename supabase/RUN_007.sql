-- Rename four existing buildings and set their verified coordinates.
-- IDs remain unchanged, preserving all room links. Each update accepts the
-- old or new name so running this script twice has the same result.
begin;

-- Library -> Academic Resources Centre.
update public.buildings
set name = 'Academic Resources Centre', lat = 2.341261694017686, lng = 111.84606379740927
where id = '10000000-0000-4000-8000-000000000004'
  and name in ('Library', 'Academic Resources Centre');

-- Academic Block A -> School of Computing & Creative Media.
update public.buildings
set name = 'School of Computing & Creative Media', lat = 2.341218070323312, lng = 111.84520400040708
where id = '10000000-0000-4000-8000-000000000001'
  and name in ('Academic Block A', 'School of Computing & Creative Media');

-- Academic Block B -> School of Engineering (Mechanical Engineering & Technology).
update public.buildings
set name = 'School of Engineering (Mechanical Engineering & Technology)', lat = 2.3406393233937006, lng = 111.8444812023989
where id = '10000000-0000-4000-8000-000000000002'
  and name in ('Academic Block B', 'School of Engineering (Mechanical Engineering & Technology)');

-- Academic Block C -> Tun Abdul Taib Mahmud Chancellor Hall.
update public.buildings
set name = 'Tun Abdul Taib Mahmud Chancellor Hall', lat = 2.342182985919405, lng = 111.84333321704203
where id = '10000000-0000-4000-8000-000000000005'
  and name in ('Academic Block C', 'Tun Abdul Taib Mahmud Chancellor Hall');

commit;
