
import { Link } from 'react-router-dom'
import logo from '../assets/logo.png'
import './Footer.css'

function Footer() {
  const currentYear = new Date().getFullYear()

  return (
    <footer className="footer">
      <div className="footer-inner">

        <div className="footer-left">
          <Link
            to="/tableau-de-bord"
            aria-label="iSport - Retour au tableau de bord"
          >
            <img
              src={logo}
              alt="iSport"
              loading="lazy"
            />
          </Link>

          <span>
            © {currentYear} iSport Platform. Tous droits réservés.
          </span>
        </div>

        <nav
          className="footer-links"
          aria-label="Liens utiles"
        >
          <Link to="/sports">
            Découvrir les sports
          </Link>

          <Link to="/rechercher">
            Rechercher des matchs
          </Link>

          <Link to="/profil">
            Mon profil
          </Link>
        </nav>

      </div>
    </footer>
  )
}

export default Footer
