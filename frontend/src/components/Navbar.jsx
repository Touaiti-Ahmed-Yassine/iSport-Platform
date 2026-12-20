
import { useEffect, useState } from 'react'
import { NavLink } from 'react-router-dom'
import logo from '../assets/logo.png'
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

  function closeMenu() {
    setMenuOpen(false)
  }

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
        </nav>

      </div>
    </header>
  )
}

export default Navbar
