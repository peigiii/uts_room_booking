import type { ReactNode } from 'react'
import { Overlay } from '../Overlay'
import { Icon } from '../Icon'
import { StatusChip } from './StatusChip'
import { Button } from './Button'
export type DrawerProps = {
  title: string
  reference?: string
  status?: string
  onClose: () => void
  children: ReactNode
  footer?: ReactNode
  busy?: boolean
}
export function Drawer({
  title,
  reference,
  status,
  onClose,
  children,
  footer,
  busy = false,
}: DrawerProps) {
  const close = () => {
    if (!busy) onClose()
  }
  return (
    <Overlay kind="drawer" title={title} onClose={close}>
      <div className="drawer-head">
        <div>
          <h2>{title}</h2>
          {reference && (
            <small className="reference">
              #{reference.replace(/^#/, '').slice(0, 8)}
            </small>
          )}
        </div>
        {status && <StatusChip status={status} />}
        <Button
          variant="ghost"
          className="icon-button"
          aria-label="Close drawer"
          disabled={busy}
          onClick={close}
        >
          <Icon name="x" />
        </Button>
      </div>
      <div className="drawer-body">{children}</div>
      {footer && <div className="drawer-actions">{footer}</div>}
    </Overlay>
  )
}
