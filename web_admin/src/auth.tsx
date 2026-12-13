import { createContext, useContext, useEffect, useState } from 'react'
import type { ReactNode } from 'react'
import type { Session } from '@supabase/supabase-js'
import { supabase, errorText } from './db'
import { useToast } from './components/ui/Toast'

type Profile = {
  id: string
  full_name: string
  role: string
  is_active: boolean
}
type AuthState = {
  session: Session | null
  profile: Profile | null
  loading: boolean
  error: string
  logout: () => Promise<void>
  retry: () => void
}
const Auth = createContext<AuthState>(null!)
export const useAuth = () => useContext(Auth)

export function AuthProvider({ children }: { children: ReactNode }) {
  const { notify } = useToast()
  const [attempt, setAttempt] = useState(0)
  const [session, setSession] = useState<Session | null>(null)
  const [profile, setProfile] = useState<Profile | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  useEffect(() => {
    let request = 0
    async function verify(next: Session | null, announce = false) {
      const id = ++request
      setLoading(true)
      if (!next) {
        setError('')
        setSession(null)
        setProfile(null)
        setLoading(false)
        return
      }
      const result = await supabase
        .from('profiles')
        .select('id,full_name,role,is_active')
        .eq('id', next.user.id)
        .single()
      if (id !== request) return
      if (
        result.error ||
        result.data?.role !== 'admin' ||
        !result.data.is_active
      ) {
        setSession(null)
        setProfile(null)
        setError(result.error ? errorText(result.error) : 'Admin access only')
        setLoading(false)
        await supabase.auth.signOut()
        return
      }
      setError('')
      setSession(next)
      setProfile(result.data)
      setLoading(false)
      if (announce) notify('Logged in')
    }
    void supabase.auth.getSession().then(({ data, error }) => {
      if (error) {
        setError(errorText(error))
        setLoading(false)
      } else void verify(data.session)
    })
    const { data } = supabase.auth.onAuthStateChange((event, next) => {
      if (event === 'SIGNED_IN' || event === 'USER_UPDATED')
        setTimeout(() => void verify(next, true), 0)
      if (event === 'SIGNED_OUT') {
        request++
        setSession(null)
        setProfile(null)
        setLoading(false)
      }
      if (event === 'TOKEN_REFRESHED') setSession(next)
    })
    return () => {
      request++
      data.subscription.unsubscribe()
    }
  }, [attempt, notify])
  return (
    <Auth.Provider
      value={{
        session,
        profile,
        loading,
        error,
        retry: () => setAttempt((value) => value + 1),
        logout: async () => {
          const { error } = await supabase.auth.signOut()
          if (error) throw error
          setSession(null)
          setProfile(null)
        },
      }}
    >
      {children}
    </Auth.Provider>
  )
}
