import { Icon } from '../Icon'
export const statusLabel = (s: string) =>
  s.replace(/_/g, ' ').replace(/^./, (c) => c.toUpperCase())
export function StatusChip({ status, label }: { status: string; label?: string }) {
  const icon = ['approved', 'active', 'resolved'].includes(status)
    ? 'check'
    : status === 'rejected'
      ? 'x'
      : ['cancelled', 'inactive'].includes(status)
        ? 'slash'
        : status === 'completed'
          ? 'double'
          : 'clock'
  return (
    <span className={`badge ${status}`}>
      <Icon name={icon} size={14} />
      {label ?? statusLabel(status)}
    </span>
  )
}
