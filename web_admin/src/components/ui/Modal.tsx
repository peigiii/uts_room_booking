import type { ReactNode } from 'react'
import { Overlay } from '../Overlay'
export type ModalProps = {
  title: string
  onClose: () => void
  children: ReactNode
  footer?: ReactNode
  busy?: boolean
}
export function Modal({
  title,
  onClose,
  children,
  footer,
  busy = false,
}: ModalProps) {
  return (
    <Overlay
      title={title}
      onClose={() => {
        if (!busy) onClose()
      }}
    >
      <h2>{title}</h2>
      <div className="modal-body">{children}</div>
      {footer && <div className="modal-actions">{footer}</div>}
    </Overlay>
  )
}
