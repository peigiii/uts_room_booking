import { createClient } from '@supabase/supabase-js'

export const supabase = createClient(
  import.meta.env.VITE_SUPABASE_URL || 'https://example.supabase.co',
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY || 'missing-publishable-key',
)

export function errorText(error: { code?: string; message?: string } | null) {
  if (!error) return 'Something went wrong.'
  if (error.code === '23P01' || /overlap/i.test(error.message || ''))
    return 'This time overlaps another booking or maintenance block.'
  if (
    error.code === '42501' ||
    /permission|policy|row-level security/i.test(error.message || '')
  )
    return 'Permission denied by the database. Check that your admin account is active.'
  if (error.code === '23503')
    return 'This record is in use and cannot be deleted.'
  if (error.code === 'PGRST116')
    return 'The record changed. Refresh and try again.'
  return error.message || 'Something went wrong.'
}
const zone = 'Asia/Kuala_Lumpur'
export const shortDate = (s: string | Date) =>
  new Intl.DateTimeFormat('en-GB', {
    timeZone: zone,
    weekday: 'short',
    day: 'numeric',
    month: 'short',
  })
    .format(new Date(s))
    .replace(',', '')
export const time = (s: string) =>
  new Intl.DateTimeFormat('en-GB', {
    timeZone: zone,
    hour: '2-digit',
    minute: '2-digit',
    hourCycle: 'h23',
  }).format(new Date(s))
export const dateTime = (s: string) => `${shortDate(s)}, ${time(s)}`
export const dateRange = (start: string, end: string) =>
  `${dateTime(start)}–${shortDate(start) === shortDate(end) ? time(end) : dateTime(end)}`
