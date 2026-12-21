import { Client } from '@stomp/stompjs';

const API_BASE_URL = (import.meta.env.VITE_API_URL || 'http://localhost:8080').replace(/\/+$/, '');
const WS_URL = `${API_BASE_URL.replace(/^http/i, 'ws')}/ws`;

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

export function subscribeToEventMessages(
  eventId,
  { onMessage, onStatusChange, onError } = {}
) {
  const initialToken = getAuthToken();
  if (!eventId || !initialToken) {
    onStatusChange?.('disconnected');
    return () => {};
  }

  let manuallyClosed = false;
  let fatalError = false;
  let currentSubscription = null;

  const destination = `/topic/events/${eventId}/messages`;

  const client = new Client({
    brokerURL: WS_URL,
    connectHeaders: {
      Authorization: `Bearer ${initialToken}`,
    },
    reconnectDelay: 5000,
    heartbeatIncoming: 10000,
    heartbeatOutgoing: 10000,
    beforeConnect: () => {
      const freshToken = getAuthToken();
      if (!freshToken) {
        fatalError = true;
        onStatusChange?.('disconnected');
        onError?.('Authentification requise pour le chat en temps réel.');
        void client.deactivate();
        return;
      }
      client.connectHeaders = {
        Authorization: `Bearer ${freshToken}`,
      };
      onStatusChange?.('connecting');
    },
    onConnect: () => {
      if (manuallyClosed) {
        void client.deactivate();
        return;
      }

      currentSubscription?.unsubscribe();
      onError?.('');
      onStatusChange?.('connected');

      currentSubscription = client.subscribe(destination, (frame) => {
        if (manuallyClosed || !frame?.body) return;
        try {
          const payload = JSON.parse(frame.body);
          if (payload && typeof payload === 'object') {
            onMessage?.(payload);
          }
        } catch {
          // Ignore un message JSON malformé
        }
      });
    },
    onStompError: (frame) => {
      if (manuallyClosed) return;
      fatalError = true;
      const reason = frame.headers?.message || 'Connexion temps réel refusée.';
      onError?.(reason);
      onStatusChange?.('error');
      void client.deactivate();
    },
    onWebSocketError: () => {
      if (manuallyClosed || fatalError) return;
      onStatusChange?.('disconnected');
    },
    onWebSocketClose: () => {
      currentSubscription = null;
      if (manuallyClosed || fatalError) return;
      onStatusChange?.('disconnected');
    },
  });

  client.activate();

  return () => {
    manuallyClosed = true;
    currentSubscription?.unsubscribe();
    currentSubscription = null;
    void client.deactivate();
  };
}