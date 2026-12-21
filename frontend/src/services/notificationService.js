import { getToken } from './authService'

const API_BASE_URL = (import.meta.env.VITE_API_URL || 'http://localhost:8080').replace(/\/+$/, '')
const API_URL = `${API_BASE_URL}/api/notifications`

export const NOTIFICATIONS_UPDATED_EVENT = 'isport:notifications-updated'

function getAuthHeaders() {
  const token = getToken()
  return token ? { Authorization: `Bearer ${token}` } : {}
}

function emitNotificationsUpdated() {
  if (typeof window !== 'undefined') {
    window.dispatchEvent(new CustomEvent(NOTIFICATIONS_UPDATED_EVENT))
  }
}

async function parseError(response, fallback) {
  const body = await response.json().catch(() => null)
  return body?.message || body?.error || `${fallback} (code ${response.status})`
}

/**
 * US-22: Fetch all notifications for the authenticated user.
 */
export async function getNotifications() {
  let response
  try {
    response = await fetch(API_URL, {
      headers: {
        ...getAuthHeaders(),
      },
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (!response.ok) {
    throw new Error(await parseError(response, 'Impossible de charger les notifications'))
  }

  return response.json()
}

/**
 * US-24: Fetch unread notification count for the authenticated user.
 */
export async function getUnreadNotificationCount() {
  let response
  try {
    response = await fetch(`${API_URL}/unread-count`, {
      headers: {
        ...getAuthHeaders(),
      },
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (!response.ok) {
    throw new Error(await parseError(response, 'Impossible de charger le compteur'))
  }

  const data = await response.json()
  return typeof data?.unreadCount === 'number' ? data.unreadCount : 0
}

/**
 * US-24: Mark a single notification as read.
 */
export async function markNotificationAsRead(id) {
  const response = await fetch(`${API_URL}/${id}/read`, {
    method: 'PATCH',
    headers: {
      ...getAuthHeaders(),
    },
  })

  if (!response.ok) {
    throw new Error(await parseError(response, 'Impossible de marquer comme lue'))
  }

  const updated = await response.json()
  emitNotificationsUpdated()
  return updated
}

/**
 * US-24: Mark all notifications of the authenticated user as read.
 */
export async function markAllNotificationsAsRead() {
  const response = await fetch(`${API_URL}/read-all`, {
    method: 'PATCH',
    headers: {
      ...getAuthHeaders(),
    },
  })

  if (!response.ok) {
    throw new Error(await parseError(response, 'Impossible de tout marquer comme lu'))
  }

  const result = await response.json()
  emitNotificationsUpdated()
  return result
}
