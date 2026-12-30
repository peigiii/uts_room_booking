import type { ReactNode } from 'react'

const paths: Record<string, ReactNode> = {
  clock: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="M12 6v6l4 3" />
    </>
  ),
  dashboard: (
    <>
      <path d="m3 10 9-7 9 7M5 9v12h14V9" />
    </>
  ),
  bookings: (
    <>
      <rect x="4" y="5" width="16" height="16" rx="1" />
      <path d="M8 2v6m8-6v6M4 11h16" />
    </>
  ),
  rooms: (
    <><path d="M4 21h16M6 21V4l10-2v19M16 5h3v16M12 11v2" /></>
  ),
  facilities: (
    <><rect x="3" y="4" width="18" height="13" rx="2" /><path d="M8 21h8m-4-4v4" /></>
  ),
  reports: (
    <>
      <path d="M5 3h14v18H5zM9 7h6M9 11h6M9 15h4" />
    </>
  ),
  users: (
    <>
      <circle cx="9" cy="7" r="4" />
      <path d="M2 21v-2a7 7 0 0 1 14 0v2M17 3a4 4 0 0 1 0 8m2 3a7 7 0 0 1 3 6" />
    </>
  ),
  check: <path d="m5 12 4 4L19 6" />,
  x: <path d="m6 6 12 12M6 18 18 6" />,
  slash: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="m6 18 12-12" />
    </>
  ),
  double: (
    <>
      <path d="m2 12 5 5L18 6m-7 10 3 2L23 8" />
    </>
  ),
  menu: <path d="M3 5h18M3 12h18M3 19h18" />,
  search: (
    <>
      <circle cx="10" cy="10" r="6" />
      <path d="m15 15 6 6" />
    </>
  ),
  image: (
    <>
      <rect x="3" y="3" width="18" height="18" rx="3" />
      <circle cx="8" cy="8" r="1" />
      <path d="m3 17 5-5 4 4 4-6 5 7" />
    </>
  ),
}
export function Icon({ name, size = 18 }: { name: string; size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.8"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      {paths[name] || paths.clock}
    </svg>
  )
}
