import { useEffect, useState } from 'react'
import {
  CartesianGrid,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts'
import { errorText, shortDate, supabase } from './db'
import {
  Button,
  Card,
  EmptyState,
  Icon,
  PageHeader,
  PageState,
  useToast,
  useErrorToast,
} from './components/ui'

type Booking = {
  id: string
  room_id: string
  created_at: string
  start_time: string
  end_time: string
  status: string
}
type Room = {
  id: string
  is_active: boolean
  buildings: { name: string } | null
}
type Day = { day: string; requested: number; approved: number }
const localDay = (d: Date | string) =>
  new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Kuala_Lumpur',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(new Date(d))
export default function Dashboard() {
  const { notify } = useToast()
  const [stats, setStats] = useState<number[]>([])
  const [captions, setCaptions] = useState<string[]>([])
  const [days, setDays] = useState<Day[]>([])
  const [buildings, setBuildings] = useState<{ name: string; count: number }[]>(
    [],
  )
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  useErrorToast(error, notify)
  async function load() {
    setLoading(true)
    setError('')
    const today = localDay(new Date()),
      start = new Date(`${today}T00:00:00+08:00`).getTime()
    const end = start + 86400000,
      weekStart = start - 6 * 86400000
    const monthStart = new Date(
      `${today.slice(0, 7)}-01T00:00:00+08:00`,
    ).getTime()
    const [roomResult, pending, aged, reports, inProgress] = await Promise.all([
      supabase.from('rooms').select('id,is_active,buildings(name)'),
      supabase
        .from('bookings')
        .select('id', { count: 'exact', head: true })
        .eq('status', 'pending'),
      supabase
        .from('bookings')
        .select('id', { count: 'exact', head: true })
        .eq('status', 'pending')
        .lt('created_at', new Date(Date.now() - 86400000).toISOString()),
      supabase
        .from('room_reports')
        .select('id', { count: 'exact', head: true })
        .in('status', ['open', 'in_progress']),
      supabase
        .from('room_reports')
        .select('id', { count: 'exact', head: true })
        .eq('status', 'in_progress'),
    ])
    const failure =
      roomResult.error ||
      pending.error ||
      aged.error ||
      reports.error ||
      inProgress.error
    if (failure) {
      setError(errorText(failure))
      setLoading(false)
      return false
    }
    const bookings: Booking[] = []
    for (let offset = 0; ; offset += 500) {
      const page = await supabase
        .from('bookings')
        .select('id,room_id,created_at,start_time,end_time,status')
        .or(
          `created_at.gte.${new Date(weekStart).toISOString()},start_time.gte.${new Date(Math.min(weekStart, monthStart)).toISOString()}`,
        )
        .order('id')
        .range(offset, offset + 499)
      if (page.error) {
        setError(errorText(page.error))
        setLoading(false)
        return false
      }
      bookings.push(...(page.data as Booking[]))
      if (page.data.length < 500) break
    }
    const rooms = roomResult.data as unknown as Room[]
    const activeIds = new Set(rooms.filter((r) => r.is_active).map((r) => r.id))
    const approved = bookings.filter((b) =>
      ['approved', 'completed'].includes(b.status),
    )
    const todayCount = bookings.filter(
      (b) =>
        localDay(b.start_time) === today &&
        ['approved', 'completed'].includes(b.status),
    ).length
    const yesterday = localDay(new Date(start - 86400000))
    const yesterdayCount = bookings.filter(
      (b) =>
        localDay(b.start_time) === yesterday &&
        ['approved', 'completed'].includes(b.status),
    ).length
    const hours = approved
      .filter((b) => activeIds.has(b.room_id))
      .reduce(
        (total, b) =>
          total +
          Math.max(
            0,
            Math.min(end, new Date(b.end_time).getTime()) -
              Math.max(weekStart, new Date(b.start_time).getTime()),
          ) /
            3600000,
        0,
      )
    const utilisation = activeIds.size
      ? Math.round((hours / (activeIds.size * 24 * 7)) * 100)
      : 0
    setStats([pending.count || 0, todayCount, utilisation, reports.count || 0])
    const diff = todayCount - yesterdayCount
    setCaptions([
      `${aged.count || 0} waiting over a day`,
      `${Math.abs(diff)} ${diff >= 0 ? 'more' : 'fewer'} than yesterday`,
      'Last 7 days · 24-hour availability',
      `${inProgress.count || 0} in progress`,
    ])
    setDays(
      Array.from({ length: 7 }, (_, i) => {
        const date = new Date(weekStart + i * 86400000),
          key = localDay(date)
        return {
          day: shortDate(date).split(' ')[0],
          requested: bookings.filter((b) => localDay(b.created_at) === key)
            .length,
          approved: approved.filter((b) => localDay(b.created_at) === key)
            .length,
        }
      }),
    )
    const totals = new Map<string, number>()
    bookings
      .filter(
        (b) =>
          new Date(b.start_time).getTime() >= monthStart &&
          new Date(b.start_time).getTime() < end &&
          !['rejected', 'cancelled'].includes(b.status),
      )
      .forEach((b) => {
        const name =
          rooms.find((r) => r.id === b.room_id)?.buildings?.name || 'Other'
        totals.set(name, (totals.get(name) || 0) + 1)
      })
    setBuildings(
      Array.from(totals, ([name, count]) => ({ name, count })).sort(
        (a, b) => b.count - a.count,
      ),
    )
    setLoading(false)
    return true
  }
  async function refresh() {
    if (await load()) notify('Dashboard refreshed')
  }
  useEffect(() => {
    void load()
  }, [])
  function download() {
    try {
      const csv = [
        'Metric,Value',
        ...[
          'Pending approvals',
          'Bookings today',
          'Room utilisation (%)',
          'Open reports',
        ].map((label, i) => `${label},${stats[i]}`),
        '',
        'Day,Requested,Approved',
        ...days.map((d) => `${d.day},${d.requested},${d.approved}`),
        '',
        'Building,Bookings',
        ...buildings.map((b) => `"${b.name.replaceAll('"', '""')}",${b.count}`),
      ].join('\r\n')
      const url = URL.createObjectURL(
        new Blob([csv], { type: 'text/csv;charset=utf-8' }),
      )
      const a = document.createElement('a')
      a.href = url
      a.download = `smartroom-overview-${localDay(new Date())}.csv`
      a.click()
      URL.revokeObjectURL(url)
      notify('Dashboard export prepared')
    } catch (error) {
      notify(errorText(error as { message?: string }), 'error')
    }
  }
  return (
    <>
      <PageHeader
        title="Dashboard"
        subtitle={<>Overview for {shortDate(new Date())}</>}
        actions={
          <Button
            variant="secondary"
            disabled={loading || !!error}
            onClick={download}
          >
            Export
          </Button>
        }
      />
      <PageState
        loading={loading}
        error={error}
        noun="dashboard"
        onRetry={refresh}
      >
        <div className="metrics">
          {[
            'Pending approvals',
            'Bookings today',
            'Room utilisation',
            'Open reports',
          ].map((label, i) => (
            <Card key={label}>
              <span className="metric-icon">
                <Icon
                  name={['bookings', 'rooms', 'dashboard', 'reports'][i]}
                  size={20}
                />
              </span>
              <div className={`metric-number ${i === 0 ? 'accent' : ''}`}>
                {stats[i]}
                {i === 2 ? '%' : ''}
              </div>
              <div className="metric-label">{label}</div>
              <small>{captions[i]}</small>
            </Card>
          ))}
        </div>
        <div className="charts">
          <Card>
            <h2>Bookings per day</h2>
            <p className="chart-subtitle">
              Last 7 days · <span className="legend requested" /> Requested{' '}
              <span className="legend approved" /> Approved
            </p>
            {days.some((d) => d.requested) ? (
              <div className="chart">
                <ResponsiveContainer width="100%" height="100%">
                  <LineChart
                    data={days}
                    margin={{ top: 16, right: 8, left: -24, bottom: 0 }}
                  >
                    <CartesianGrid vertical={false} stroke="var(--border)" />
                    <XAxis
                      dataKey="day"
                      axisLine={false}
                      tickLine={false}
                      tick={{ fill: 'var(--text-secondary)', fontSize: 12 }}
                    />
                    <YAxis
                      allowDecimals={false}
                      axisLine={false}
                      tickLine={false}
                      tick={{ fill: 'var(--text-secondary)', fontSize: 12 }}
                    />
                    <Tooltip />
                    <Line
                      type="linear"
                      dataKey="requested"
                      name="Requested"
                      stroke="var(--primary)"
                      strokeWidth={2.5}
                      dot={false}
                      isAnimationActive={false}
                    />
                    <Line
                      type="linear"
                      dataKey="approved"
                      name="Approved"
                      stroke="var(--accent)"
                      strokeWidth={2.5}
                      dot={false}
                      isAnimationActive={false}
                    />
                  </LineChart>
                </ResponsiveContainer>
              </div>
            ) : (
              <div className="chart-empty">
                <EmptyState
                  title="No bookings yet"
                  description="New requests will appear here"
                />
              </div>
            )}
          </Card>
          <Card>
            <h2>Bookings by building</h2>
            <p className="chart-subtitle">This month</p>
            {buildings.length ? (
              <div className="building-bars">
                {buildings.map((b) => (
                  <div className="bar-row" key={b.name}>
                    <span title={b.name}>{b.name}</span>
                    <div className="bar-track">
                      <div
                        style={{
                          width: `${(b.count / Math.max(...buildings.map((b) => b.count))) * 85}%`,
                        }}
                      />
                    </div>
                    <strong>{b.count}</strong>
                  </div>
                ))}
              </div>
            ) : (
              <div className="chart-empty">
                <EmptyState
                  title="No bookings this month"
                  description="Building totals will appear here"
                />
              </div>
            )}
          </Card>
        </div>
      </PageState>
    </>
  )
}
