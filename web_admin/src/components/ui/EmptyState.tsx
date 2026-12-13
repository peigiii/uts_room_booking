import { Button } from './Button'
export function EmptyState({
  title = 'No records found',
  description = 'Try a different search or filter',
  onClear,
  actionLabel = 'Clear filters',
}: {
  title?: string
  description?: string
  onClear?: () => void
  actionLabel?: string
}) {
  return (
    <div className="state">
      <h3>{title}</h3>
      <p>{description}</p>
      {onClear && (
        <Button variant="secondary" onClick={onClear}>
          {actionLabel}
        </Button>
      )}
    </div>
  )
}
