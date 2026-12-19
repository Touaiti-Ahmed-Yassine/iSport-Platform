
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

import { logout, getCurrentUser } from './services/authService'

// Generate a storage key for each account.
function getProfileStorageKey(user) {
  if (!user) return null

  const identifier =
    user.id_user ??
    user.id ??
    user.email ??
    user.login

  if (!identifier) return null

  return `isport_profile_${encodeURIComponent(
    String(identifier).trim().toLowerCase()
  )}`
}

// Read saved profile information safely.
function getSavedProfile(user) {
  const key = getProfileStorageKey(user)

  if (!key) return {}

  try {
    const saved = localStorage.getItem(key)

    if (!saved) return {}

    const parsed = JSON.parse(saved)

    return {
      ...(typeof parsed.login === 'string'
        ? { login: parsed.login }
        : {}),
      ...(typeof parsed.email === 'string'
        ? { email: parsed.email }
        : {}),
    }
  } catch (error) {
    console.error('Profile storage error:', error)
    return {}
  }
}

function App() {
  const [view, setView] = useState('login')
  const [user, setUser] = useState(null)
  const [notice, setNotice] = useState('')
  const [checkingSession, setCheckingSession] = useState(true)
  const [profileStorageKey, setProfileStorageKey] = useState(null)

  // Restore the authenticated session and saved profile.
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
            const storageKey = getProfileStorageKey(currentUser)
            const savedProfile = getSavedProfile(currentUser)

            setProfileStorageKey(storageKey)
            setUser({
              ...currentUser,
              ...savedProfile,
            })
          } else {
            setUser(null)
            setProfileStorageKey(null)
          }
        }
      } catch (error) {
        if (active) {
          setUser(null)
          setProfileStorageKey(null)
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

  // Update and persist profile information.
  function handleProfileUpdate(updatedFields) {
    if (!updatedFields || typeof updatedFields !== 'object') {
      return
    }

    if (!user) return

    const storageKey =
      profileStorageKey || getProfileStorageKey(user)

    if (!storageKey) {
      throw new Error(
        "Impossible d'identifier le compte pour enregistrer le profil."
      )
    }

    const updatedProfile = {
      login: updatedFields.login ?? user.login ?? '',
      email: updatedFields.email ?? user.email ?? '',
    }

    try {
      localStorage.setItem(
        storageKey,
        JSON.stringify(updatedProfile)
      )
    } catch (error) {
      throw new Error(
        "Impossible d'enregistrer les modifications dans le navigateur."
      )
    }

    setProfileStorageKey(storageKey)

    setUser((currentUser) => {
      if (!currentUser) return currentUser

      return {
        ...currentUser,
        ...updatedFields,
      }
    })
  }

  // Login success.
  function handleLoginSuccess(loggedUser) {
    if (!loggedUser || typeof loggedUser !== 'object') {
      setNotice('Impossible de récupérer les informations du compte.')
      return
    }

    const storageKey = getProfileStorageKey(loggedUser)
    const savedProfile = getSavedProfile(loggedUser)

    setNotice('')
    setProfileStorageKey(storageKey)

    setUser({
      ...loggedUser,
      ...savedProfile,
    })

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
    setProfileStorageKey(null)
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
