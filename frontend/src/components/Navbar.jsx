
import { useEffect, useState } from 'react'
import { NavLink } from 'react-router-dom'
import logo from '../assets/logo.png'
import {
  getUnreadNotificationCount,
  NOTIFICATIONS_UPDATED_EVENT,
} from '../services/notificationService'
import './Navbar.css'

const LINKS = [
  { to: '/tableau-de-bord', label: 'Tableau de bord' },
  { to: '/creer-match', label: 'Créer un match' },
  { to: '/rechercher', label: 'Rechercher des matchs' },
  { to: '/sports', label: 'Sports' },
  { to: '/profil', label: 'Mon profil' },
]

function Navbar() {
  const [menuOpen, setMenuOpen] = useState(false)
  const [unreadCount, setUnreadCount] = useState(0)

  function closeMenu() {
    setMenuOpen(false)
  }

  useEffect(() => {
    let active = true

    async function loadUnreadCount() {
      try {
        const count = await getUnreadNotificationCount()
        if (active) setUnreadCount(count)
      } catch {
        // Keep the badge silent if the server is temporarily unreachable
      }
    }

    loadUnreadCount()
    const intervalId = window.setInterval(loadUnreadCount, 30000)
    const handleUpdated = () => {
      loadUnreadCount()
    }
    window.addEventListener(NOTIFICATIONS_UPDATED_EVENT, handleUpdated)

    return () => {
      active = false
      window.clearInterval(intervalId)
      window.removeEventListener(NOTIFICATIONS_UPDATED_EVENT, handleUpdated)
    }
  }, [])

  useEffect(() => {
    function handleKeyDown(event) {
      if (event.key === 'Escape') {
        closeMenu()
      }
    }

    window.addEventListener('keydown', handleKeyDown)

    return () => {
      window.removeEventListener('keydown', handleKeyDown)
    }
  }, [])

  return (
    <header className="navbar">
      <div className="navbar-inner">

        <NavLink
          to="/tableau-de-bord"
          className="navbar-logo"
          onClick={closeMenu}
          aria-label="iSport - Accueil"
        >
          <img
            src={logo}
            alt="iSport - Connect. Play. Discover."
          />
        </NavLink>

        <button
          type="button"
          className="navbar-menu-toggle"
          onClick={() => setMenuOpen((current) => !current)}
          aria-label={menuOpen ? 'Fermer le menu' : 'Ouvrir le menu'}
          aria-expanded={menuOpen}
          aria-controls="navbar-navigation"
        >
          <span aria-hidden="true" />
          <span aria-hidden="true" />
          <span aria-hidden="true" />
        </button>

        <nav
          id="navbar-navigation"
          className={`navbar-links ${menuOpen ? 'navbar-links-open' : ''}`}
          aria-label="Navigation principale"
        >
          {LINKS.map((link) => (
            <NavLink
              key={link.to}
              to={link.to}
              end={link.to === '/tableau-de-bord'}
              onClick={closeMenu}
              className={({ isActive }) =>
                isActive
                  ? 'navbar-link navbar-link-active'
                  : 'navbar-link'
              }
            >
              {link.label}
            </NavLink>
          ))}
          <NavLink
            to="/notifications"
            onClick={closeMenu}
            className={({ isActive }) =>
              isActive
                ? 'navbar-link navbar-link-active navbar-notif-link'
                : 'navbar-link navbar-notif-link'
            }
          >
            <span>Notifications</span>
            {unreadCount > 0 && (
              <span
                className="navbar-notif-badge"
                aria-label={`${unreadCount} notification${unreadCount > 1 ? 's' : ''} non lue${unreadCount > 1 ? 's' : ''}`}
              >
                {unreadCount > 99 ? '99+' : unreadCount}
              </span>
            )}
          </NavLink>
        </nav>

      </div>
    </header>
  )
}

export default Navbar
