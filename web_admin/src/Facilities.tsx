import { useEffect, useState } from 'react'
import { errorText, supabase } from './db'
import {
  Button,
  Card,
  DataTable,
  FormField,
  PageHeader,
  PageState,
  useToast,
  useErrorToast,
} from './components/ui'
type Facility = {
  id: string
  name: string
  room_facilities: { room_id: string }[]
}
export default function Facilities() {
  const { notify } = useToast()
  const [rows, setRows] = useState<Facility[]>([])
  const [name, setName] = useState('')
  const [editing, setEditing] = useState<string | null>(null)
  const [loading, setLoading] = useState(true)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const [message, setMessage] = useState('')
  useErrorToast(error, notify)
  useErrorToast(message, notify)
  async function load() {
    setLoading(true)
    setError('')
    const { data, error } = await supabase
      .from('facilities')
      .select('id,name,room_facilities(room_id)')
      .order('name')
    if (error) setError(errorText(error))
    else setRows(data as Facility[])
    setLoading(false)
    return !error
  }
  async function refresh() {
    if (await load()) notify('Facilities refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  async function save(e: React.FormEvent) {
    e.preventDefault()
    setBusy(true)
    setMessage('')
    const result = editing
      ? await supabase
          .from('facilities')
          .update({ name: name.trim() })
          .eq('id', editing)
      : await supabase.from('facilities').insert({ name: name.trim() })
    if (result.error) setMessage(errorText(result.error))
    else {
      notify(editing ? 'Facility updated' : 'Facility added')
      setName('')
      setEditing(null)
      await load()
    }
    setBusy(false)
  }
  return (
    <>
      <PageHeader
        title="Facilities"
        subtitle="Equipment that rooms can offer"
        actions={
          <Button
            onClick={() => document.getElementById('facility-name')?.focus()}
          >
            Add facility
          </Button>
        }
      />
      <div className="facilities-layout">
        <div>
          <PageState
            loading={loading}
            error={error}
            empty={!rows.length}
            noun="facilities"
            emptyTitle="No facilities yet"
            emptyDescription="Add the equipment that rooms can offer."
            emptyActionLabel="Add facility"
            onRetry={refresh}
            onClear={() => document.getElementById('facility-name')?.focus()}
          >
            <DataTable
              label="Facilities"
              className="facilities-table"
              rows={rows}
              rowKey={(row) => row.id}
              columns={[
                {
                  key: 'name',
                  label: 'Facility',
                  title: (row) => row.name,
                  render: (row) => (
                    <strong className="truncate">{row.name}</strong>
                  ),
                },
                {
                  key: 'used',
                  label: 'Used in',
                  render: (row) => `${row.room_facilities.length} rooms`,
                },
                {
                  key: 'edit',
                  label: 'Actions',
                  render: (row) => (
                    <Button
                      variant="ghost"
                      size="small"
                      onClick={() => {
                        setEditing(row.id)
                        setName(row.name)
                        setMessage('')
                        document.getElementById('facility-name')?.focus()
                      }}
                    >
                      Edit
                    </Button>
                  ),
                },
              ]}
            />
          </PageState>
        </div>
        <form onSubmit={save}>
          <Card className="facility-form">
            <h2>{editing ? 'Edit facility' : 'New facility'}</h2>
            <FormField
              label="Name"
              id="facility-name"
              required
              pattern=".*\S.*"
              placeholder="e.g. Smart TV"
              value={name}
              error={message}
              onChange={(e) => setName(e.target.value)}
            />
            <Button type="submit" loading={busy}>
              {editing ? 'Save changes' : 'Add facility'}
            </Button>
            {editing && (
              <Button
                variant="ghost"
                onClick={() => {
                  setEditing(null)
                  setName('')
                }}
              >
                Cancel
              </Button>
            )}
          </Card>
        </form>
      </div>
    </>
  )
}
