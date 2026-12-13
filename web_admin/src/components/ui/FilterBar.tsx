import type { ReactNode } from 'react'
export function FilterBar({
  value,
  onSearch,
  placeholder = 'Search',
  searchLabel = 'Search',
  children,
}: {
  value: string
  onSearch: (value: string) => void
  placeholder?: string
  searchLabel?: string
  children?: ReactNode
}) {
  return (
    <div className="filters" role="search">
      <input
        type="search"
        aria-label={searchLabel}
        placeholder={placeholder}
        value={value}
        onChange={(e) => onSearch(e.target.value)}
      />
      {children}
    </div>
  )
}
