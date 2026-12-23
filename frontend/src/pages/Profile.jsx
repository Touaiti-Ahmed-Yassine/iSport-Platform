
import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { getMyEvents } from '../services/eventService'
import { getMyStats } from '../services/authService'
import './Profile.css'

function formatEventDate(date) {
  if (!date) return 'Date indisponible'

  const parsedDate = new Date(`${date}T00:00:00`)

  if (Number.isNaN(parsedDate.getTime())) {
    return 'Date indisponible'
  }

  return parsedDate.toLocaleDateString('fr-FR', {
    day: 'numeric',
    month: 'long',
    year: 'numeric',
  })
}

function getStatusLabel(status) {
  const statuses = {
    OUVERT: 'Ouvert',
    ANNULE: 'Annulé',
    COMPLET: 'Complet',
    TERMINE: 'Terminé',
  }

  return statuses[status] || status || 'Non disponible'
}

function Profile({ user, onUpdate, onChangePassword, onLogout }) {
  const [isEditing, setIsEditing] = useState(false)
  const [login, setLogin] = useState(user?.login || '')
  const [email, setEmail] = useState(user?.email || '')
  const [telephone, setTelephone] = useState(user?.telephone || '')
  const [ville, setVille] = useState(user?.ville || '')

  const [message, setMessage] = useState('')
  const [error, setError] = useState('')
  const [isSavingProfile, setIsSavingProfile] = useState(false)

  const photoStorageKey = `isport_profile_photo_${
    user?.id_user ?? user?.id ?? user?.email ?? user?.login ?? 'guest'
  }`

  const [profilePhoto, setProfilePhoto] = useState(() => {
    try {
      return localStorage.getItem(photoStorageKey) || ''
    } catch {
      return ''
    }
  })

  const [photoError, setPhotoError] = useState('')

  const [currentPassword, setCurrentPassword] = useState('')
  const [newPassword, setNewPassword] = useState('')
  const [confirmPassword, setConfirmPassword] = useState('')
  const [showPasswords, setShowPasswords] = useState(false)
  const [passwordError, setPasswordError] = useState('')
  const [passwordMessage, setPasswordMessage] = useState('')
  const [isChangingPassword, setIsChangingPassword] = useState(false)

  const [stats, setStats] = useState(null)
  const [statsLoading, setStatsLoading] = useState(true)
  const [statsError, setStatsError] = useState('')
  const [statsRetry, setStatsRetry] = useState(0)

  const [history, setHistory] = useState([])
  const [historyLoading, setHistoryLoading] = useState(true)
  const [historyError, setHistoryError] = useState('')
  const [historyRetry, setHistoryRetry] = useState(0)

  useEffect(() => {
    setLogin(user?.login || '')
    setEmail(user?.email || '')
    setIsEditing(false)
    setMessage('')
    setError('')

    // AuthResponse may not contain these optional fields.
    // Preserve their current values when the parent updates the user.
    if (user && Object.prototype.hasOwnProperty.call(user, 'telephone')) {
      setTelephone(user.telephone || '')
    }

    if (user && Object.prototype.hasOwnProperty.call(user, 'ville')) {
      setVille(user.ville || '')
    }
  }, [user])

  useEffect(() => {
    try {
      setProfilePhoto(localStorage.getItem(photoStorageKey) || '')
      setPhotoError('')
    } catch {
      setProfilePhoto('')
      setPhotoError('Impossible de charger la photo.')
    }
  }, [photoStorageKey])

  const handlePhotoChange = (event) => {
    const file = event.target.files?.[0]

    if (!file) return

    setPhotoError('')

    if (!file.type.startsWith('image/')) {
      setPhotoError('Veuillez sélectionner une image valide.')
      event.target.value = ''
      return
    }

    if (file.size > 2 * 1024 * 1024) {
      setPhotoError('La photo ne doit pas dépasser 2 MB.')
      event.target.value = ''
      return
    }

    const reader = new FileReader()

    reader.onload = () => {
      try {
        const imageData = reader.result

        if (typeof imageData !== 'string') {
          throw new Error('Image invalide')
        }

        localStorage.setItem(photoStorageKey, imageData)
        setProfilePhoto(imageData)
        setPhotoError('')
      } catch {
        setPhotoError(
          "Impossible d'enregistrer la photo. Le stockage du navigateur est peut-être plein."
        )
      }
    }

    reader.onerror = () => {
      setPhotoError('Impossible de lire cette image.')
    }

    reader.readAsDataURL(file)
    event.target.value = ''
  }

  const handleRemovePhoto = () => {
    try {
      localStorage.removeItem(photoStorageKey)
      setProfilePhoto('')
      setPhotoError('')
    } catch {
      setPhotoError('Impossible de supprimer la photo.')
    }
  }

  useEffect(() => {
    let active = true

    async function loadStats() {
      setStatsLoading(true)
      setStatsError('')

      try {
        const result = await getMyStats()

        if (
          !result ||
          typeof result.eventsCreated !== 'number' ||
          typeof result.eventsJoined !== 'number' ||
          typeof result.upcomingEvents !== 'number' ||
          typeof result.completedEvents !== 'number'
        ) {
          throw new Error('Format des statistiques invalide.')
        }

        if (active) {
          setStats(result)
        }
      } catch (err) {
        if (active) {
          setStats(null)
          setStatsError(
            err.message || 'Impossible de charger vos statistiques.'
          )
        }
      } finally {
        if (active) {
          setStatsLoading(false)
        }
      }
    }

    loadStats()

    return () => {
      active = false
    }
  }, [user, statsRetry])

  useEffect(() => {
    let active = true

    async function loadHistory() {
      setHistoryLoading(true)
      setHistoryError('')

      try {
        const result = await getMyEvents()

        if (!Array.isArray(result)) {
          throw new Error('Format des événements invalide.')
        }

        if (active) {
          setHistory(result)
        }
      } catch (err) {
        if (active) {
          setHistory([])
          setHistoryError(
            err.message || "Impossible de charger l'historique."
          )
        }
      } finally {
        if (active) {
          setHistoryLoading(false)
        }
      }
    }

    loadHistory()

    return () => {
      active = false
    }
  }, [user, historyRetry])

  const initials = (login || 'U').trim().charAt(0).toUpperCase()

  const handleCancel = () => {
    setLogin(user?.login || '')
    setEmail(user?.email || '')
    setTelephone(user?.telephone || telephone)
    setVille(user?.ville || ville)
    setMessage('')
    setError('')
    setIsEditing(false)
  }

  const handleSave = async (event) => {
    event.preventDefault()

    setError('')
    setMessage('')

    const cleanLogin = login.trim()
    const cleanEmail = email.trim().toLowerCase()
    const cleanTelephone = telephone.trim()
    const cleanVille = ville.trim()

    if (cleanLogin.length < 3) {
      setError(
        "Le nom d'utilisateur doit contenir au moins 3 caractères."
      )
      return
    }

    if (cleanLogin.length > 50) {
      setError(
        "Le nom d'utilisateur ne doit pas dépasser 50 caractères."
      )
      return
    }

    if (!/^[a-zA-Z0-9_.-]+$/.test(cleanLogin)) {
      setError(
        "Le nom d'utilisateur ne peut contenir que des lettres, chiffres, points, tirets et underscores."
      )
      return
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(cleanEmail)) {
      setError('Veuillez saisir une adresse e-mail valide.')
      return
    }

    if (cleanTelephone.length > 30) {
      setError('Le téléphone ne doit pas dépasser 30 caractères.')
      return
    }

    if (cleanVille.length > 100) {
      setError('La ville ne doit pas dépasser 100 caractères.')
      return
    }

    const unchanged =
      cleanLogin === (user?.login || '') &&
      cleanEmail === (user?.email || '').toLowerCase() &&
      cleanTelephone === (user?.telephone || telephone).trim() &&
      cleanVille === (user?.ville || ville).trim()

    if (unchanged) {
      setMessage('Aucune modification à enregistrer.')
      setIsEditing(false)
      return
    }

    if (typeof onUpdate !== 'function') {
      setError(
        "La modification du profil n'est pas disponible actuellement."
      )
      return
    }

    setIsSavingProfile(true)

    try {
      await onUpdate({
        login: cleanLogin,
        email: cleanEmail,
        telephone: cleanTelephone,
        ville: cleanVille,
      })

      setLogin(cleanLogin)
      setEmail(cleanEmail)
      setTelephone(cleanTelephone)
      setVille(cleanVille)

      setMessage('Modifications enregistrées avec succès.')
      setIsEditing(false)
    } catch (err) {
      setError(
        err.message ||
          "Une erreur est survenue lors de la modification du profil."
      )
    } finally {
      setIsSavingProfile(false)
    }
  }

  const handlePasswordChange = async (event) => {
    event.preventDefault()

    setPasswordError('')
    setPasswordMessage('')

    if (!currentPassword || !newPassword || !confirmPassword) {
      setPasswordError('Veuillez remplir tous les champs.')
      return
    }

    if (newPassword.length < 8) {
      setPasswordError(
        'Le nouveau mot de passe doit contenir au moins 8 caractères.'
      )
      return
    }

    if (!/[A-Z]/.test(newPassword)) {
      setPasswordError(
        'Le mot de passe doit contenir au moins une lettre majuscule.'
      )
      return
    }

    if (!/[a-z]/.test(newPassword)) {
      setPasswordError(
        'Le mot de passe doit contenir au moins une lettre minuscule.'
      )
      return
    }

    if (!/[0-9]/.test(newPassword)) {
      setPasswordError(
        'Le mot de passe doit contenir au moins un chiffre.'
      )
      return
    }

    if (newPassword === currentPassword) {
      setPasswordError(
        "Le nouveau mot de passe doit être différent de l'ancien."
      )
      return
    }

    if (newPassword !== confirmPassword) {
      setPasswordError(
        'Les deux nouveaux mots de passe ne correspondent pas.'
      )
      return
    }

    if (typeof onChangePassword !== 'function') {
      setPasswordError(
        "La modification du mot de passe n'est pas disponible actuellement."
      )
      return
    }

    setIsChangingPassword(true)

    try {
      await onChangePassword({
        currentPassword,
        newPassword,
        confirmNewPassword: confirmPassword,
      })

      setCurrentPassword('')
      setNewPassword('')
      setConfirmPassword('')
      setShowPasswords(false)

      setPasswordMessage(
        'Votre mot de passe a été modifié avec succès.'
      )
    } catch (err) {
      setPasswordError(
        err.message ||
          "Une erreur est survenue lors de la modification du mot de passe."
      )
    } finally {
      setIsChangingPassword(false)
    }
  }

  const handleResetPassword = () => {
    setCurrentPassword('')
    setNewPassword('')
    setConfirmPassword('')
    setPasswordError('')
    setPasswordMessage('')
    setShowPasswords(false)
  }

  return (
    <div className="profile-page">
      <header className="profile-page-heading">
        <p className="profile-eyebrow">MON ESPACE PERSONNEL</p>
        <h1>Mon profil</h1>
        <p className="profile-subtitle">
          Consultez et gérez les informations de votre compte iSport.
        </p>
      </header>

      {/* IDENTITY CARD */}
      <section className="profile-card profile-identity-card">
        <div className="profile-identity-layout">
          <div className="profile-avatar-wrapper">
            <div className="profile-avatar">
              {profilePhoto ? (
                <img
                  src={profilePhoto}
                  alt="Photo de profil"
                  className="profile-avatar-image"
                />
              ) : (
                initials
              )}
            </div>

            <label
              className="profile-photo-camera"
              title="Changer la photo"
              aria-label="Changer la photo de profil"
            >
              <input
                type="file"
                accept="image/*"
                onChange={handlePhotoChange}
              />
              <svg
                viewBox="0 0 24 24"
                aria-hidden="true"
                className="profile-camera-icon"
              >
                <path
                  d="M4 7h3l1.5-2h7L17 7h3a1 1 0 0 1 1 1v11a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V8a1 1 0 0 1 1-1Z"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinejoin="round"
                />
                <circle
                  cx="12"
                  cy="13"
                  r="3.5"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.8"
                />
              </svg>
            </label>

            {profilePhoto && (
              <button
                type="button"
                className="profile-photo-remove"
                onClick={handleRemovePhoto}
              >
                Supprimer la photo
              </button>
            )}
          </div>

          <div className="profile-identity">
            <h2>{login || 'Utilisateur'}</h2>
            <span className="profile-badge">Membre iSport</span>
            <p className="profile-identity-email">
              {email || 'Adresse e-mail non disponible'}
            </p>
          </div>

          {!isEditing && (
            <button
              className="profile-edit-btn"
              type="button"
              onClick={() => {
                setLogin(user?.login || '')
                setEmail(user?.email || '')
                setTelephone(telephone || user?.telephone || '')
                setVille(ville || user?.ville || '')
                setMessage('')
                setError('')
                setIsEditing(true)
              }}
            >
              Modifier le profil
            </button>
          )}
        </div>

        <p className="profile-photo-hint">
          JPG, PNG ou autre image · Maximum 2 MB
        </p>

        {photoError && (
          <p className="profile-message" role="alert">
            {photoError}
          </p>
        )}

        {message && (
          <p className="profile-message" role="status">
            {message}
          </p>
        )}

        {error && (
          <p className="profile-message" role="alert">
            {error}
          </p>
        )}
      </section>

      {/* PERSONAL INFORMATION */}
      <section className="profile-card profile-information-card">
        {isEditing ? (
          <form className="profile-form" onSubmit={handleSave}>
            <h3>Modifier mes informations</h3>

            <div className="profile-info-grid profile-edit-grid">
              <div className="profile-form-group">
                <label htmlFor="profile-login">
                  Nom d'utilisateur
                </label>
                <input
                  id="profile-login"
                  type="text"
                  value={login}
                  onChange={(e) => {
                    setLogin(e.target.value)
                    setError('')
                    setMessage('')
                  }}
                  required
                  minLength={3}
                  maxLength={50}
                  autoComplete="username"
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
                  onChange={(e) => {
                    setEmail(e.target.value)
                    setError('')
                    setMessage('')
                  }}
                  required
                  autoComplete="email"
                />
              </div>

              <div className="profile-form-group">
                <label htmlFor="profile-telephone">
                  Téléphone <span className="profile-optional">(optionnel)</span>
                </label>
                <input
                  id="profile-telephone"
                  type="tel"
                  value={telephone}
                  onChange={(e) => {
                    setTelephone(e.target.value)
                    setError('')
                    setMessage('')
                  }}
                  maxLength={30}
                  placeholder="+216 XX XXX XXX"
                  autoComplete="tel"
                />
              </div>

              <div className="profile-form-group">
                <label htmlFor="profile-ville">
                  Ville <span className="profile-optional">(optionnel)</span>
                </label>
                <input
                  id="profile-ville"
                  type="text"
                  value={ville}
                  onChange={(e) => {
                    setVille(e.target.value)
                    setError('')
                    setMessage('')
                  }}
                  maxLength={100}
                  placeholder="Ex. Tunis"
                  autoComplete="address-level2"
                />
              </div>
            </div>

            <div className="profile-actions">
              <button
                type="button"
                onClick={handleCancel}
                disabled={isSavingProfile}
              >
                Annuler
              </button>

              <button type="submit" disabled={isSavingProfile}>
                {isSavingProfile ? 'Enregistrement...' : 'Enregistrer'}
              </button>
            </div>
          </form>
        ) : (
          <>
            <div className="profile-section-heading">
              <div>
                <p className="profile-eyebrow">VOS COORDONNÉES</p>
                <h3>Informations personnelles</h3>
              </div>
            </div>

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

              <div className="profile-info-item">
                <span className="profile-info-label">
                  Téléphone
                </span>
                <strong>{telephone || 'Non renseigné'}</strong>
              </div>

              <div className="profile-info-item">
                <span className="profile-info-label">
                  Ville
                </span>
                <strong>{ville || 'Non renseignée'}</strong>
              </div>
            </div>
          </>
        )}
      </section>

      {/* PERSONAL STATISTICS */}
      <section className="profile-statistics">
        <div className="history-header">
          <div>
            <p className="profile-eyebrow">VOTRE PERFORMANCE</p>
            <h2>Mes statistiques</h2>
            <p className="profile-subtitle">
              Consultez votre activité sur la plateforme iSport.
            </p>
          </div>
        </div>

        {statsLoading ? (
          <div className="history-state">
            <p>Chargement de vos statistiques...</p>
          </div>
        ) : statsError ? (
          <div className="history-state history-error">
            <p>{statsError}</p>
            <button
              type="button"
              onClick={() => setStatsRetry((value) => value + 1)}
            >
              Réessayer
            </button>
          </div>
        ) : stats ? (
          <div className="profile-stats-grid">
            <article className="profile-stat-card">
              <span className="profile-stat-label">
                Événements créés
              </span>
              <strong className="profile-stat-value">
                {stats.eventsCreated}
              </strong>
              <span className="profile-stat-description">
                Événements que vous avez organisés
              </span>
            </article>

            <article className="profile-stat-card">
              <span className="profile-stat-label">
                Événements rejoints
              </span>
              <strong className="profile-stat-value">
                {stats.eventsJoined}
              </strong>
              <span className="profile-stat-description">
                Événements auxquels vous avez participé
              </span>
            </article>

            <article className="profile-stat-card">
              <span className="profile-stat-label">À venir</span>
              <strong className="profile-stat-value">
                {stats.upcomingEvents}
              </strong>
              <span className="profile-stat-description">
                Participations à venir
              </span>
            </article>

            <article className="profile-stat-card">
              <span className="profile-stat-label">Terminés</span>
              <strong className="profile-stat-value">
                {stats.completedEvents}
              </strong>
              <span className="profile-stat-description">
                Participations terminées
              </span>
            </article>
          </div>
        ) : null}
      </section>

      {/* CHANGE PASSWORD */}
      <section className="profile-card password-card">
        <div className="profile-content">
          <h3>Modifier mon mot de passe</h3>

          <p className="profile-subtitle">
            Choisissez un nouveau mot de passe sécurisé pour votre compte.
          </p>

          {passwordError && (
            <p className="profile-message" role="alert">
              {passwordError}
            </p>
          )}

          {passwordMessage && (
            <p className="profile-message" role="status">
              {passwordMessage}
            </p>
          )}

          <form className="profile-form" onSubmit={handlePasswordChange}>
            <div className="profile-form-group">
              <label htmlFor="current-password">
                Mot de passe actuel
              </label>
              <input
                id="current-password"
                type={showPasswords ? 'text' : 'password'}
                value={currentPassword}
                onChange={(e) => {
                  setCurrentPassword(e.target.value)
                  setPasswordError('')
                  setPasswordMessage('')
                }}
                autoComplete="current-password"
                required
              />
            </div>

            <div className="profile-form-group">
              <label htmlFor="new-password">
                Nouveau mot de passe
              </label>
              <input
                id="new-password"
                type={showPasswords ? 'text' : 'password'}
                value={newPassword}
                onChange={(e) => {
                  setNewPassword(e.target.value)
                  setPasswordError('')
                  setPasswordMessage('')
                }}
                minLength={8}
                autoComplete="new-password"
                required
              />
            </div>

            <div className="profile-form-group">
              <label htmlFor="confirm-password">
                Confirmer le nouveau mot de passe
              </label>
              <input
                id="confirm-password"
                type={showPasswords ? 'text' : 'password'}
                value={confirmPassword}
                onChange={(e) => {
                  setConfirmPassword(e.target.value)
                  setPasswordError('')
                  setPasswordMessage('')
                }}
                minLength={8}
                autoComplete="new-password"
                required
              />
            </div>

            <div className="profile-form-group password-visibility">
              <label>
                <input
                  type="checkbox"
                  checked={showPasswords}
                  onChange={(e) => setShowPasswords(e.target.checked)}
                />
                Afficher les mots de passe
              </label>
            </div>

            <div className="profile-actions">
              <button
                type="button"
                onClick={handleResetPassword}
                disabled={isChangingPassword}
              >
                Réinitialiser
              </button>

              <button type="submit" disabled={isChangingPassword}>
                {isChangingPassword
                  ? 'Modification...'
                  : 'Modifier le mot de passe'}
              </button>
            </div>
          </form>
        </div>
      </section>

      {/* EVENT HISTORY */}
      <section className="profile-history">
        <div className="history-header">
          <div>
            <p className="profile-eyebrow">MES ACTIVITÉS</p>
            <h2>Historique des événements</h2>
            <p className="profile-subtitle">
              Retrouvez les événements que vous avez créés.
            </p>
          </div>

          {!historyLoading && !historyError && (
            <span className="history-count">
              {history.length} événement(s)
            </span>
          )}
        </div>

        {historyLoading ? (
          <div className="history-state">
            <p>Chargement de votre historique...</p>
          </div>
        ) : historyError ? (
          <div className="history-state history-error">
            <p>{historyError}</p>
            <button
              type="button"
              onClick={() => setHistoryRetry((value) => value + 1)}
            >
              Réessayer
            </button>
          </div>
        ) : history.length === 0 ? (
          <div className="history-state">
            <div className="history-empty-icon">📅</div>
            <h3>Aucun événement trouvé</h3>
            <p>
              Les événements que vous créez apparaîtront ici.
            </p>
            <Link to="/creer-match" className="history-create-link">
              Créer un événement
            </Link>
          </div>
        ) : (
          <div className="history-list">
            {history.map((event) => (
              <article className="history-item" key={event.id}>
                <div className="history-item-main">
                  <div className="history-item-info">
                    <span className="history-sport">
                      {event.sport?.name ||
                        event.sport?.nom ||
                        'Sport'}
                    </span>

                    <h3>
                      {event.titre || 'Événement sans titre'}
                    </h3>

                    <div className="history-details">
                      <span>
                        <strong>Date :</strong>{' '}
                        {formatEventDate(event.date)}
                      </span>

                      <span>
                        <strong>Heure :</strong>{' '}
                        {event.heure || 'Non définie'}
                      </span>

                      <span>
                        <strong>Lieu :</strong>{' '}
                        {event.lieu || 'Non défini'}
                      </span>
                    </div>
                  </div>

                  <span
                    className={`history-status status-${String(
                      event.status || 'inconnu'
                    ).toLowerCase()}`}
                  >
                    {getStatusLabel(event.status)}
                  </span>
                </div>

                <div className="history-item-footer">
                  <span>
                    {event.maxParticipants
                      ? `${event.maxParticipants} participants maximum`
                      : 'Nombre de participants non précisé'}
                  </span>

                  <Link to={`/events/${event.id}`}>
                    Voir les détails →
                  </Link>
                </div>
              </article>
            ))}
          </div>
        )}
      </section>

      {/* ACCOUNT ACTIONS */}
      <section className="profile-logout-section">
        <div>
          <h2>Votre compte</h2>
          <p>Vous souhaitez quitter votre espace iSport ?</p>
        </div>

        <button
          type="button"
          className="profile-logout-btn"
          onClick={onLogout}
        >
          Déconnexion
          <span aria-hidden="true">↗</span>
        </button>
      </section>
    </div>
  )
}

export default Profile
