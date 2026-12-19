
import { useState } from 'react'
import './Profile.css'

function Profile({ user }) {
  const [isEditing, setIsEditing] = useState(false)
  const [login, setLogin] = useState(user?.login || '')
  const [email, setEmail] = useState(user?.email || '')
  const [message, setMessage] = useState('')

  const initials = (login || 'U')
    .trim()
    .charAt(0)
    .toUpperCase()

  const handleCancel = () => {
    setLogin(user?.login || '')
    setEmail(user?.email || '')
    setMessage('')
    setIsEditing(false)
  }

  const handleSave = (event) => {
    event.preventDefault()

    if (login.trim().length < 3) {
      setMessage("Le nom d'utilisateur doit contenir au moins 3 caractères.")
      return
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      setMessage('Veuillez saisir une adresse e-mail valide.')
      return
    }

    setLogin(login.trim())
    setEmail(email.trim())
    setMessage('Modifications enregistrées dans cette session.')
    setIsEditing(false)
  }

  return (
    <div className="profile-page">
      <div className="profile-header">
        <div>
          <p className="profile-eyebrow">MON ESPACE PERSONNEL</p>
          <h1>Mon profil</h1>
          <p className="profile-subtitle">
            Consultez et gérez les informations de votre compte iSport.
          </p>
        </div>

        {!isEditing && (
          <button
            className="profile-edit-btn"
            onClick={() => {
              setMessage('')
              setIsEditing(true)
            }}
          >
            Modifier le profil
          </button>
        )}
      </div>

      <section className="profile-card">
        <div className="profile-cover" />

        <div className="profile-content">
          <div className="profile-avatar">{initials}</div>

          <div className="profile-identity">
            <h2>{login || 'Utilisateur'}</h2>
            <span className="profile-badge">Membre iSport</span>
          </div>

          <div className="profile-divider" />

          {message && (
            <p className="profile-message">{message}</p>
          )}

          {isEditing ? (
            <form className="profile-form" onSubmit={handleSave}>
              <h3>Modifier mes informations</h3>

              <div className="profile-form-group">
                <label htmlFor="profile-login">
                  Nom d'utilisateur
                </label>
                <input
                  id="profile-login"
                  type="text"
                  value={login}
                  onChange={(e) => setLogin(e.target.value)}
                  required
                  minLength={3}
                  maxLength={50}
                />
              </div>

              <div className="profile-form-group">
                <label htmlFor="profile-email">
                  Adresse e-mail
                </label>
                <input
                  id="profile-email"
                  type="email"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  required
                />
              </div>

              <div className="profile-actions">
                <button type="button" onClick={handleCancel}>
                  Annuler
                </button>

                <button type="submit">
                  Enregistrer
                </button>
              </div>
            </form>
          ) : (
            <>
              <h3>Informations personnelles</h3>

              <div className="profile-info-grid">
                <div className="profile-info-item">
                  <span className="profile-info-label">
                    Nom d'utilisateur
                  </span>
                  <strong>{login || 'Non disponible'}</strong>
                </div>

                <div className="profile-info-item">
                  <span className="profile-info-label">
                    Adresse e-mail
                  </span>
                  <strong>{email || 'Non disponible'}</strong>
                </div>
              </div>
            </>
          )}
        </div>
      </section>
    </div>
  )
}

export default Profile
