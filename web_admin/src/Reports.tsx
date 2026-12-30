import { useEffect, useState } from 'react'
import { dateTime, errorText, supabase } from './db'
import {
  Button,
  DataTable,
  Drawer,
  FormField,
  EmptyState,
  ErrorState,
  Skeleton,
  PageHeader,
  PageState,
  StatusChip,
  useToast,
  useErrorToast,
  statusLabel,
} from './components/ui'

type Report = {
  id: string
  room_id: string
  user_id: string
  description: string
  image_path: string | null
  status: string
  created_at: string
  category: string | null
  resolution_note: string | null
  rooms: { name: string } | null
  profiles: { full_name: string } | null
}
// Reports sent by older app versions keep the category in the description's first line.
const legacyCategory = /^Category: ([^\n]+)\n+/
const categoryOf = (r: Report) =>
  legacyCategory.exec(r.description)?.[1].trim() || r.category || 'General'
const descriptionOf = (r: Report) => r.description.replace(legacyCategory, '')
export default function Reports() {
  const { notify } = useToast()
  const [selected, setSelected] = useState<Report | null>(null)
  const [note, setNote] = useState('')
  const [image, setImage] = useState('')
  const [imageError, setImageError] = useState('')
  const [imageLoading, setImageLoading] = useState(false)
  const [imageAttempt, setImageAttempt] = useState(0)
  const [rows, setRows] = useState<Report[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState<string | null>(null)
  useErrorToast(error, notify)
  useErrorToast(message, notify)
  useErrorToast(imageError, notify)
  async function load() {
    setLoading(true)
    setError('')
    const { data, error } = await supabase
      .from('room_reports')
      .select(
        'id,room_id,user_id,description,image_path,status,created_at,category,resolution_note,rooms(name),profiles(full_name)',
      )
      .order('created_at', { ascending: false })
    if (error) setError(errorText(error))
    else setRows(data as unknown as Report[])
    setLoading(false)
    return !error
  }
  async function refresh() {
    if (await load()) notify('Reports refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  async function change(id: string, status: string) {
    setBusy(id)
    setMessage('')
    const { error } = await supabase
      .from('room_reports')
      .update({ status, resolution_note: note.trim() || null })
      .eq('id', id)
      .select('id')
      .single()
    if (error) setMessage(errorText(error))
    else {
      setSelected(null)
      notify(
        status === 'resolved' ? 'Report resolved' : 'Report marked in progress',
      )
      await load()
    }
    setBusy(null)
  }
  useEffect(() => {
    let active = true
    setImage('')
    setImageError('')
    setImageLoading(!!selected?.image_path)
    if (selected?.image_path)
      void supabase.storage
        .from('report-images')
        .createSignedUrl(selected.image_path, 3600)
        .then(({ data, error }) => {
          if (active) {
            setImageLoading(false)
            if (error) setImageError(errorText(error))
            else setImage(data?.signedUrl || '')
          }
        })
    return () => {
      active = false
    }
  }, [selected?.id, selected?.image_path, imageAttempt])
  function open(r: Report) {
    setImageAttempt(0)
    setSelected(r)
    setNote(r.resolution_note || '')
    setMessage('')
  }
  return (
    <>
      <PageHeader
        title="Reports"
        subtitle="Problems reported from rooms"
        actions={
          <Button variant="secondary" onClick={refresh}>
            Refresh
          </Button>
        }
      />
      <PageState
        loading={loading}
        error={error}
        empty={!rows.length}
        noun="reports"
        emptyTitle="No reports yet"
        emptyDescription="Problems reported from rooms will appear here."
        emptyActionLabel="Refresh"
        onRetry={refresh}
        onClear={refresh}
      >
        <DataTable
          label="Reports"
          rows={rows}
          rowKey={(r) => r.id}
          selectedKey={selected?.id}
          onRowClick={open}
          columns={[
            {
              key: 'room',
              label: 'Room',
              render: (r) => (
                <>
                  <Button
                    variant="ghost"
                    className="row-link"
                    title={r.rooms?.name || 'Unknown room'}
                    onClick={(e) => {
                      e.stopPropagation()
                      open(r)
                    }}
                  >
                    {r.rooms?.name || 'Unknown room'}
                  </Button>
                  <small className="reference">#{r.id.slice(0, 8)}</small>
                </>
              ),
            },
            {
              key: 'category',
              label: 'Category',
              render: categoryOf,
            },
            {
              key: 'description',
              label: 'Description',
              title: descriptionOf,
              render: (r) => <span className="truncate">{descriptionOf(r)}</span>,
            },
            {
              key: 'date',
              label: 'Date',
              className: 'nowrap',
              render: (r) => dateTime(r.created_at),
            },
            {
              key: 'status',
              label: 'Status',
              render: (r) => <StatusChip status={r.status} />,
            },
          ]}
        />
      </PageState>
      {selected && (
        <Drawer
          title="Problem report"
          reference={selected.id}
          status={selected.status}
          busy={!!busy}
          onClose={() => setSelected(null)}
          footer={
            selected.status !== 'resolved' ? (
              <>
                <Button
                  variant="secondary"
                  disabled={!!busy || selected.status === 'in_progress'}
                  onClick={() => change(selected.id, 'in_progress')}
                >
                  Mark in progress
                </Button>
                <Button
                  loading={!!busy}
                  onClick={() => change(selected.id, 'resolved')}
                >
                  Resolve
                </Button>
              </>
            ) : undefined
          }
        >
          <div className="report-photo">
            {image ? (
              <img
                src={image}
                onLoad={() => {
                  if (imageAttempt > 0) notify('Photo loaded')
                }}
                alt={`Reported issue in ${selected.rooms?.name || 'Unknown room'}`}
                onError={() => {
                  setImage('')
                  setImageError('Photo could not be loaded')
                }}
              />
            ) : imageLoading ? (
              <Skeleton width="85%" height={140} />
            ) : imageError ? (
              <ErrorState
                title="Photo unavailable"
                description={imageError}
                onRetry={() => setImageAttempt((value) => value + 1)}
              />
            ) : (
              <EmptyState
                title="No photo attached"
                description="This report has no photo."
              />
            )}
          </div>
          <section>
            <strong>
              {selected.rooms?.name || 'Unknown room'} ·{' '}
              {categoryOf(selected)}
            </strong>
            <p className="report-description">{descriptionOf(selected)}</p>
          </section>
          <FormField
            label="Status"
            readOnly
            value={statusLabel(selected.status)}
          />
          <FormField
            label="Resolution note"
            multiline
            placeholder="Optional"
            value={note}
            disabled={!!busy || selected.status === 'resolved'}
            onChange={(e) => setNote(e.target.value)}
            error={message}
          />
        </Drawer>
      )}
    </>
  )
}
