import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createRequire } from 'node:module'
import { resolve } from 'node:path'

// An isolated dependency under tmp keeps the application dependency files intact.
const require = createRequire(resolve('tmp/db-validation/package.json'))
const { PGlite } = require('@electric-sql/pglite')
const owner = '11111111-1111-4111-8111-111111111111'
const other = '22222222-2222-4222-8222-222222222222'
const id = n => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`

test('migration preserves linked notifications and enforces server check-in windows', async () => {
  const db = new PGlite()
  try {
    await db.exec(`
      create role anon; create role authenticated;
      create schema app_private; create schema auth;
      create function auth.uid() returns uuid language sql as
        $$ select nullif(current_setting('test.uid', true), '')::uuid $$;
      create function public.is_admin() returns boolean language sql as
        $$ select coalesce(current_setting('test.admin', true), 'false') = 'true' $$;
      create table public.rooms(id text primary key, name text);
      create table public.bookings(id uuid primary key, user_id uuid not null,
        room_id text references rooms(id), status text not null,
        start_time timestamptz not null, end_time timestamptz not null);
      create table public.notifications(id uuid primary key default gen_random_uuid(),
        user_id uuid not null, title text, body text, type text, is_read boolean default false);
      create table public.check_ins(booking_id uuid primary key references bookings(id),
        checked_in_at timestamptz not null default now(), checked_out_at timestamptz);
      create function app_private.guard_check_in() returns trigger language plpgsql as
        $$ begin return new; end $$;
      create trigger guard_check_in before insert or update on check_ins
        for each row execute function app_private.guard_check_in();
      insert into rooms values ('R001', 'Seminar room');
      create publication supabase_realtime;
    `)
    const migration = await readFile(resolve('supabase/migrations/007_booking_lifecycle.sql'), 'utf8')
    await db.exec(migration)
    await db.exec(migration) // Safe to repeat without duplicate triggers or columns.
    assert.deepEqual((await db.query("select tablename from pg_publication_tables where pubname='supabase_realtime' order by tablename")).rows.map(row => row.tablename), ['bookings', 'check_ins', 'notifications']);
    await db.query(`insert into bookings values ($1, $2, 'R001', 'pending',
      now() + interval '20 minutes', now() + interval '80 minutes')`, [id(1), owner])
    await db.query(`update bookings set status='approved' where id=$1`, [id(1)])
    const notices = (await db.query('select * from notifications')).rows
    assert.equal(notices.length, 1)
    assert.equal(notices[0].booking_id, id(1))
    assert.equal(notices[0].user_id, owner)
    assert.equal(notices[0].type, 'booking_status')
    assert.match(notices[0].body, /Seminar room/)
    assert.ok(!notices[0].body.includes(id(1)))
    await db.query(`update bookings set status=status where id=$1`, [id(1)])
    assert.equal((await db.query('select count(*)::int as n from notifications')).rows[0].n, 1)
    await assert.rejects(db.query(`insert into notifications(user_id,title,body,type,booking_id)
      values ($1,'Wrong owner','No','booking_status',$2)`, [other, id(1)]), { code: '23514' })

    await db.query(`insert into bookings values ($1,$2,'R001','approved',
      now()+interval '3 hours',now()+interval '4 hours')`, [id(2), owner])
    await db.query(`select set_config('test.uid',$1,false),set_config('test.admin','false',false)`, [owner])
    await assert.rejects(db.query('insert into check_ins(booking_id) values ($1)', [id(2)]), { code: '23514' })
    const checkin = await db.query(`insert into check_ins(booking_id,checked_in_at)
      values ($1, now()+interval '10 days') returning checked_in_at`, [id(1)])
    assert.ok(Math.abs(new Date(checkin.rows[0].checked_in_at).getTime() - Date.now()) < 5000)
    await db.query(`update check_ins set checked_out_at=now() where booking_id=$1`, [id(1)])
    await assert.rejects(db.query(`update check_ins set checked_out_at=now() where booking_id=$1`, [id(1)]), { code: '42501' })

    await db.query(`select set_config('test.admin','true',false)`)
    await db.query(`insert into bookings values ($1,$2,'R001','approved',
      now()-interval '3 hours',now()-interval '2 hours')`, [id(3), owner])
    await db.query(`insert into check_ins(booking_id,checked_in_at) values ($1,now()-interval '3 hours')`, [id(3)])
    await db.query(`select set_config('test.admin','false',false)`)
    await assert.rejects(db.query(`update check_ins set checked_out_at=now() where booking_id=$1`, [id(3)]), { code: '23514' })
    await db.query(`insert into bookings values ($1,$2,'R001','approved',
      now()+interval '10 minutes',now()+interval '70 minutes')`, [id(4), other])
    await assert.rejects(db.query('insert into check_ins(booking_id) values ($1)', [id(4)]), { code: '42501' })
    await db.query(`insert into bookings values ($1,$2,'R001','cancelled',
      now()+interval '10 minutes',now()+interval '70 minutes')`, [id(5), owner])
    await assert.rejects(db.query('insert into check_ins(booking_id) values ($1)', [id(5)]), { code: '42501' })
  } finally {
    await db.close()
  }
})
