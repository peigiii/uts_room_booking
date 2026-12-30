import { useEffect, useState } from 'react'
import { dateTime, dateRange, errorText, supabase } from './db'
import {
  Button,
  DataTable,
  Drawer,
  FilterBar,
  FormField,
  PageHeader,
  PageState,
  StatusChip,
  useToast,
  useErrorToast,
} from './components/ui'
import type { TableColumn } from './components/ui'

type CheckIn = { checked_in_at: string; checked_out_at: string | null }
type Booking = {
  id: string
  user_id: string
  room_id: string
  start_time: string
  end_time: string
  purpose: string
  attendees: number
  status: string
  admin_note: string | null
  created_at: string
  profiles: { full_name: string; student_staff_id: string | null } | null
  rooms: {
    name: string
    floor: string
    capacity: number
    buildings: { name: string } | null
  } | null
  check_ins: CheckIn | CheckIn[] | null
  booking_documents: {
    id: string
    file_name: string
    file_path: string
    size: number
  }[]
}
export default function Bookings() {
  const { notify } = useToast()
  const [rows, setRows] = useState<Booking[]>([])
  const [rooms, setRooms] = useState<{ id: string; name: string }[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState('')
  const [room, setRoom] = useState('')
  const [from, setFrom] = useState('')
  const [to, setTo] = useState('')
  const [selected, setSelected] = useState<Booking | null>(null)
  const [note, setNote] = useState('')
  const [busy, setBusy] = useState(false)
  const [actionError, setActionError] = useState('')
  useErrorToast(error, notify)
  useErrorToast(actionError, notify)
  async function load() {
    setLoading(true)
    setError('')
    const roomResult = await supabase
      .from('rooms')
      .select('id,name')
      .order('name')
    if (roomResult.error) {
      setError(errorText(roomResult.error))
      setLoading(false)
      return false
    }
    const all: Booking[] = []
    for (let offset = 0; ; offset += 500) {
      const bookings = await supabase
        .from('bookings')
        .select(
          'id,user_id,room_id,start_time,end_time,purpose,attendees,status,admin_note,created_at,profiles(full_name,student_staff_id),rooms(name,floor,capacity,buildings(name)),check_ins(checked_in_at,checked_out_at),booking_documents(id,file_name,file_path,size)',
        )
        .order('created_at', { ascending: false })
        .range(offset, offset + 499)
      if (bookings.error) {
        setError(errorText(bookings.error))
        setLoading(false)
        return false
      }
      all.push(...(bookings.data as unknown as Booking[]))
      if ((bookings.data?.length || 0) < 500) break
    }
    setRows(all)
    setRooms(roomResult.data || [])
    setLoading(false)
    return true
  }
  async function refresh() {
    if (await load()) notify('Bookings refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  const filtered = rows.filter(
    (b) =>
      (!status || b.status === status) &&
      (!room || b.room_id === room) &&
      (!from || b.start_time >= new Date(`${from}T00:00:00`).toISOString()) &&
      (!to || b.start_time <= new Date(`${to}T23:59:59`).toISOString()) &&
      `${b.profiles?.full_name} ${b.rooms?.name} ${b.room_id} ${b.purpose} ${b.id}`
        .toLowerCase()
        .includes(search.toLowerCase()),
  )
  async function decide(next: 'approved' | 'rejected') {
    if (!selected) return
    if (next === 'rejected' && !note.trim()) {
      setActionError('Add an admin note before rejecting this booking.')
      return
    }
    setBusy(true)
    setActionError('')
    const { error } = await supabase
      .from('bookings')
      .update({ status: next, admin_note: note.trim() || null })
      .eq('id', selected.id)
      .eq('status', 'pending')
      .select('id')
      .single()
    if (error) setActionError(errorText(error))
    else {
      setSelected(null)
      notify(`Booking ${next}`)
      await load()
    }
    setBusy(false)
  }
  async function openDocument(path: string) {
    setActionError('')
    const popup = window.open('', '_blank')
    const { data, error } = await supabase.storage
      .from('booking-documents')
      .createSignedUrl(path, 60)
    if (error || !data?.signedUrl) {
      popup?.close()
      setActionError(errorText(error))
      return
    }
    notify('Document opened')
    if (popup) {
      popup.opener = null
      popup.location.href = data.signedUrl
    } else window.location.href = data.signedUrl
  }
  function clear() {
    setSearch('')
    setStatus('')
    setRoom('')
    setFrom('')
    setTo('')
  }
  function open(b: Booking) {
    setSelected(b)
    setNote(b.admin_note || '')
    setActionError('')
  }
  const columns: TableColumn<Booking>[] = [
    {
      key: 'requester',
      label: 'Requester',
      render: (b) => (
        <>
          <Button
            variant="ghost"
            className="row-link"
            title={b.profiles?.full_name || 'Unknown requester'}
            onClick={(e) => {
              e.stopPropagation()
              open(b)
            }}
          >
            {b.profiles?.full_name || 'Unknown requester'}
          </Button>
          <small className="reference">#{b.id.slice(0, 8)}</small>
        </>
      ),
    },
    {
      key: 'room',
      label: 'Room',
      title: (b) => b.rooms?.name || 'Unknown room',
      render: (b) => (
        <span className="truncate">{b.rooms?.name || 'Unknown room'}</span>
      ),
    },
    {
      key: 'time',
      label: 'Time',
      className: 'nowrap',
      render: (b) => dateRange(b.start_time, b.end_time),
    },
    {
      key: 'purpose',
      label: 'Purpose',
      title: (b) => b.purpose,
      render: (b) => <span className="truncate">{b.purpose}</span>,
    },
    {
      key: 'status',
      label: 'Status',
      render: (b) => <StatusChip status={b.status} />,
    },
  ]
  return (
    <>
      <PageHeader
        title="Bookings"
        subtitle="Review and manage room requests"
        actions={
          <Button variant="secondary" onClick={refresh}>
            Refresh
          </Button>
        }
      />
      <FilterBar
        value={search}
        onSearch={setSearch}
        searchLabel="Search bookings"
        placeholder="Search requester or room"
      >
        <select
          className={status ? 'selected' : ''}
          aria-label="Status"
          value={status}
          onChange={(e) => setStatus(e.target.value)}
        >
          <option value="">All statuses</option>
          {['pending', 'approved', 'rejected', 'cancelled', 'completed'].map(
            (s) => (
              <option key={s} value={s}>
                {s[0].toUpperCase() + s.slice(1)}
              </option>
            ),
          )}
        </select>
        <select
          className={room ? 'selected' : ''}
          aria-label="Room"
          value={room}
          onChange={(e) => setRoom(e.target.value)}
        >
          <option value="">All rooms</option>
          {rooms.map((r) => (
            <option key={r.id} value={r.id}>
              {r.name}
            </option>
          ))}
        </select>
        <label>
          From
          <input
            type="date"
            value={from}
            onChange={(e) => setFrom(e.target.value)}
          />
        </label>
        <label>
          To
          <input
            type="date"
            value={to}
            onChange={(e) => setTo(e.target.value)}
          />
        </label>
      </FilterBar>
      <PageState
        loading={loading}
        error={error}
        empty={!filtered.length}
        noun="bookings"
        onRetry={refresh}
        onClear={clear}
      >
        <DataTable
          label="Bookings"
          className="bookings-table"
          rows={filtered}
          columns={columns}
          rowKey={(b) => b.id}
          selectedKey={selected?.id}
          onRowClick={open}
        />
      </PageState>
      {selected && (
        <Drawer
          title="Booking request"
          reference={selected.id}
          status={selected.status}
          busy={busy}
          onClose={() => setSelected(null)}
          footer={
            selected.status === 'pending' ? (
              <>
                <Button
                  variant="danger"
                  loading={busy}
                  onClick={() => decide('rejected')}
                >
                  Reject
                </Button>
                <Button loading={busy} onClick={() => decide('approved')}>
                  Approve
                </Button>
              </>
            ) : undefined
          }
        >
          <section>
            <h4>Requester</h4>
            <strong>
              {selected.profiles?.full_name || 'Unknown requester'}
            </strong>
            <p>
              {selected.profiles?.student_staff_id || 'No student / staff ID'}
            </p>
          </section>
          <section>
            <h4>Room</h4>
            <strong>{selected.rooms?.name || 'Unknown room'}</strong>
            <p>
              {selected.rooms?.buildings?.name} · Level{' '}
              {selected.rooms?.floor || '—'} · up to{' '}
              {selected.rooms?.capacity || '—'} people
            </p>
          </section>
          <section>
            <h4>Time</h4>
            <strong>{dateRange(selected.start_time, selected.end_time)}</strong>
          </section>
          <section>
            <h4>Purpose</h4>
            <p className="body-text">
              {selected.purpose} · {selected.attendees} participants
            </p>
          </section>
          <section>
            <h4>Documents</h4>
            {selected.booking_documents.length ? (
              selected.booking_documents.map((d) => (
                <div className="document-row" key={d.id}>
                  <div className="truncate" title={d.file_name}>
                    <strong>{d.file_name}</strong>
                    <small>
                      {d.size >= 1048576
                        ? `${(d.size / 1048576).toFixed(1)} MB`
                        : `${Math.ceil(d.size / 1024)} KB`}
                    </small>
                  </div>
                  <Button
                    variant="ghost"
                    size="small"
                    onClick={() => openDocument(d.file_path)}
                  >
                    Open
                  </Button>
                </div>
              ))
            ) : (
              <p>No documents attached</p>
            )}
          </section>
          <section>
            <h4>Status timeline</h4>
            <ol className="timeline">
              <li className="done">
                <span>Submitted</span>
                <small>{dateTime(selected.created_at)}</small>
              </li>
              <li
                className={selected.status === 'pending' ? 'current' : 'done'}
              >
                {selected.status === 'pending' ? 'Awaiting review' : 'Reviewed'}
              </li>
              <li className={selected.status === 'pending' ? 'future' : 'done'}>
                {selected.status === 'pending'
                  ? 'Approved'
                  : selected.status[0].toUpperCase() + selected.status.slice(1)}
              </li>
            </ol>
          </section>
          <FormField
            label="Admin note"
            multiline
            placeholder="Add a note for the requester (required for reject)"
            value={note}
            error={actionError}
            onChange={(e) => {
              setNote(e.target.value)
              setActionError('')
            }}
            disabled={selected.status !== 'pending' || busy}
          />
        </Drawer>
      )}
    </>
  )
}
