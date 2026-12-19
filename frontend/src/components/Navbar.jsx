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
]

function Navbar() {
  const [unreadCount, setUnreadCount] = useState(0)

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

  return (
    <header className="navbar">
      <div className="navbar-inner">
        <NavLink to="/tableau-de-bord" className="navbar-logo">
          <img src={logo} alt="iSport - Connect. Play. Discover." />
        </NavLink>

        <nav className="navbar-links">
          {LINKS.map((link) => (
            <NavLink
              key={link.to}
              to={link.to}
              className={({ isActive }) =>
                isActive ? 'navbar-link navbar-link-active' : 'navbar-link'
              }
            >
              {link.label}
            </NavLink>
          ))}
          <NavLink
            to="/notifications"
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