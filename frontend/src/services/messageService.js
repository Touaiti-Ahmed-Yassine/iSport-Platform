const API_BASE_URL = import.meta.env.VITE_API_URL || "http://localhost:8080";

// ⚠️ À ADAPTER : réutilisez le getter de token de votre src/services/authService.js existant
function getAuthToken() {
  return localStorage.getItem("token");
}

export async function sendEventMessage(eventId, content) {
  const token = getAuthToken();
  if (!token) {
    const err = new Error("Vous devez être connecté pour envoyer un message.");
    err.status = 401;
    throw err;
  }

  let response;
  try {
    response = await fetch(`${API_BASE_URL}/api/events/${eventId}/messages`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({ content: content.trim() }),
    });
  } catch {
    throw new Error("Impossible de joindre le serveur. Vérifiez votre connexion.");
  }

  let payload = null;
  try {
    payload = await response.json();
  } catch {
    payload = null;
  }

  if (!response.ok) {
    const fallbackByStatus = {
      400: "Le message est invalide.",
      401: "Votre session a expiré. Veuillez vous reconnecter.",
      403: "Vous n'êtes pas autorisé à envoyer un message dans cet événement.",
      404: "Cet événement est introuvable.",
    };
    const error = new Error(
      payload?.message || fallbackByStatus[response.status] || "Erreur lors de l'envoi du message."
    );
    error.status = response.status;
    error.fieldErrors = payload?.fieldErrors || null;
    throw error;
  }

  return payload;
}