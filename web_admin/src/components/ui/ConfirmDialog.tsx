import type { ReactNode } from 'react'
import { Overlay } from '../Overlay'
import { Button } from './Button'
export function ConfirmDialog({
  title,
  description,
  confirmLabel = 'Confirm',
  onConfirm,
  onClose,
  loading = false,
  destructive = false,
  error,
}: {
  title: string
  description: ReactNode
  confirmLabel?: string
  onConfirm: () => void
  onClose: () => void
  loading?: boolean
  destructive?: boolean
  error?: string
}) {
  return (
    <Overlay
      kind="confirm"
      title={title}
      onClose={() => {
        if (!loading) onClose()
      }}
    >
      <h2>{title}</h2>
      <p>{description}</p>
      {error && (
        <p className="field-error" role="alert">
          {error}
        </p>
      )}
      <div className="modal-actions">
        <Button variant="ghost" disabled={loading} onClick={onClose}>
          Cancel
        </Button>
        <Button
          variant={destructive ? 'danger' : 'primary'}
          loading={loading}
          onClick={onConfirm}
        >
          {confirmLabel}
        </Button>
      </div>
    </Overlay>
  )
}
