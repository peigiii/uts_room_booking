import { useEffect, useState } from 'react'
import { supabase } from './db'
import { Button, Card, DataTable, PageHeader, PageState, StatusChip, Toggle } from './components/ui'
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
  setError('')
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
 const refresh = () => void load().catch(e => setError(String(e)))
 return <section>
  <PageHeader title="Timetable" subtitle="Published classes, coverage and room visibility." />
  {error && settings && <p className="timetable-alert" role="alert">{error}</p>}
  <PageState loading={!settings && !error} error={!settings ? error : ''} noun="timetable" onRetry={refresh}>
  {settings && <>
    <div className="timetable-summary">
      <h2>{settings.metadata.semester}</h2>
      <p>{automatic ? 'Published semester weekly timetable' : `${settings.metadata.week_start}–${settings.metadata.week_end}`} · {settings.metadata.room_count} rooms · {settings.metadata.schedule_count} classes</p>
      <p>{projected ? `Semester weekly projection: ${lower}–${upper}. Unconfirmed exception dates: ${(settings.metadata.excluded_dates ?? []).join(', ')}. These are not individually verified daily exports.` : 'This snapshot covers only the exported week. Later dates require a new verified export.'}</p>
    </div>
    {sync && <Card className="timetable-sync">
      <section aria-label="Automatic timetable updates">
        <h2>Automatic updates</h2>
        <p>Daily source refresh. Checks and retries run every 5 minutes in Malaysia time.</p>
        <dl className="sync-details">
          <div><dt>Last successful refresh</dt><dd>{sync.last_success ? new Date(sync.last_success).toLocaleString('en-MY', {timeZone:'Asia/Kuala_Lumpur'}) : 'Awaiting first full refresh'}</dd></div>
          <div><dt>Update status</dt><dd>{sync.latest?.status ?? 'Pending'} · {sync.latest?.checked_rooms ?? 0}/{sync.latest?.expected_rooms ?? rooms.length} rooms checked</dd></div>
          <div><dt>Coverage</dt><dd>Through {sync.covered_to} · Target {sync.target_to}</dd></div>
          <div><dt>Approved teaching period</dt><dd>Ends {sync.teaching_to}</dd></div>
        </dl>
        {sync.covered_to < sync.target_to && <p className="timetable-alert" role="alert">Coverage is partial. Dates after {sync.covered_to} require an approved teaching calendar and matching timetable; they are not assumed free.</p>}
        {sync.latest?.last_error && <p className="timetable-alert" role="alert">Update needs attention: {sync.latest.last_error}. The last published timetable and existing bookings have been retained.</p>}
        <div className="inline-actions">
          <Button disabled={saving || sync.latest?.status === 'running' || sync.latest?.status === 'complete'} onClick={() => void retrySync()}>Start / retry update</Button>
          <Button variant="secondary" disabled={saving} onClick={refresh}>Refresh status</Button>
        </div>
      </section>
    </Card>}
    <section aria-label="Timetable validity">
      <h2>Validity range</h2>
      {automatic && <p>The scheduler manages this range within the approved teaching period.</p>}
      <div className="validity-fields">
        <label>Valid from<input disabled={automatic} type="date" min={lower} max={upper} value={settings.valid_from} onChange={e => setSettings({...settings,valid_from:e.target.value})} /></label>
        <label>Valid to<input disabled={automatic} type="date" min={lower} max={upper} value={settings.valid_to} onChange={e => setSettings({...settings,valid_to:e.target.value})} /></label>
      </div>
      <div className="inline-actions"><Button disabled={automatic || saving || !settings.valid_from || !settings.valid_to || settings.valid_to < settings.valid_from || (lower != null && settings.valid_from < lower) || (upper != null && settings.valid_to > upper)} onClick={() => void save()}>Save validity range</Button></div>
    </section>
    <section className="timetable-rooms">
      <h2>Room visibility</h2>
      <DataTable label="Timetable room visibility" rows={rooms} rowKey={room => room.room_id} columns={[
        {key:'room',label:'Room',render:room => <strong>{room.rooms.name}</strong>},
        {key:'status',label:'Visibility',render:room => <StatusChip status={room.rooms.is_active ? 'active' : 'inactive'} label={room.rooms.is_active ? 'Bookable' : 'Hidden'} />},
        {key:'action',label:'Allow bookings',render:room => <Toggle checked={room.rooms.is_active} disabled={saving} label={`Allow bookings for ${room.rooms.name}`} onChange={() => void toggle(room)} />},
      ]} />
    </section>
  </>}
  </PageState>
 </section>
}
