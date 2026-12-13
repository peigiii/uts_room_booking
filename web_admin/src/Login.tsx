import { useState } from 'react'
import { Navigate } from 'react-router'
import { useAuth } from './auth'
import { supabase, errorText } from './db'
import Layout from './components/Layout'
import {
  Button,
  Card,
  ErrorState,
  FormField,
  Icon,
  PageState,
  useErrorToast,
  useToast,
} from './components/ui'

export default function Login() {
  const { session, loading, error, retry } = useAuth()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false)
  const { notify } = useToast()
  useErrorToast(error || message, notify)
  if (loading)
    return (
      <Layout variant="auth">
        <div className="login-loading">
          <PageState loading error="">
            {null}
          </PageState>
        </div>
      </Layout>
    )
  if (session) return <Navigate to="/" replace />
  async function submit(e: React.FormEvent) {
    e.preventDefault()
    if (password.length < 8) {
      setMessage('Password must be at least 8 characters')
      return
    }
    setBusy(true)
    setMessage('')
    const { error } = await supabase.auth.signInWithPassword({
      email: email.trim(),
      password,
    })
    if (error) setMessage(errorText(error))
    setBusy(false)
  }
  return (
    <Layout variant="auth">
      <Card className="login-card">
        <form className="login-form" onSubmit={submit}>
          <div className="brand-mark login-logo">
            <Icon name="clock" size={28} />
          </div>
          <h1>UTS SmartRoom Admin</h1>
          <p>Sign in to manage bookings and rooms</p>
          {error && (
            <ErrorState
              title="Sign-in unavailable"
              description={error}
              onRetry={retry}
            />
          )}
          <FormField
            label="Email"
            type="email"
            placeholder="admin@uts.edu.my"
            required
            autoComplete="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
          <FormField
            label="Password"
            type="password"
            required
            autoComplete="current-password"
            value={password}
            error={message}
            onChange={(e) => setPassword(e.target.value)}
          />
          <Button type="submit" loading={busy}>
            {busy ? 'Logging in…' : 'Log in'}
          </Button>
        </form>
      </Card>
    </Layout>
  )
}
