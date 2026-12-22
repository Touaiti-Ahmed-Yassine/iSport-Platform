import logo from '../assets/logo.png'
import Footer from './Footer'
import './PublicLanding.css'

function PublicLanding({ children, onLogin, onRegister }) {
  function scrollToSection(id) {
    document.getElementById(id)?.scrollIntoView({
      behavior: 'smooth',
      block: 'start',
    })
  }

  return (
    <div className="public-landing">
      <header className="landing-navbar">
        <div className="landing-navbar-inner">
          <a
            href="#home"
            className="landing-logo"
            aria-label="iSport - Accueil"
          >
            <img src={logo} alt="iSport" />
          </a>

          <nav className="landing-nav-links" aria-label="Navigation principale">
            <button onClick={() => scrollToSection('home')}>Accueil</button>
            <button onClick={() => scrollToSection('discover')}>
              Découvrir
            </button>
            <button onClick={() => scrollToSection('features')}>
              Pourquoi iSport
            </button>
          </nav>

          <div className="landing-nav-actions">
            <button
              type="button"
              className="landing-login-link"
              onClick={onLogin}
            >
              Connexion
            </button>
            <button
              type="button"
              className="landing-register-btn"
              onClick={onRegister}
            >
              S'inscrire <span aria-hidden="true">↗</span>
            </button>
          </div>
        </div>
      </header>

      <main>
        <section className="landing-hero" id="home">
          <div className="landing-hero-inner">
            <div className="landing-hero-content">
              <div className="landing-eyebrow">
                <span className="landing-eyebrow-dot" />
                LE SPORT SE JOUE ENSEMBLE
              </div>

              <h1>
                MOVE.
                <br />
                CONNECT.
                <br />
                <span>COMPETE.</span>
              </h1>

              <p className="landing-hero-description">
                Trouvez votre équipe, découvrez des matchs près de chez vous
                et partagez votre passion du sport.
              </p>

              <div className="landing-hero-actions">
                <button
                  type="button"
                  className="landing-primary-btn"
                  onClick={() => scrollToSection('auth-section')}
                >
                  Rejoindre iSport <span aria-hidden="true">→</span>
                </button>

                <button
                  type="button"
                  className="landing-secondary-btn"
                  onClick={() => scrollToSection('discover')}
                >
                  Découvrir la plateforme
                </button>
              </div>

              <div className="landing-hero-note">
                Une communauté. Plusieurs sports. Des rencontres.
              </div>
            </div>

            <div className="landing-hero-visual" aria-hidden="true">
              <div className="landing-visual-orbit orbit-one" />
              <div className="landing-visual-orbit orbit-two" />

              <div className="landing-visual-court">
                <div className="court-center-circle" />
                <div className="court-center-line" />
                <div className="court-left-box" />
                <div className="court-right-box" />
              </div>

              <div className="landing-visual-ball">i</div>

              <div className="landing-visual-label">
                <span>01 / 03</span>
                <strong>YOUR GAME STARTS HERE</strong>
              </div>
            </div>
          </div>

          <div className="landing-hero-bottom">
            <span>SCROLL TO EXPLORE</span>
            <span className="landing-scroll-line" />
          </div>
        </section>

        <section className="landing-discover" id="discover">
          <div className="landing-section-heading">
            <span className="landing-section-kicker">DISCOVER iSPORT</span>
            <h2>
              Plus qu'un match.
              <br />
              <span>Une communauté.</span>
            </h2>
            <p>
              iSport facilite les rencontres entre sportifs et vous aide à
              trouver des occasions de jouer ensemble.
            </p>
          </div>

          <div className="landing-sports-list">
            <span>FOOTBALL</span>
            <span>BASKETBALL</span>
            <span>VOLLEYBALL</span>
            <span>ULTIMATE</span>
            <span>ET PLUS ENCORE</span>
          </div>
        </section>

        <section className="landing-features" id="features">
          <div className="landing-features-heading">
            <div>
              <span className="landing-section-kicker">THE iSPORT EXPERIENCE</span>
              <h2>Le jeu commence ici.</h2>
            </div>
            <p>Tout ce qu'il faut pour passer de l'envie de jouer à l'action.</p>
          </div>

          <div className="landing-feature-grid">
            <article className="landing-feature-card">
              <span className="landing-feature-number">01</span>
              <div className="landing-feature-symbol">⌖</div>
              <h3>Trouvez un match</h3>
              <p>
                Explorez les événements sportifs et découvrez des occasions
                de jouer.
              </p>
            </article>

            <article className="landing-feature-card featured">
              <span className="landing-feature-number">02</span>
              <div className="landing-feature-symbol">＋</div>
              <h3>Rejoignez une équipe</h3>
              <p>
                Rencontrez d'autres passionnés et participez à des activités
                sportives.
              </p>
            </article>

            <article className="landing-feature-card">
              <span className="landing-feature-number">03</span>
              <div className="landing-feature-symbol">↗</div>
              <h3>Organisez votre match</h3>
              <p>
                Créez vos événements et invitez d'autres sportifs à vous
                rejoindre.
              </p>
            </article>
          </div>
        </section>

        <section className="landing-auth-section" id="auth-section">
          <div className="landing-auth-heading">
            <span className="landing-section-kicker">READY TO PLAY?</span>
            <h2>
              Votre prochain match
              <br />
              <span>commence ici.</span>
            </h2>
            <p>Connectez-vous ou créez votre compte iSport.</p>
          </div>

          <div className="landing-auth-content">
            {children}
          </div>
        </section>
      </main>

      <Footer />
    </div>
  )
}

export default PublicLanding
