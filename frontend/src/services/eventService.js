
import { getToken } from './authService'

const API_URL = 'http://localhost:8080/api'
const HISTORY_KEY = 'isport_created_events_history'

function getAuthHeaders() {
  const token = getToken()

  return token
    ? { Authorization: `Bearer ${token}` }
    : {}
}

function readLocalHistory() {
  try {
    const stored = localStorage.getItem(HISTORY_KEY)
    return stored ? JSON.parse(stored) : []
  } catch {
    return []
  }
}

function saveLocalHistory(events) {
  try {
    localStorage.setItem(HISTORY_KEY, JSON.stringify(events))
  } catch (error) {
    console.error('Impossible de sauvegarder l’historique local.', error)
  }
}

function saveEventToHistory(event) {
  if (!event || event.id == null) return

  const history = readLocalHistory()
  const updated = history.filter(
    (item) => String(item.id) !== String(event.id)
  )

  updated.push(event)
  saveLocalHistory(updated)
}

export function getLocalCreatedEvents() {
  return readLocalHistory()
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
    throw new Error(
      errorBody?.message ||
      `Impossible de créer l'événement (code ${response.status})`
    )
  }

  const createdEvent = await response.json()
  saveEventToHistory(createdEvent)

  return createdEvent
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
    throw new Error(
      `Impossible de charger les événements (code ${response.status})`
    )
  }

  return response.json()
}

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
    throw new Error(
      `Impossible de charger l'événement (code ${response.status})`
    )
  }

  return response.json()
}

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
    throw new Error(
      errorBody?.message ||
      `Impossible de modifier l'événement (code ${response.status})`
    )
  }

  const updatedEvent = await response.json()
  saveEventToHistory(updatedEvent)

  return updatedEvent
}

export async function cancelEvent(id) {
  const response = await fetch(`${API_URL}/events/${id}/cancel`, {
    method: 'PATCH',
    headers: getAuthHeaders(),
  })

  if (!response.ok) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(
      errorBody?.message ||
      `Impossible d'annuler l'événement (code ${response.status})`
    )
  }

  const cancelledEvent = await response.json()
  saveEventToHistory(cancelledEvent)

  return cancelledEvent
}

export async function deleteEvent(id) {
  const response = await fetch(`${API_URL}/events/${id}`, {
    method: 'DELETE',
    headers: getAuthHeaders(),
  })

  if (!response.ok && response.status !== 204) {
    const errorBody = await response.json().catch(() => null)
    throw new Error(
      errorBody?.message ||
      `Impossible de supprimer l'événement (code ${response.status})`
    )
  }

  const history = readLocalHistory().filter(
    (event) => String(event.id) !== String(id)
  )
  saveLocalHistory(history)

  return true
}
