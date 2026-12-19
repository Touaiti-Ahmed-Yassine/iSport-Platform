
import { useEffect, useState } from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'

import './App.css'
import './theme.css'

import Login from './pages/Login'
import Register from './pages/Register'
import Navbar from './components/Navbar'
import Footer from './components/Footer'
import Profile from './pages/Profile'

import Dashboard from './pages/Dashboard'
import CreateEvent from './pages/CreateEvent'
import EventDetails from './pages/EventDetails'
import EditEvent from './pages/EditEvent'
import SearchMatches from './pages/SearchMatches'
import Sports from './pages/Sports'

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

  // Restore authenticated session from backend.
  useEffect(() => {
    let active = true

    async function restoreSession() {
      try {
        const currentUser = await getCurrentUser()

        if (active) {
          if (
            currentUser &&
            typeof currentUser === 'object' &&
            (currentUser.login || currentUser.email)
          ) {
            setUser(currentUser)
          } else {
            setUser(null)
          }
        }
      } catch (error) {
        if (active) {
          setUser(null)
          setNotice(
            'Impossible de vérifier la session. Vérifiez votre connexion au serveur.'
          )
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

  // Update profile through backend.
  async function handleProfileUpdate(updatedFields) {
    if (!user) {
      throw new Error('Utilisateur non connecté.')
    }

    const updatedUser = await updateProfile(updatedFields)

    setUser((currentUser) => ({
      ...currentUser,
      id: updatedUser.id ?? currentUser.id,
      id_user: updatedUser.id_user ?? currentUser.id_user,
      login: updatedUser.login,
      email: updatedUser.email,
    }))

    return updatedUser
  }

  // Change password through backend.
  async function handleChangePassword(passwordFields) {
    await changePassword(passwordFields)
  }

  // Login success.
  function handleLoginSuccess(loggedUser) {
    if (!loggedUser || typeof loggedUser !== 'object') {
      setNotice('Impossible de récupérer les informations du compte.')
      return
    }

    setNotice('')
    setUser(loggedUser)
    setView('login')
  }

  // Register success.
  function handleRegisterSuccess() {
    setNotice('Compte créé. Vous pouvez vous connecter.')
    setView('login')
  }

  // Logout.
  function handleLogout() {
    try {
      logout()
    } catch (error) {
      console.error('Logout error:', error)
    }

    setUser(null)
    setNotice('')
    setView('login')
  }

  return (
    <BrowserRouter>
      {checkingSession ? (

        <div className="app-shell">
          <main className="app-main">
            <p role="status">
              Chargement de votre session...
            </p>
          </main>
        </div>

      ) : !user ? (

        view === 'register' ? (

          <Register
            onSuccess={handleRegisterSuccess}
            onSwitch={() => {
              setNotice('')
              setView('login')
            }}
          />

        ) : (

          <Login
            notice={notice}
            onSuccess={handleLoginSuccess}
            onSwitch={() => {
              setNotice('')
              setView('register')
            }}
          />

        )

      ) : (

        <div className="app-shell">
          <Navbar />

          <div className="app-user-bar">
            <span>
              Connecté : {user.login || user.email || 'Utilisateur'}
            </span>

            <button
              type="button"
              onClick={handleLogout}
            >
              Déconnexion
            </button>
          </div>

          <main className="app-main">
            <Routes>

              <Route
                path="/"
                element={
                  <Navigate
                    to="/tableau-de-bord"
                    replace
                  />
                }
              />

              <Route
                path="/tableau-de-bord"
                element={<Dashboard />}
              />

              <Route
                path="/profil"
                element={
                  <Profile
                    user={user}
                    onUpdate={handleProfileUpdate}
                    onChangePassword={handleChangePassword}
                  />
                }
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
                path="*"
                element={
                  <Navigate
                    to="/tableau-de-bord"
                    replace
                  />
                }
              />

            </Routes>
          </main>

          <Footer />
        </div>

      )}
    </BrowserRouter>
  )
}

export default App
