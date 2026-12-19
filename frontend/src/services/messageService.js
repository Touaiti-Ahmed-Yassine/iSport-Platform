const API_BASE_URL = (import.meta.env.VITE_API_URL || 'http://localhost:8080').replace(/\/+$/, '');

function getAuthToken() {
  return localStorage.getItem('token');
}

async function parseErrorMessage(response, fallbackMessage) {
  try {
    const data = await response.json();
    if (data?.message) return data.message;
    if (data?.error) return data.error;
  } catch {
    // Garde le message par défaut si la réponse n'est pas du JSON
  }
  return fallbackMessage;
}

export async function sendEventMessage(eventId, content) {
  const token = getAuthToken();
  const headers = {
    'Content-Type': 'application/json',
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
  };

  const response = await fetch(`${API_BASE_URL}/api/events/${eventId}/messages`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ content }),
  });

  if (!response.ok) {
    const errorMessage = await parseErrorMessage(
      response,
      "Impossible d'envoyer le message."
    );
    const error = new Error(errorMessage);
    error.status = response.status;
    throw error;
  }

  return response.json();
}

export async function getEventMessages(eventId) {
  const token = getAuthToken();
  const headers = token ? { Authorization: `Bearer ${token}` } : {};

  const response = await fetch(`${API_BASE_URL}/api/events/${eventId}/messages`, {
    method: 'GET',
    headers,
  });

  if (!response.ok) {
    const errorMessage = await parseErrorMessage(
      response,
      'Impossible de charger les messages.'
    );
    const error = new Error(errorMessage);
    error.status = response.status;
    throw error;
  }

  return response.json();
}