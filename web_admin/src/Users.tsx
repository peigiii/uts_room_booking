import { useEffect, useState } from 'react'
import { errorText, supabase } from './db'
import { useAuth } from './auth'
import {
  Button,
  ConfirmDialog,
  DataTable,
  FilterBar,
  PageHeader,
  PageState,
  Toggle,
  useToast,
  useErrorToast,
  statusLabel,
} from './components/ui'
type User = {
  id: string
  full_name: string
  student_staff_id: string | null
  role: string
  is_active: boolean
  created_at: string
  email: string | null
}
export default function Users() {
  const { profile } = useAuth()
  const { notify } = useToast()
  const [pending, setPending] = useState<{
    user: User
    field: 'role' | 'is_active'
    value: string | boolean
  } | null>(null)
  const [rows, setRows] = useState<User[]>([])
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState<string | null>(null)
  useErrorToast(error, notify)
  useErrorToast(message, notify)
  async function load() {
    setLoading(true)
    setError('')
    const [profiles, emails] = await Promise.all([
      supabase
        .from('profiles')
        .select('id,full_name,student_staff_id,role,is_active,created_at')
        .order('created_at', { ascending: false }),
      supabase.rpc('admin_profile_emails'),
    ])
    const failure = profiles.error || emails.error
    if (failure) setError(errorText(failure))
    else {
      const lookup = new Map<string, string>(
        (emails.data || []).map((e: { id: string; email: string }) => [
          e.id,
          e.email,
        ]),
      )
      setRows(
        (profiles.data || []).map((u) => ({
          ...u,
          email: lookup.get(u.id) || null,
        })),
      )
    }
    setLoading(false)
    return !failure
  }
  async function refresh() {
    if (await load()) notify('Users refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  async function update(
    user: User,
    field: 'role' | 'is_active',
    value: string | boolean,
  ) {
    if (user.id === profile?.id) {
      setMessage('You cannot change your own role or activation here.')
      return
    }
    setBusy(user.id)
    setMessage('')
    const { error } = await supabase
      .from('profiles')
      .update({ [field]: value })
      .eq('id', user.id)
    if (error) setMessage(errorText(error))
    else {
      setPending(null)
      notify('User updated')
      await load()
    }
    setBusy(null)
  }
  const visible = rows.filter((u) =>
    `${u.full_name} ${u.student_staff_id || ''} ${u.id}`
      .toLowerCase()
      .includes(search.toLowerCase()),
  )
  return (
    <>
      <PageHeader
        title="Users"
        subtitle="Roles and access"
        actions={
          <Button variant="secondary" onClick={refresh}>
            Refresh
          </Button>
        }
      />
      <FilterBar
        value={search}
        onSearch={setSearch}
        searchLabel="Search users"
        placeholder="Search name or ID"
      />
      {message && !pending && (
        <p className="field-error" role="alert">
          {message}
        </p>
      )}
      <PageState
        loading={loading}
        error={error}
        empty={!visible.length}
        noun="users"
        emptyTitle={search ? undefined : 'No users yet'}
        emptyDescription={
          search ? undefined : 'Registered users will appear here.'
        }
        onRetry={refresh}
        onClear={() => setSearch('')}
      >
        <DataTable
          label="Users"
          rows={visible}
          rowKey={(u) => u.id}
          columns={[
            {
              key: 'user',
              label: 'User',
              render: (u) => (
                <>
                  <strong>
                    {u.full_name || 'Unnamed user'}
                    {u.id === profile?.id ? ' (you)' : ''}
                  </strong>
                  <small className="reference">
                    {u.email || 'Email unavailable'}
                  </small>
                </>
              ),
            },
            {
              key: 'id',
              label: 'ID',
              render: (u) => u.student_staff_id || '—',
            },
            {
              key: 'role',
              label: 'Role',
              render: (u) => (
                <select
                  className="role-select"
                  aria-label={`Role for ${u.full_name}`}
                  disabled={!!busy || u.id === profile?.id}
                  value={u.role}
                  onChange={(e) => {
                    setMessage('')
                    setPending({
                      user: u,
                      field: 'role',
                      value: e.target.value,
                    })
                  }}
                >
                  {['student', 'lecturer', 'admin'].map((role) => (
                    <option key={role} value={role}>
                      {statusLabel(role)}
                    </option>
                  ))}
                </select>
              ),
            },
            {
              key: 'active',
              label: 'Active',
              render: (u) => (
                <Toggle
                  checked={u.is_active}
                  label={`Active for ${u.full_name}`}
                  disabled={!!busy || u.id === profile?.id}
                  onChange={(value) => {
                    setMessage('')
                    setPending({ user: u, field: 'is_active', value })
                  }}
                />
              ),
            },
          ]}
        />
      </PageState>
      {pending && (
        <ConfirmDialog
          title={
            pending.field === 'role'
              ? `Change ${pending.user.full_name}’s role?`
              : `${pending.value ? 'Activate' : 'Deactivate'} ${pending.user.full_name}?`
          }
          description={
            pending.field === 'role'
              ? `Their access will change to ${statusLabel(String(pending.value))}.`
              : pending.value
                ? 'They will be able to log in and book rooms.'
                : 'They will no longer be able to log in or book rooms.'
          }
          confirmLabel={
            pending.field === 'role'
              ? 'Change role'
              : pending.value
                ? 'Activate'
                : 'Deactivate'
          }
          loading={!!busy}
          destructive={pending.field === 'is_active' && !pending.value}
          error={message}
          onClose={() => setPending(null)}
          onConfirm={() => update(pending.user, pending.field, pending.value)}
        />
      )}
    </>
  )
}
