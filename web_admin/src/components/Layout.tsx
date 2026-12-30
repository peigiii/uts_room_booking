import { useEffect, useRef, useState } from 'react'
import type { ReactNode } from 'react'
import { NavLink, useNavigate, useLocation } from 'react-router'
import { useAuth } from '../auth'
import { errorText } from '../db'
import { useToast } from './ui/Toast'
import { Icon } from './Icon'
import { Overlay } from './Overlay'
import { Button } from './ui/Button'
import logo from '../assets/logo.png'

const links = [
  ['/', 'Dashboard', 'dashboard'],
  ['/bookings', 'Bookings', 'bookings'],
  ['/rooms', 'Rooms', 'rooms'],
  ['/timetable', 'Timetable', 'clock'],
  ['/facilities', 'Facilities', 'facilities'],
  ['/reports', 'Reports', 'reports'],
  ['/users', 'Users', 'users'],
]
function Brand() {
  return (
    <div className="brand">
      <span className="brand-mark">
        <img src={logo} alt="" />
      </span>
      <div>
        UTS SmartRoom<small>Admin</small>
      </div>
    </div>
  )
}
export default function Layout({
  children,
  variant = 'admin',
}: {
  children: ReactNode
  variant?: 'admin' | 'auth'
}) {
  const { profile, logout } = useAuth()
  const { notify } = useToast()
  const [signingOut, setSigningOut] = useState(false)
  const trigger = useRef<HTMLButtonElement>(null)
  const logoutButton = useRef<HTMLButtonElement>(null)
  const navigate = useNavigate()
  const location = useLocation()
  const [menu, setMenu] = useState(false)
  const [account, setAccount] = useState(false)
  useEffect(() => {
    if (!account) return
    logoutButton.current?.focus()
    function key(e: KeyboardEvent) {
      if (e.key === 'Escape') {
        e.preventDefault()
        setAccount(false)
        trigger.current?.focus()
      }
    }
    document.addEventListener('keydown', key)
    return () => document.removeEventListener('keydown', key)
  }, [account])
  const name = profile?.full_name || 'Administrator'
  const initials = name
    .split(/\s+/)
    .filter((s) => s && !/^(dr\.?|prof\.?)$/i.test(s))
    .slice(0, 2)
    .map((s) => s[0])
    .join('')
  const nav = (
    <>
      <Brand />
      <nav aria-label="Main navigation">
        {links.map(([path, label, icon]) => (
          <NavLink
            key={path}
            to={path}
            end={path === '/'}
            onClick={() => setMenu(false)}
          >
            <Icon name={icon} />
            {label}
          </NavLink>
        ))}
      </nav>
    </>
  )
  if (variant === 'auth')
    return (
      <main className="login-screen">
        <section className="login-story" aria-label="UTS SmartRoom administration">
          <Brand />
          <h2>A clearer view of your campus.</h2>
          <p>Manage room requests, keep spaces ready and help every campus day run smoothly.</p>
          <div className="login-note">Room bookings, facilities and campus operations in one place.</div>
        </section>
        {children}
      </main>
    )
  return (
    <div className="shell">
      <aside className="sidebar">{nav}</aside>
      <main className="main">
        <div className="topbar">
          <div className="breadcrumb">
            {links.find(([path]) => path === location.pathname)?.[1]}
          </div>
          <div className="mobile-brand">
            <Button
              className="icon-button"
              aria-label="Open navigation"
              aria-expanded={menu}
              onClick={() => setMenu(true)}
            >
              <Icon name="menu" />
            </Button>
            <span>UTS SmartRoom</span>
          </div>
          <div className="account">
            <Button
              ref={trigger}
              className="account-trigger"
              aria-label="Account menu"
              aria-haspopup="menu"
              aria-controls="admin-account-menu"
              aria-expanded={account}
              onClick={() => setAccount(!account)}
            >
              <span className="account-name">
                {name}
                <small>Admin</small>
              </span>
              <span className="avatar">{initials}</span>
            </Button>
            {account && (
              <>
                <Button
                  className="menu-backdrop"
                  tabIndex={-1}
                  aria-label="Close account menu"
                  onClick={() => setAccount(false)}
                />
                <div
                  className="account-menu"
                  id="admin-account-menu"
                  role="menu"
                >
                  <Button
                    ref={logoutButton}
                    role="menuitem"
                    variant="ghost"
                    loading={signingOut}
                    onClick={async () => {
                      setSigningOut(true)
                      try {
                        await logout()
                        setAccount(false)
                        notify('Logged out')
                        navigate('/login')
                      } catch (error) {
                        notify(
                          errorText(error as { message?: string }),
                          'error',
                        )
                      } finally {
                        setSigningOut(false)
                      }
                    }}
                  >
                    Logout
                  </Button>
                </div>
              </>
            )}
          </div>
        </div>
        <div className="content">{children}</div>
      </main>
      {menu && (
        <Overlay
          kind="drawer"
          title="Navigation"
          onClose={() => setMenu(false)}
        >
          <Button
            className="ghost nav-close"
            aria-label="Close navigation"
            onClick={() => setMenu(false)}
          >
            <Icon name="x" />
          </Button>
          <div className="mobile-nav">{nav}</div>
        </Overlay>
      )}
    </div>
  )
}
