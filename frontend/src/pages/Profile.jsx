
import './Profile.css'

function Profile({ user }) {
  const initials = (user?.login || 'U')
    .trim()
    .charAt(0)
    .toUpperCase()

  return (
    <div className="profile-page">
      <div className="profile-header">
        <div>
          <p className="profile-eyebrow">MON ESPACE PERSONNEL</p>
          <h1>Mon profil</h1>
          <p className="profile-subtitle">
            Consultez les informations de votre compte iSport.
          </p>
        </div>
      </div>

      <section className="profile-card">
        <div className="profile-cover" />

        <div className="profile-content">
          <div className="profile-avatar">
            {initials}
          </div>

          <div className="profile-identity">
            <h2>{user?.login || 'Utilisateur'}</h2>
            <span className="profile-badge">
              Membre iSport
            </span>
          </div>

          <div className="profile-divider" />

          <h3>Informations personnelles</h3>

          <div className="profile-info-grid">
            <div className="profile-info-item">
              <span className="profile-info-label">
                Nom d'utilisateur
              </span>
              <strong>{user?.login || 'Non disponible'}</strong>
            </div>

            <div className="profile-info-item">
              <span className="profile-info-label">
                Adresse e-mail
              </span>
              <strong>{user?.email || 'Non disponible'}</strong>
            </div>
          </div>
        </div>
      </section>
    </div>
  )
}

export default Profile
