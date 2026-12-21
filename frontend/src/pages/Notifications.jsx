
import { useCallback, useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import {
  getNotifications,
  markAllNotificationsAsRead,
  markNotificationAsRead,
} from '../services/notificationService'
import './Notifications.css'

function formatDateTime(isoString) {
  if (!isoString) return ''

  const date = new Date(isoString)
  if (Number.isNaN(date.getTime())) return ''

  return date.toLocaleString('fr-FR', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  })
}

function typeLabel(type) {
  switch (type) {
    case 'NEW_MESSAGE':
      return 'Nouveau message'
    case 'EVENT_UPDATED':
      return 'Événement modifié'
    case 'EVENT_CANCELLED':
      return 'Événement annulé'
    case 'EVENT_JOINED':
      return 'Nouveau participant'
    default:
      return 'Notification'
  }
}

function NotificationHeadline({ notif }) {
  const eventLink = (
    <Link to={`/events/${notif.eventId}`} className="notif-event-link">
      {notif.eventTitle || `Événement #${notif.eventId}`}
    </Link>
  )

  switch (notif.type) {
    case 'NEW_MESSAGE':
      return (
        <p className="notif-headline">
          {notif.senderLogin ? (
            <>
              <strong>{notif.senderLogin}</strong> a publié un message dans{' '}
            </>
          ) : (
            <>Nouveau message dans </>
          )}
          {eventLink}
        </p>
      )

    case 'EVENT_UPDATED':
      return (
        <p className="notif-headline">
          <strong>{notif.senderLogin || 'Le créateur'}</strong> a modifié les
          informations de {eventLink}.
        </p>
      )

    case 'EVENT_CANCELLED':
      return (
        <p className="notif-headline">
          <strong>{notif.senderLogin || 'Le créateur'}</strong> a annulé{' '}
          {eventLink}.
        </p>
      )

    case 'EVENT_JOINED':
      return (
        <p className="notif-headline">
          {notif.senderLogin ? (
            <>
              <strong>{notif.senderLogin}</strong> a rejoint{' '}
            </>
          ) : (
            <>Un nouveau participant a rejoint </>
          )}
          {eventLink}.
        </p>
      )

    default:
      return (
        <p className="notif-headline">
          Nouvelle activité dans {eventLink}.
        </p>
      )
  }
}

function Notifications() {
  const [notifications, setNotifications] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [busyId, setBusyId] = useState(null)
  const [markingAll, setMarkingAll] = useState(false)
  const [reloadKey, setReloadKey] = useState(0)

  const loadNotifications = useCallback(() => {
    setLoading(true)
    setError('')
    setReloadKey((key) => key + 1)
  }, [])

  useEffect(() => {
    let active = true

    async function fetchNotifications() {
      try {
        const data = await getNotifications()

        if (active) {
          setNotifications(Array.isArray(data) ? data : [])
        }
      } catch (err) {
        if (active) {
          setError(err.message || 'Impossible de charger les notifications.')
        }
      } finally {
        if (active) {
          setLoading(false)
        }
      }
    }

    fetchNotifications()

    return () => {
      active = false
    }
  }, [reloadKey])

  const unreadCount = notifications.filter((item) => !item.read).length

  async function handleMarkRead(id) {
    setBusyId(id)
    setError('')

    try {
      const updated = await markNotificationAsRead(id)

      setNotifications((current) =>
        current.map((item) => (item.id === id ? updated : item))
      )
    } catch (err) {
      setError(err.message || 'Impossible de marquer la notification comme lue.')
    } finally {
      setBusyId(null)
    }
  }

  async function handleMarkAllRead() {
    setMarkingAll(true)
    setError('')

    try {
      await markAllNotificationsAsRead()

      setNotifications((current) =>
        current.map((item) => ({ ...item, read: true }))
      )
    } catch (err) {
      setError(err.message || 'Impossible de tout marquer comme lu.')
    } finally {
      setMarkingAll(false)
    }
  }

  return (
    <section className="notif-page">
      <header className="notif-header">
        <div>
          <h2 className="notif-title">Notifications</h2>
          <p className="notif-subtitle">
            {unreadCount > 0
              ? `${unreadCount} notification${unreadCount > 1 ? 's' : ''} non lue${unreadCount > 1 ? 's' : ''}`
              : 'Vous êtes à jour.'}
          </p>
        </div>

        <div className="notif-header-actions">
          <button
            type="button"
            className="notif-btn notif-btn-ghost"
            onClick={loadNotifications}
            disabled={loading}
          >
            Actualiser
          </button>

          <button
            type="button"
            className="notif-btn notif-btn-primary"
            onClick={handleMarkAllRead}
            disabled={markingAll || unreadCount === 0}
          >
            {markingAll ? 'Mise à jour...' : 'Tout marquer comme lu'}
          </button>
        </div>
      </header>

      {error && (
        <div className="notif-state notif-error" role="alert">
          <p>{error}</p>
          <button
            type="button"
            className="notif-btn notif-btn-ghost"
            onClick={loadNotifications}
          >
            Réessayer
          </button>
        </div>
      )}

      {loading && (
        <div className="notif-state">
          <p>Chargement des notifications...</p>
        </div>
      )}

      {!loading && !error && notifications.length === 0 && (
        <div className="notif-state notif-empty">
          <p>Aucune notification pour le moment.</p>
          <Link to="/tableau-de-bord" className="notif-btn notif-btn-primary">
            Voir les événements
          </Link>
        </div>
      )}

      {!loading && notifications.length > 0 && (
        <ul className="notif-list">
          {notifications.map((notif) => (
            <li
              key={notif.id}
              className={
                notif.read
                  ? 'notif-card notif-read'
                  : 'notif-card notif-unread'
              }
            >
              <div className="notif-card-top">
                <div className="notif-badges">
                  <span className="notif-type-badge">
                    {typeLabel(notif.type)}
                  </span>

                  {!notif.read && (
                    <span className="notif-dot-badge">Non lue</span>
                  )}
                </div>

                <time className="notif-date">
                  {formatDateTime(notif.createdAt)}
                </time>
              </div>

              <div className="notif-card-body">
                <NotificationHeadline notif={notif} />
                <p className="notif-preview">{notif.messagePreview}</p>
              </div>

              <div className="notif-card-actions">
                <Link
                  to={`/events/${notif.eventId}`}
                  className="notif-link-btn"
                >
                  Voir l'événement →
                </Link>

                {!notif.read && (
                  <button
                    type="button"
                    className="notif-btn notif-btn-ghost"
                    onClick={() => handleMarkRead(notif.id)}
                    disabled={busyId === notif.id}
                  >
                    {busyId === notif.id
                      ? 'En cours...'
                      : 'Marquer comme lue'}
                  </button>
                )}
              </div>
            </li>
          ))}
        </ul>
      )}
    </section>
  )
}

export default Notifications
