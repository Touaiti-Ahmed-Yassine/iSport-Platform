
import { getToken } from './authService'

const API_URL = 'http://localhost:8080/api'

function getAuthHeaders() {
  const token = getToken()

  return token
    ? { Authorization: `Bearer ${token}` }
    : {}
}

async function handleResponse(response, defaultMessage) {
  const data = await response.json().catch(() => null)

  if (response.status === 401) {
    throw new Error('Session expirée. Veuillez vous reconnecter.')
  }

  if (!response.ok) {
    throw new Error(
      data?.message ||
      data?.error ||
      `${defaultMessage} (code ${response.status})`
    )
  }

  return data
}

export async function getSports() {
  let response

  try {
    response = await fetch(`${API_URL}/sports`)
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(response, 'Impossible de charger les sports')
}

export async function createEvent(event) {
  let response

  try {
    response = await fetch(`${API_URL}/events`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        ...getAuthHeaders(),
      },
      body: JSON.stringify(event),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(response, "Impossible de créer l'événement")
}

export async function getUpcomingEvents() {
  let response

  try {
    response = await fetch(`${API_URL}/events/upcoming`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(response, 'Impossible de charger les événements')
}

// Get every event created by the authenticated user.
export async function getMyEvents() {
  const token = getToken()

  if (!token) {
    throw new Error('Vous devez être connecté.')
  }

  let response

  try {
    response = await fetch(`${API_URL}/events/my-events`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(
    response,
    'Impossible de charger votre historique'
  )
}

export async function getEventById(id) {
  let response

  try {
    response = await fetch(`${API_URL}/events/${id}`, {
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  if (response.status === 404) {
    throw new Error('Événement introuvable')
  }

  return handleResponse(response, "Impossible de charger l'événement")
}

export async function updateEvent(id, eventData) {
  let response

  try {
    response = await fetch(`${API_URL}/events/${id}`, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        ...getAuthHeaders(),
      },
      body: JSON.stringify(eventData),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(response, "Impossible de modifier l'événement")
}

export async function cancelEvent(id) {
  let response

  try {
    response = await fetch(`${API_URL}/events/${id}/cancel`, {
      method: 'PATCH',
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  return handleResponse(response, "Impossible d'annuler l'événement")
}

export async function deleteEvent(id) {
  let response

  try {
    response = await fetch(`${API_URL}/events/${id}`, {
      method: 'DELETE',
      headers: getAuthHeaders(),
    })
  } catch {
    throw new Error('Impossible de contacter le serveur.')
  }

  if (response.status === 401) {
    throw new Error('Session expirée. Veuillez vous reconnecter.')
  }

  if (!response.ok && response.status !== 204) {
    const data = await response.json().catch(() => null)

    throw new Error(
      data?.message ||
      "Impossible de supprimer l'événement"
    )
  }

  return true
}
