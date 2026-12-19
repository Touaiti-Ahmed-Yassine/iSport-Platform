
import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import {
  getUpcomingEvents,
  getLocalCreatedEvents,
} from '../services/eventService'
import './Profile.css'

function creatorMatchesUser(event, user) {
  const creator = event?.creator

  if (!creator || !user) return false

  const sameEmail =
    creator.email &&
    user.email &&
    creator.email.toLowerCase() === user.email.toLowerCase()

  const sameLogin =
    creator.login &&
    user.login &&
    creator.login.toLowerCase() === user.login.toLowerCase()

  const creatorId = creator.id_user ?? creator.id
  const userId = user.id_user ?? user.id

  const sameId =
    creatorId != null &&
    userId != null &&
    String(creatorId) === String(userId)

  return Boolean(sameEmail || sameLogin || sameId)
}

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

function Profile({ user, onUpdate }) {
  const [isEditing, setIsEditing] = useState(false)
  const [login, setLogin] = useState(user?.login || '')
  const [email, setEmail] = useState(user?.email || '')
  const [message, setMessage] = useState('')
  const [error, setError] = useState('')

  // Profile photo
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

  // Password
  const [currentPassword, setCurrentPassword] = useState('')
  const [newPassword, setNewPassword] = useState('')
  const [confirmPassword, setConfirmPassword] = useState('')
  const [showPasswords, setShowPasswords] = useState(false)
  const [passwordError, setPasswordError] = useState('')

  // Event history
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
  }, [user])

  // Load profile photo
  useEffect(() => {
    try {
      setProfilePhoto(localStorage.getItem(photoStorageKey) || '')
      setPhotoError('')
    } catch {
      setProfilePhoto('')
      setPhotoError('Impossible de charger la photo.')
    }
  }, [photoStorageKey])

  // Upload profile photo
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

  // Remove profile photo
  const handleRemovePhoto = () => {
    try {
      localStorage.removeItem(photoStorageKey)
      setProfilePhoto('')
      setPhotoError('')
    } catch {
      setPhotoError('Impossible de supprimer la photo.')
    }
  }

  // Load events created by the current user
  useEffect(() => {
    let active = true

    async function loadHistory() {
      setHistoryLoading(true)
      setHistoryError('')

      try {
        const localEvents = getLocalCreatedEvents()
        let upcomingEvents = []

        try {
          const result = await getUpcomingEvents()

          if (!Array.isArray(result)) {
            throw new Error('Format des événements invalide.')
          }

          upcomingEvents = result
        } catch (apiError) {
          if (localEvents.length === 0) {
            throw apiError
          }
        }

        // Keep only events belonging to the current user.
        const userLocalEvents = localEvents.filter((event) =>
          creatorMatchesUser(event, user)
        )

        const userUpcomingEvents = upcomingEvents.filter((event) =>
          creatorMatchesUser(event, user)
        )

        // Merge and remove duplicates using event ID.
        const allEvents = new Map()

        userLocalEvents.forEach((event) => {
          if (event?.id != null) {
            allEvents.set(String(event.id), event)
          }
        })

        userUpcomingEvents.forEach((event) => {
          if (event?.id != null) {
            allEvents.set(String(event.id), {
              ...allEvents.get(String(event.id)),
              ...event,
            })
          }
        })

        const userEvents = Array.from(allEvents.values()).sort(
          (a, b) => {
            const dateA = new Date(
              `${a.date || ''}T${a.heure || '00:00'}`
            )

            const dateB = new Date(
              `${b.date || ''}T${b.heure || '00:00'}`
            )

            return dateB - dateA
          }
        )

        if (active) {
          setHistory(userEvents)
        }
      } catch (err) {
        if (active) {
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

  const initials = (login || 'U')
    .trim()
    .charAt(0)
    .toUpperCase()

  const handleCancel = () => {
    setLogin(user?.login || '')
    setEmail(user?.email || '')
    setMessage('')
    setError('')
    setIsEditing(false)
  }

  // Save profile information
  const handleSave = (event) => {
    event.preventDefault()

    setError('')
    setMessage('')

    const cleanLogin = login.trim()
    const cleanEmail = email.trim().toLowerCase()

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

    const unchanged =
      cleanLogin === (user?.login || '') &&
      cleanEmail === (user?.email || '').toLowerCase()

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

    try {
      onUpdate({
        login: cleanLogin,
        email: cleanEmail,
      })

      setLogin(cleanLogin)
      setEmail(cleanEmail)
      setMessage('Modifications enregistrées dans cette session.')
      setIsEditing(false)
    } catch (err) {
      setError(
        err.message ||
          "Une erreur est survenue lors de la modification du profil."
      )
    }
  }

  // Validate password form (does not update server password)
  const handlePasswordChange = (event) => {
    event.preventDefault()
    setPasswordError('')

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

    setCurrentPassword('')
    setNewPassword('')
    setConfirmPassword('')
    setShowPasswords(false)

    setPasswordError(
      "Vos informations sont valides, mais aucun changement n'a été effectué. La modification réelle nécessite une API sécurisée côté serveur."
    )
  }

  const handleResetPassword = () => {
    setCurrentPassword('')
    setNewPassword('')
    setConfirmPassword('')
    setPasswordError('')
    setShowPasswords(false)
  }

  return (
    <div className="profile-page">

      {/* PROFILE HEADER */}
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
            type="button"
            onClick={() => {
              setMessage('')
              setError('')
              setIsEditing(true)
            }}
          >
            Modifier le profil
          </button>
        )}
      </div>

      {/* PROFILE INFORMATION */}
      <section className="profile-card">
        <div className="profile-cover" />

        <div className="profile-content">

          {/* PROFILE PHOTO */}
          <div className="profile-photo-section">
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

            <div className="profile-photo-actions">
              <label className="profile-photo-upload">
                <input
                  type="file"
                  accept="image/*"
                  onChange={handlePhotoChange}
                />
                <span>
                  {profilePhoto ? 'Changer la photo' : 'Ajouter une photo'}
                </span>
              </label>

              {profilePhoto && (
                <button
                  type="button"
                  className="profile-photo-remove"
                  onClick={handleRemovePhoto}
                >
                  Supprimer
                </button>
              )}

              <p className="profile-photo-hint">
                JPG, PNG ou autre image · Maximum 2 MB
              </p>
            </div>
          </div>

          {photoError && (
            <p className="profile-message" role="alert">
              {photoError}
            </p>
          )}

          <div className="profile-identity">
            <h2>{login || 'Utilisateur'}</h2>
            <span className="profile-badge">Membre iSport</span>
          </div>

          <div className="profile-divider" />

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

              <div className="profile-actions">
                <button type="button" onClick={handleCancel}>
                  Annuler
                </button>
                <button type="submit">Enregistrer</button>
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
              <button type="button" onClick={handleResetPassword}>
                Réinitialiser
              </button>

              <button type="submit">
                Vérifier le mot de passe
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
              Les événements que vous créez apparaîtront ici si leurs
              informations permettent d'identifier leur créateur.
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
    </div>
  )
}

export default Profile
