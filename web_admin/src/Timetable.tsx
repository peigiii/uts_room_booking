import { useEffect, useState } from 'react'
import { supabase } from './db'
type Settings = { valid_from: string; valid_to: string; metadata: {semester: string; week_start: string; week_end: string; room_count: number; schedule_count: number; coverage_mode?: string; projection_from?: string; projection_to?: string; excluded_dates?: string[]; auto_sync_enabled?: boolean} }
type SyncStatus = {latest: null | {status: string; checked_rooms: number; expected_rooms: number; last_error: string | null; attempts: number; started_at: string; finished_at: string | null}; last_success: string | null; target_to: string; covered_to: string; teaching_to: string}
type Room = { room_id: string; rooms: {name: string; is_active: boolean} }
export default function Timetable() {
 const [settings, setSettings] = useState<Settings | null>(null)
 const [rooms, setRooms] = useState<Room[]>([])
 const [error, setError] = useState('')
 const [saving, setSaving] = useState(false)
 const [sync, setSync] = useState<SyncStatus | null>(null)
 async function load() {
  const [s,r,j] = await Promise.all([supabase.from('timetable_settings').select('*').eq('id',true).single(),supabase.from('timetable_rooms').select('room_id, rooms(name,is_active)').order('room_id'),supabase.rpc('get_timetable_sync_status')])
  if(s.error || r.error || j.error) {setError(s.error?.message || r.error?.message || j.error?.message || 'Unable to load'); return}
  setSettings(s.data as Settings); setRooms(r.data as unknown as Room[])
  setSync(j.data as SyncStatus)
 }
 useEffect(() => {void load().catch(e => setError(String(e))); const timer=setInterval(()=>void load().catch(e=>setError(String(e))),30000); return ()=>clearInterval(timer)},[])
 async function retrySync() {
  setSaving(true); setError('')
  try {const {error}=await supabase.rpc('request_timetable_sync'); if(error) throw error; await load()}
  catch(e) {setError(String(e))} finally {setSaving(false)}
 }
 async function save() {
  if(!settings) return
  setSaving(true); setError('')
  try {const {error} = await supabase.from('timetable_settings').update({valid_from:settings.valid_from,valid_to:settings.valid_to}).eq('id',true); if(error) throw error}
  catch(e) {setError(String(e))} finally {setSaving(false)}
 }
 async function toggle(room: Room) {
  setSaving(true); setError('')
  try {const {error} = await supabase.from('rooms').update({is_active:!room.rooms.is_active}).eq('id',room.room_id); if(error) throw error; await load()}
  catch(e) {setError(String(e))} finally {setSaving(false)}
 }
 const projected = settings?.metadata.coverage_mode === 'semester_weekly_projection'
 const lower = projected ? settings?.metadata.projection_from : settings?.metadata.week_start
 const upper = projected ? settings?.metadata.projection_to : settings?.metadata.week_end
 const automatic = settings?.metadata.auto_sync_enabled === true
 return <section><h1>Timetable</h1>{error && <p role="alert">{error}</p>}{!settings ? <p>Loading snapshot…</p> : <>
 <p>{settings.metadata.semester} · {automatic ? 'Published semester weekly timetable' : `${settings.metadata.week_start}–${settings.metadata.week_end}`} · {settings.metadata.room_count} rooms · {settings.metadata.schedule_count} classes</p>
 <p>{projected ? `Semester weekly projection: ${lower}–${upper}. Not a per-date verified export. Unconfirmed exception dates: ${(settings.metadata.excluded_dates ?? []).join(", ")}.` : "This snapshot covers only the exported week. Later dates require a new verified export."}</p>
 {sync && <section aria-label="Automatic timetable updates">
  <h2>Automatic updates</h2>
  <p>Daily source refresh · Check and retry every 5 minutes · Malaysia time</p>
  <p>Last successful refresh: {sync.last_success ? new Date(sync.last_success).toLocaleString('en-MY',{timeZone:'Asia/Kuala_Lumpur'}) : 'Awaiting first full refresh'}</p>
  <p>Status: {sync.latest?.status ?? 'Pending'} · {sync.latest?.checked_rooms ?? 0}/{sync.latest?.expected_rooms ?? rooms.length} rooms checked</p>
  <p>Rolling target: {sync.target_to} · Covered through: {sync.covered_to} · Approved teaching period ends: {sync.teaching_to}</p>
  {sync.covered_to < sync.target_to && <p role="alert">Coverage is partial. Dates after {sync.covered_to} require an approved teaching calendar and matching timetable; they are not assumed free.</p>}
  {sync.latest?.last_error && <p role="alert">Update needs attention: {sync.latest.last_error}. The last published timetable and existing bookings have been retained.</p>}
  <button disabled={saving || sync.latest?.status==='running' || sync.latest?.status==='complete'} onClick={()=>void retrySync()}>Start / retry update</button>
  <button disabled={saving} onClick={()=>void load().catch(e=>setError(String(e)))}>Refresh status</button>
 </section>}
 {automatic && <p>The scheduler manages the validity range automatically within the documented teaching period.</p>}
 <label>Valid from <input disabled={automatic} type="date" min={lower} max={upper} value={settings.valid_from} onChange={e=>setSettings({...settings,valid_from:e.target.value})}/></label>
 <label>Valid to <input disabled={automatic} type="date" min={lower} max={upper} value={settings.valid_to} onChange={e=>setSettings({...settings,valid_to:e.target.value})}/></label>
 <button disabled={automatic || saving || !settings.valid_from || !settings.valid_to || settings.valid_to<settings.valid_from || (lower != null && settings.valid_from<lower) || (upper != null && settings.valid_to>upper)} onClick={()=>void save()}>Save validity range</button>
 <ul>{rooms.map(r=><li key={r.room_id}><label><input type="checkbox" checked={r.rooms.is_active} disabled={saving} onChange={()=>void toggle(r)}/>{r.rooms.name} — {r.rooms.is_active?'Bookable':'Hidden'}</label></li>)}</ul></>}</section>
}
