import { getToken } from './authService'

const API_BASE_URL = (import.meta.env.VITE_API_URL || 'http://localhost:8080').replace(/\/+$/, '')
const API_URL = `${API_BASE_URL}/api`

function getAuthHeaders() {
  const token = getToken()

  return token
    ? { Authorization: `Bearer ${token}` }
    : {}
}

export async function getSports() {
  const response = await fetch(`${API_URL}/sports`)

  if (!response.ok) {
    throw new Error('Impossible de charger les sports')
  }

  return response.json()
}

export async function createEvent(event) {
  const response = await fetch(`${API_URL}/events`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      ...getAuthHeaders(),
    },
    body: JSON.stringify(event),
  })

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    const errorMsg = errorBody?.message || errorBody?.error || `Impossible de créer l'événement (code ${response.status})`
    throw new Error(errorMsg)
  }

  return response.json()
}

export async function getUpcomingEvents() {
  let response

  try {
    response = await fetch(`${API_URL}/events/upcoming`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (!response.ok) {
    throw new Error(`Impossible de charger les événements (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-26: Historique des événements créés par l'utilisateur connecté
 */
export async function getMyEvents() {
  let response

  try {
    response = await fetch(`${API_URL}/events/my-events`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(errorBody?.message || `Impossible de charger votre historique (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-07: Détails d'un événement
 */
export async function getEventById(id) {
  let response

  try {
    response = await fetch(`${API_URL}/events/${id}`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (response.status === 404) {
    throw new Error('Événement introuvable')
  }

  if (!response.ok) {
    throw new Error(`Impossible de charger l'événement (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-09: Modifier un événement
 */
export async function updateEvent(id, eventData) {
  const response = await fetch(`${API_URL}/events/${id}`, {
    method: 'PUT',
    headers: {
      'Content-Type': 'application/json',
      ...getAuthHeaders(),
    },
    body: JSON.stringify(eventData),
  })

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(errorBody?.message || `Impossible de modifier l'événement (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-10: Annuler un événement
 */
export async function cancelEvent(id) {
  const response = await fetch(`${API_URL}/events/${id}/cancel`, {
    method: 'PATCH',
    headers: {
      ...getAuthHeaders(),
    },
  })

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(errorBody?.message || `Impossible d'annuler l'événement (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-11: Rejoindre un événement
 */
export async function joinEvent(id) {
  return participationRequest(id, 'join', "Impossible de rejoindre l'événement")
}

/**
 * US-12: Quitter un événement
 */
export async function leaveEvent(id) {
  return participationRequest(id, 'leave', "Impossible de quitter l'événement")
}

async function participationRequest(id, action, defaultMessage) {
  const response = await fetch(`${API_URL}/events/${id}/${action}`, {
    method: 'POST',
    headers: {
      ...getAuthHeaders(),
    },
  })

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    const byStatus = {
      401: 'Veuillez vous connecter.',
      404: 'Événement introuvable.',
      409: "Action impossible : événement complet, annulé, passé, ou inscription déjà à jour.",
    }
    throw new Error(errorBody?.message || byStatus[response.status] || `${defaultMessage} (code ${response.status})`)
  }

  return response.json()
}

/**
 * US-10: Supprimer un événement
 */
export async function deleteEvent(id) {
  const response = await fetch(`${API_URL}/events/${id}`, {
    method: 'DELETE',
    headers: {
      ...getAuthHeaders(),
    },
  })

  if (!response.ok && response.status !== 204) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(errorBody?.message || `Impossible de supprimer l'événement (code ${response.status})`)
  }

  return true
}

/**
 * US-14 à US-18 : recherche paginée d'événements.
 * GET /api/events/search?sportId=&dateFrom=&dateTo=&lieu=&page=&size=
 */
export async function searchEvents({ sportId, dateFrom, dateTo, lieu, page = 0, size = 10 } = {}) {
  const params = new URLSearchParams()

  if (sportId) params.set('sportId', sportId)
  if (dateFrom) params.set('dateFrom', dateFrom)
  if (dateTo) params.set('dateTo', dateTo)
  if (lieu && lieu.trim()) params.set('lieu', lieu.trim())
  params.set('page', page)
  params.set('size', size)

  let response

  try {
    response = await fetch(`${API_URL}/events/search?${params.toString()}`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur')
  }

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(errorBody?.message || `Impossible de lancer la recherche (code ${response.status})`)
  }

  return response.json()
}
