
import { useEffect, useState } from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'

import './App.css'
import './theme.css'

import Login from './pages/Login'
import Register from './pages/Register'
import Navbar from './components/Navbar'
import Footer from './components/Footer'
import PublicLanding from './components/PublicLanding'
import FaqChatbot from './components/FaqChatbot'

import Dashboard from './pages/Dashboard'
import CreateEvent from './pages/CreateEvent'
import EventDetails from './pages/EventDetails'
import EditEvent from './pages/EditEvent'
import SearchMatches from './pages/SearchMatches'
import Sports from './pages/Sports'
import Profile from './pages/Profile'
import Notifications from './pages/Notifications'

import {
  logout,
  getCurrentUser,
  updateProfile,
  changePassword,
} from './services/authService'

function App() {
  const [view, setView] = useState('login')
  const [user, setUser] = useState(null)
  const [notice, setNotice] = useState('')
  const [checkingSession, setCheckingSession] = useState(true)

  useEffect(() => {
    let active = true

    async function restoreSession() {
      try {
        const currentUser = await getCurrentUser()

        if (active) {
          setUser(currentUser)
        }
      } catch (error) {
        if (active) {
          setNotice('Impossible de vérifier la session. Vérifiez le serveur.')
        }
      } finally {
        if (active) {
          setCheckingSession(false)
        }
      }
    }

    restoreSession()

    return () => {
      active = false
    }
  }, [])

  async function handleProfileUpdate(updatedFields) {
    if (!user) {
      throw new Error('Utilisateur non connecté.')
    }

    const updatedUser = await updateProfile(updatedFields)

    setUser((currentUser) => ({
      ...currentUser,
      id: updatedUser.id ?? currentUser.id,
      login: updatedUser.login ?? currentUser.login,
      email: updatedUser.email ?? currentUser.email,
      telephone: updatedUser.telephone ?? updatedFields.telephone ?? currentUser.telephone,
      ville: updatedUser.ville ?? updatedFields.ville ?? currentUser.ville,
    }))

    return updatedUser
  }

  async function handleChangePassword(passwordFields) {
    await changePassword(passwordFields)
  }

  function handleLogout() {
    logout()

    // Reset the previous page before showing the login screen.
    window.history.replaceState(null, '', '/')

    setUser(null)
    setView('login')
    setNotice('')
  }

  function handleLoginSuccess(loggedUser) {
    // Always start authenticated navigation from the home route.
    window.history.replaceState(null, '', '/')

    setNotice('')
    setUser(loggedUser)
  }

  function selectAuthView(nextView) {
    setView(nextView)

    requestAnimationFrame(() => {
      document.getElementById('auth-section')?.scrollIntoView({
        behavior: 'smooth',
        block: 'start',
      })
    })
  }

  if (checkingSession) {
    return <p>Chargement de votre session...</p>
  }

  if (!user) {
    return (
      <>
        <PublicLanding
          onLogin={() => selectAuthView('login')}
          onRegister={() => selectAuthView('register')}
        >
          {view === 'register' ? (
            <Register
              onSuccess={() => {
                setNotice('Compte créé. Vous pouvez vous connecter.')
                setView('login')
              }}
              onSwitch={() => setView('login')}
            />
          ) : (
            <Login
              notice={notice}
              onSuccess={handleLoginSuccess}
              onSwitch={() => setView('register')}
            />
          )}
        </PublicLanding>

        <FaqChatbot />
      </>
    )
  }

  return (
    <BrowserRouter>
      <div className="app-shell">
        <Navbar />

        <main className="app-main">
          <Routes>
            <Route
              path="/"
              element={<Navigate to="/tableau-de-bord" replace />}
            />

            <Route
              path="/tableau-de-bord"
              element={<Dashboard />}
            />

            <Route
              path="/creer-match"
              element={<CreateEvent />}
            />

            <Route
              path="/events/:id"
              element={<EventDetails />}
            />

            <Route
              path="/events/:id/modifier"
              element={<EditEvent />}
            />

            <Route
              path="/rechercher"
              element={<SearchMatches />}
            />

            <Route
              path="/sports"
              element={<Sports />}
            />

            <Route
              path="/profil"
              element={
                <Profile
                  user={user}
                  onUpdate={handleProfileUpdate}
                  onChangePassword={handleChangePassword}
                  onLogout={handleLogout}
                />
              }
            />

            <Route
              path="/notifications"
              element={<Notifications />}
            />

            <Route
              path="*"
              element={<Navigate to="/tableau-de-bord" replace />}
            />
          </Routes>
        </main>

        <Footer />
        <FaqChatbot />
      </div>
    </BrowserRouter>
  )
}

export default App
