import type { CSSProperties } from 'react'
export function Skeleton({
  width = '100%',
  height = 14,
}: {
  width?: CSSProperties['width']
  height?: number
}) {
  return (
    <div className="skeleton" aria-hidden="true" style={{ width, height }} />
  )
}
