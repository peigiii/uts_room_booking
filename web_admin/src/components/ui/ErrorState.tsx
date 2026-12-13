import { Button } from './Button'
export function ErrorState({
  title = 'Something went wrong',
  description = 'Please try again',
  onRetry,
}: {
  title?: string
  description?: string
  onRetry?: () => void
}) {
  return (
    <div className="state" role="alert">
      <h3>{title}</h3>
      <p>{description}</p>
      {onRetry && <Button onClick={onRetry}>Retry</Button>}
    </div>
  )
}
