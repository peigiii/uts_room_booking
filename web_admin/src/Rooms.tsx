import { useEffect, useState } from 'react'
import { errorText, supabase } from './db'
import {
  Button,
  Card,
  Modal,
  PageHeader,
  PageState,
  StatusChip,
  useToast,
  useErrorToast,
  Icon,
} from './components/ui'

type Room = {
  id: string
  building_id: string
  name: string
  type: string
  capacity: number
  floor: string | null
  description: string | null
  image_url: string | null
  is_active: boolean
  lat: number | null
  lng: number | null
  buildings: { name: string } | null
  room_facilities: { facility_id: string }[]
}
type Building = { id: string; name: string }
type Facility = { id: string; name: string }
const blank = {
  id: '',
  building_id: '',
  name: '',
  type: '',
  capacity: 1,
  floor: '',
  description: '',
  image_url: '',
  is_active: true,
  lat: '',
  lng: '',
}
type Form = typeof blank
export default function Rooms() {
  const { notify } = useToast()
  const [rows, setRows] = useState<Room[]>([])
  const [buildings, setBuildings] = useState<Building[]>([])
  const [facilities, setFacilities] = useState<Facility[]>([])
  const [form, setForm] = useState<Form | null>(null)
  const [selected, setSelected] = useState<string[]>([])
  const [originalId, setOriginalId] = useState<string | null>(null)
  const [file, setFile] = useState<File | null>(null)
  const [preview, setPreview] = useState('')
  useEffect(() => {
    if (!file) {
      setPreview('')
      return
    }
    const url = URL.createObjectURL(file)
    setPreview(url)
    return () => URL.revokeObjectURL(url)
  }, [file])
  const [loading, setLoading] = useState(true)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const [message, setMessage] = useState('')
  useErrorToast(error, notify)
  useErrorToast(message, notify)
  async function load() {
    setLoading(true)
    setError('')
    const [rooms, buildingsResult, facilitiesResult] = await Promise.all([
      supabase
        .from('rooms')
        .select('*,buildings(name),room_facilities(facility_id)')
        .order('name'),
      supabase.from('buildings').select('id,name').order('name'),
      supabase.from('facilities').select('id,name').order('name'),
    ])
    const failure =
      rooms.error || buildingsResult.error || facilitiesResult.error
    if (failure) setError(errorText(failure))
    else {
      setRows(rooms.data as unknown as Room[])
      setBuildings(buildingsResult.data || [])
      setFacilities(facilitiesResult.data || [])
    }
    setLoading(false)
    return !failure
  }
  async function refresh() {
    if (await load()) notify('Rooms refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  function edit(room?: Room) {
    setOriginalId(room?.id || null)
    setFile(null)
    setMessage('')
    setSelected(room?.room_facilities.map((f) => f.facility_id) || [])
    setForm(
      room
        ? {
            id: room.id,
            building_id: room.building_id,
            name: room.name,
            type: room.type,
            capacity: room.capacity,
            floor: room.floor || '',
            description: room.description || '',
            image_url: room.image_url || '',
            is_active: room.is_active,
            lat: room.lat?.toString() || '',
            lng: room.lng?.toString() || '',
          }
        : { ...blank, building_id: buildings[0]?.id || '' },
    )
  }
  async function save(e: React.FormEvent) {
    e.preventDefault()
    if (!form) return
    if ((form.lat === '') !== (form.lng === '')) {
      setMessage('Enter both latitude and longitude, or leave both blank.')
      return
    }
    setBusy(true)
    setMessage('')
    const payload = {
      id: form.id.trim(),
      building_id: form.building_id,
      name: form.name.trim(),
      type: form.type.trim(),
      capacity: Number(form.capacity),
      floor: form.floor.trim() || null,
      description: form.description.trim() || null,
      image_url: form.image_url || null,
      is_active: form.is_active,
      lat: form.lat === '' ? null : Number(form.lat),
      lng: form.lng === '' ? null : Number(form.lng),
    }
    let uploadPath: string | null = null
    if (file) {
      if (!file.type.startsWith('image/')) {
        setMessage('Select an image file.')
        setBusy(false)
        return
      }
      uploadPath = `${form.id.trim()}/${crypto.randomUUID()}-${file.name.replace(/[^a-zA-Z0-9._-]/g, '_')}`
      const uploaded = await supabase.storage
        .from('room-images')
        .upload(uploadPath, file, { contentType: file.type })
      if (uploaded.error) {
        setMessage(errorText(uploaded.error))
        setBusy(false)
        return
      }
      payload.image_url = supabase.storage
        .from('room-images')
        .getPublicUrl(uploadPath).data.publicUrl
    }
    const result = originalId
      ? await supabase
          .from('rooms')
          .update(payload)
          .eq('id', originalId)
          .select('id')
          .single()
      : await supabase.from('rooms').insert(payload).select('id').single()
    if (result.error) {
      if (uploadPath)
        await supabase.storage.from('room-images').remove([uploadPath])
      setMessage(errorText(result.error))
      setBusy(false)
      return
    }
    const existing =
      rows
        .find((r) => r.id === originalId)
        ?.room_facilities.map((f) => f.facility_id) || []
    const remove = existing.filter((id) => !selected.includes(id))
    const add = selected.filter((id) => !existing.includes(id))
    const changes = await Promise.all([
      remove.length
        ? supabase
            .from('room_facilities')
            .delete()
            .eq('room_id', payload.id)
            .in('facility_id', remove)
        : Promise.resolve({ error: null }),
      add.length
        ? supabase
            .from('room_facilities')
            .insert(
              add.map((facility_id) => ({ room_id: payload.id, facility_id })),
            )
        : Promise.resolve({ error: null }),
    ])
    if (changes[0].error || changes[1].error)
      setMessage(
        `Room saved, but facilities could not be updated: ${errorText(changes[0].error || changes[1].error)}`,
      )
    else {
      setForm(null)
      notify(originalId ? 'Room updated' : 'Room added')
    }
    await load()
    setBusy(false)
  }
  return (
    <>
      <PageHeader
        title="Rooms"
        subtitle="Manage rooms and availability"
        actions={<Button onClick={() => edit()}>Add room</Button>}
      />
      <PageState
        loading={loading}
        error={error}
        empty={!rows.length}
        noun="rooms"
        emptyTitle="No rooms yet"
        emptyDescription="Add a room to make it available for booking."
        emptyActionLabel="Add room"
        onRetry={refresh}
        onClear={() => edit()}
      >
        <div className="room-grid">
          {rows.map((r) => (
            <Card className="room-card" key={r.id}>
              <div className="room-image">
                {r.image_url && <img src={r.image_url} alt={r.name} />}
              </div>
              <div className="room-content">
                <div className="room-title">
                  <strong title={r.name}>{r.name}</strong>
                  <StatusChip status={r.is_active ? 'active' : 'inactive'} />
                </div>
                <p>
                  {r.buildings?.name} · Level {r.floor || '—'} · up to{' '}
                  {r.capacity}
                </p>
                <Button
                  variant="secondary"
                  size="small"
                  onClick={() => edit(r)}
                >
                  Edit
                </Button>
              </div>
            </Card>
          ))}
        </div>
      </PageState>
      {form && (
        <Modal
          title={originalId ? 'Edit room' : 'Add room'}
          busy={busy}
          onClose={() => setForm(null)}
        >
          <form className="form-grid" onSubmit={save}>
            <label className="wide">
              Room name
              <input
                required
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
              />
            </label>
            <div className="three-fields wide">
              <label>
                Building
                <select
                  required
                  value={form.building_id}
                  onChange={(e) =>
                    setForm({ ...form, building_id: e.target.value })
                  }
                >
                  {buildings.map((b) => (
                    <option key={b.id} value={b.id}>
                      {b.name}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Level
                <input
                  value={form.floor}
                  onChange={(e) => setForm({ ...form, floor: e.target.value })}
                />
              </label>
              <label>
                Capacity
                <input
                  required
                  type="number"
                  min="1"
                  step="1"
                  value={form.capacity}
                  onChange={(e) =>
                    setForm({ ...form, capacity: Number(e.target.value) })
                  }
                />
              </label>
            </div>
            <div className="wide">
              <h4>Photo</h4>
              <div className="photo-upload">
                <div className="photo-preview">
                  {preview || form.image_url ? (
                    <img src={preview || form.image_url} alt="Room preview" />
                  ) : (
                    <Icon name="image" size={24} />
                  )}
                </div>
                <label className="upload-area">
                  {file ? file.name : 'Replace image'}
                  <input
                    type="file"
                    accept="image/*"
                    onChange={(e) => setFile(e.target.files?.[0] || null)}
                  />
                </label>
              </div>
            </div>
            <details className="wide" open={!originalId}>
              <summary>Room settings</summary>
              <div className="form-grid extra-fields">
                <label>
                  Room ID
                  <input
                    required
                    value={form.id}
                    disabled={!!originalId}
                    onChange={(e) => setForm({ ...form, id: e.target.value })}
                  />
                </label>
                <label>
                  Type
                  <input
                    required
                    value={form.type}
                    onChange={(e) => setForm({ ...form, type: e.target.value })}
                  />
                </label>
                <label>
                  Latitude
                  <input
                    type="number"
                    min="-90"
                    max="90"
                    step="any"
                    value={form.lat}
                    onChange={(e) => setForm({ ...form, lat: e.target.value })}
                  />
                </label>
                <label>
                  Longitude
                  <input
                    type="number"
                    min="-180"
                    max="180"
                    step="any"
                    value={form.lng}
                    onChange={(e) => setForm({ ...form, lng: e.target.value })}
                  />
                </label>
                <label className="wide">
                  Description
                  <textarea
                    value={form.description}
                    onChange={(e) =>
                      setForm({ ...form, description: e.target.value })
                    }
                  />
                </label>
                <fieldset className="wide">
                  <legend>Facilities</legend>
                  {facilities.map((f) => (
                    <label className="check" key={f.id}>
                      <input
                        type="checkbox"
                        checked={selected.includes(f.id)}
                        onChange={(e) =>
                          setSelected(
                            e.target.checked
                              ? [...selected, f.id]
                              : selected.filter((id) => id !== f.id),
                          )
                        }
                      />
                      {f.name}
                    </label>
                  ))}
                </fieldset>
                <label className="check wide">
                  <input
                    type="checkbox"
                    checked={form.is_active}
                    onChange={(e) =>
                      setForm({ ...form, is_active: e.target.checked })
                    }
                  />
                  Active
                </label>
              </div>
            </details>
            {message && (
              <p className="field-error wide" role="alert">
                {message}
              </p>
            )}
            <div className="modal-actions wide">
              <Button
                type="button"
                variant="ghost"
                disabled={busy}
                onClick={() => setForm(null)}
              >
                Cancel
              </Button>
              <Button type="submit" loading={busy}>
                {busy ? 'Saving…' : 'Save changes'}
              </Button>
            </div>
          </form>
        </Modal>
      )}
    </>
  )
}
