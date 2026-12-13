import test from 'node:test'
import assert from 'node:assert/strict'
import {readFile} from 'node:fs/promises'
import {createRequire} from 'node:module'
import {resolve} from 'node:path'
const {PGlite} = createRequire(resolve('tmp/db-validation/package.json'))('@electric-sql/pglite')

test('verified public correction changes exactly one course without extending coverage', async () => {
  const db = new PGlite()
  try {
    await db.exec(`create table rooms(id text primary key);
      create table timetable_schedules(room_id text,day_of_week int,course_code text,group_code text,start_minute int,end_minute int);
      create table timetable_settings(metadata jsonb);
      insert into timetable_settings values('{}');
      insert into rooms values('BUSINESS MANAGEMENT ROOM@BLOCK 13 LEVEL 2 SCHOOL OF FOUNDATION STUDIES@UTS@CLASS');
      insert into timetable_schedules select id,4,'MTM 3373','G01',1020,1200 from rooms;`)
    const sql = await readFile(resolve('supabase/migrations/20261210084616_refresh_verified_class_time.sql'), 'utf8')
    await db.exec(sql)
    await db.exec(sql)
    const rows = (await db.query('select start_minute,end_minute from timetable_schedules')).rows
    assert.deepEqual(rows,[{start_minute:900,end_minute:1080}])
  } finally { await db.close() }
})

test('only the exported week and covered rooms accept new bookings', async () => {
  const db = new PGlite()
  try {
    await db.exec(`
      create role anon; create role authenticated; create schema app_private;
      create function public.is_active_user() returns boolean language sql as $$ select true $$;
      create function app_private.class_slots(text,timestamptz,timestamptz) returns table(start_time timestamptz,end_time timestamptz) language sql as $$ select null::timestamptz,null::timestamptz where false $$;
      create table public.room_blocks(room_id text,start_time timestamptz,end_time timestamptz);
      create table public.timetable_settings(id boolean primary key, metadata jsonb not null, valid_from date not null, valid_to date not null);
      create table public.timetable_rooms(room_id text primary key, coverage_status text not null);
      create table public.bookings(id integer primary key, room_id text, status text, start_time timestamptz, end_time timestamptz);
      insert into timetable_settings values(true, '{"week_start":"2026-12-07","week_end":"2026-12-13"}', '2026-12-07', '2027-01-03');
      insert into timetable_rooms values('R1','parsed');
    `)
    await db.exec(await readFile(resolve('supabase/migrations/20261210083142_verified_timetable_guard.sql'), 'utf8'))
    assert.equal((await db.query('select valid_to::text from timetable_settings')).rows[0].valid_to, '2026-12-13')
    assert.equal((await db.query("select source from public.get_room_busy_slots('R2','2026-12-07T00:00:00Z','2026-12-07T01:00:00Z')")).rows[0].source, 'unknown')
    await db.exec("insert into bookings values(1,'R1','pending','2026-12-07T02:00:00Z','2026-12-07T03:00:00Z')")
    await assert.rejects(db.exec("insert into bookings values(2,'R1','pending','2026-12-14T02:00:00Z','2026-12-14T03:00:00Z')"), {code:'23514'})
    await assert.rejects(db.exec("insert into bookings values(3,'R2','pending','2026-12-07T02:00:00Z','2026-12-07T03:00:00Z')"), {code:'23514'})
    await assert.rejects(db.exec("update timetable_settings set valid_to='2027-01-03'"), {code:'23514'})
    await db.exec("update bookings set status='cancelled' where id=1")
  } finally { await db.close() }
})
