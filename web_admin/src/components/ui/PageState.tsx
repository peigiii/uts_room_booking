import type { ReactNode } from 'react'
import { Card } from './Card'
import { Skeleton } from './Skeleton'
import { EmptyState } from './EmptyState'
import { ErrorState } from './ErrorState'
export function PageState({
  loading,
  error,
  empty,
  children,
  onRetry,
  onClear,
  noun = 'records',
  emptyTitle,
  emptyDescription,
  emptyActionLabel,
}: {
  loading: boolean
  error: string
  empty?: boolean
  children: ReactNode
  onRetry?: () => void
  onClear?: () => void
  emptyTitle?: string
  emptyDescription?: string
  emptyActionLabel?: string
  noun?: string
}) {
  if (loading)
    return (
      <Card className="skeletons" role="status" aria-label="Loading">
        {[90, 70, 80, 60, 85].map((w, i) => (
          <Skeleton key={i} width={`${w}%`} />
        ))}
      </Card>
    )
  if (error)
    return (
      <ErrorState
        description={`We couldn’t load ${noun}. ${error}`}
        onRetry={onRetry}
      />
    )
  if (empty)
    return (
      <EmptyState
        title={emptyTitle || `No ${noun} match your filters`}
        description={emptyDescription}
        actionLabel={emptyActionLabel}
        onClear={onClear}
      />
    )
  return <>{children}</>
}
