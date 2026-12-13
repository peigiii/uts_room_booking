import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
} from 'react'
import type { ReactNode } from 'react'
type ToastKind = 'success' | 'error'
type Notify = (message: string, kind?: ToastKind) => void
const Notifications = createContext<{ notify: Notify } | null>(null)
export function Toast({
  message,
  onDismiss,
  kind = 'success',
}: {
  message: string
  onDismiss: () => void
  kind?: ToastKind
}) {
  const dismiss = useRef(onDismiss)
  dismiss.current = onDismiss
  useEffect(() => {
    if (message) {
      const timer = setTimeout(
        () => dismiss.current(),
        kind === 'error' ? 6000 : 4000,
      )
      return () => clearTimeout(timer)
    }
  }, [message, kind])
  return message ? (
    <div
      className="toast"
      role={kind === 'error' ? 'alert' : 'status'}
      aria-atomic="true"
    >
      {message}
    </div>
  ) : null
}
export function ToastProvider({ children }: { children: ReactNode }) {
  const [toast, setToast] = useState<{
    message: string
    kind: ToastKind
    id: number
  } | null>(null)
  const sequence = useRef(0)
  const notify = useCallback<Notify>(
    (message, kind = 'success') =>
      setToast({ message, kind, id: ++sequence.current }),
    [],
  )
  return (
    <Notifications.Provider value={{ notify }}>
      {children}
      {toast && (
        <Toast
          key={toast.id}
          message={toast.message}
          kind={toast.kind}
          onDismiss={() => setToast(null)}
        />
      )}
    </Notifications.Provider>
  )
}
export function useToast() {
  const value = useContext(Notifications)
  if (!value) throw new Error('useToast requires ToastProvider')
  return value
}
export function useErrorToast(error: string, notify: Notify) {
  useEffect(() => {
    if (error) notify(error, 'error')
  }, [error, notify])
}
