import type { ReactNode } from 'react'
import { BrowserRouter, HashRouter, Navigate, Route, Routes } from 'react-router'
import { AuthProvider, useAuth } from './auth'
import Layout from './components/Layout'
import Login from './Login'
import Bookings from './Bookings'
import Rooms from './Rooms'
import Facilities from './Facilities'
import Reports from './Reports'
import Dashboard from './Dashboard'
import Users from './Users'
import Timetable from './Timetable'

import { PageState, ToastProvider } from './components/ui'

function Guard({ children }: { children: ReactNode }) {
  const { session, loading } = useAuth()
  if (loading)
    return (
      <Layout>
        <PageState loading error="">
          {null}
        </PageState>
      </Layout>
    )
  return session ? (
    <Layout>{children}</Layout>
  ) : (
    <Navigate to="/login" replace />
  )
}
const Router = import.meta.env.MODE === 'pages' ? HashRouter : BrowserRouter

export default function App() {
  return (
    <ToastProvider>
      <Router>
        <AuthProvider>
          <Routes>
            <Route path="/login" element={<Login />} />
            <Route
              path="/"
              element={
                <Guard>
                  <Dashboard />
                </Guard>
              }
            />
            <Route
              path="/bookings"
              element={
                <Guard>
                  <Bookings />
                </Guard>
              }
            />
            <Route
              path="/rooms"
              element={
                <Guard>
                  <Rooms />
                </Guard>
              }
            />
            <Route
              path="/facilities"
              element={
                <Guard>
                  <Facilities />
                </Guard>
              }
            />
            <Route
              path="/reports"
              element={
                <Guard>
                  <Reports />
                </Guard>
              }
            />
            <Route
              path="/users"
              element={
                <Guard>
                  <Users />
                </Guard>
              }
            />
            <Route path="/timetable" element={<Guard><Timetable /></Guard>} />
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        </AuthProvider>
      </Router>
    </ToastProvider>
  )
}
