import test from 'node:test'
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
import { createRequire } from 'node:module'
import { resolve } from 'node:path'

const require = createRequire(resolve('tools/db-tests/package.json'))
const { PGlite } = require('@electric-sql/pglite')
const user = '11111111-1111-4111-8111-111111111111'

test('a user can save a report category, then attach a photo, but not write a resolution note', async () => {
  const db = new PGlite()
  try {
    await db.exec(`
      create role anon; create role authenticated;
      create schema app_private; create schema auth;
      create table auth.users(id uuid primary key, email text);
      create function auth.uid() returns uuid language sql as
        $$ select nullif(current_setting('test.uid', true), '')::uuid $$;
      create function public.is_admin() returns boolean language sql as $$ select false $$;
      create table public.room_reports(id uuid primary key default gen_random_uuid(),
        room_id text, user_id uuid, description text not null, image_path text,
        status text not null default 'open', created_at timestamptz default now());
      insert into public.room_reports(room_id, user_id, description)
        values ('R1', '${user}', 'Saved before the migration');`)
    await db.exec(await readFile('supabase/migrations/004_report_image_path.sql', 'utf8'))
    await db.exec(`create trigger guard_report before insert or update on public.room_reports
      for each row execute function app_private.guard_report();`)
    await db.exec(await readFile('supabase/migrations/007_admin_design_fields.sql', 'utf8'))
    await db.exec(`set test.uid = '${user}'`)
    const { rows } = await db.query(`insert into public.room_reports(room_id, user_id, category, description)
      values ('R1', '${user}', 'Lighting', 'Broken light') returning id, category`)
    assert.equal(rows[0].category, 'Lighting')
    await db.query('update public.room_reports set image_path = $1 where id = $2',
      [`${user}/${rows[0].id}/photo.jpg`, rows[0].id])
    const old = await db.query("select category from public.room_reports where description like 'Saved%'")
    assert.equal(old.rows[0].category, 'General')
    await assert.rejects(db.query(`insert into public.room_reports(room_id, user_id, description, resolution_note)
      values ('R1', '${user}', 'Broken', 'done')`), /Only admins/)
  } finally {
    await db.close()
  }
})
