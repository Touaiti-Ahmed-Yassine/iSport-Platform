import { useEffect, useState } from 'react';
import {
  getEventMessages,
  subscribeToEventMessages,
} from '../../services/messageService';
import './EventMessageList.css';

const STATUS_LABELS = {
  connecting: 'Connexion en direct...',
  connected: 'En direct',
  disconnected: 'Hors ligne',
  error: 'Temps réel indisponible',
};

function formatMessageDate(isoDate) {
  if (!isoDate) return '';
  const date = new Date(isoDate);
  if (Number.isNaN(date.getTime())) return '';
  return date.toLocaleString('fr-FR', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function mergeMessages(existing, incoming) {
  const byId = new Map();
  const withoutId = [];

  for (const msg of [...existing, ...incoming]) {
    if (!msg) continue;
    if (msg.id !== null && msg.id !== undefined) {
      byId.set(msg.id, msg);
    } else {
      withoutId.push(msg);
    }
  }

  return [...byId.values(), ...withoutId].sort((a, b) => {
    const timeA = a.createdAt ? Date.parse(a.createdAt) : 0;
    const timeB = b.createdAt ? Date.parse(b.createdAt) : 0;
    if (!Number.isNaN(timeA) && !Number.isNaN(timeB) && timeA !== timeB) {
      return timeA - timeB;
    }
    return (a.id ?? 0) - (b.id ?? 0);
  });
}

export default function EventMessageList({ eventId, refreshKey = 0 }) {
  const [feedState, setFeedState] = useState({
    eventId: null,
    messages: [],
    hasLoaded: false,
    error: '',
  });
  const [wsState, setWsState] = useState({
    eventId: null,
    status: 'disconnected',
    error: '',
  });

  useEffect(() => {
    if (!eventId) {
      return undefined;
    }

    let cancelled = false;

    getEventMessages(eventId)
      .then((data) => {
        if (cancelled) return;
        const list = Array.isArray(data) ? data : [];
        setFeedState((prev) => ({
          eventId,
          messages:
            prev.eventId === eventId
              ? mergeMessages(prev.messages, list)
              : mergeMessages([], list),
          hasLoaded: true,
          error: '',
        }));
      })
      .catch((err) => {
        if (cancelled) return;
        setFeedState((prev) => {
          if (prev.eventId === eventId && prev.hasLoaded) {
            return prev;
          }
          return {
            eventId,
            messages: prev.eventId === eventId ? prev.messages : [],
            hasLoaded: true,
            error: err.message || 'Impossible de charger les messages.',
          };
        });
      });

    return () => {
      cancelled = true;
    };
  }, [eventId, refreshKey]);

  useEffect(() => {
    if (!eventId) {
      return undefined;
    }

    let active = true;

    const unsubscribe = subscribeToEventMessages(eventId, {
      onMessage: (newMessage) => {
        if (!active) return;
        setFeedState((prev) => ({
          eventId,
          messages:
            prev.eventId === eventId
              ? mergeMessages(prev.messages, [newMessage])
              : mergeMessages([], [newMessage]),
          hasLoaded: prev.eventId === eventId ? prev.hasLoaded : false,
          error: prev.eventId === eventId ? prev.error : '',
        }));
      },
      onStatusChange: (status) => {
        if (!active) return;
        setWsState((prev) => ({
          eventId,
          status,
          error: prev.eventId === eventId ? prev.error : '',
        }));
      },
      onError: (message) => {
        if (!active) return;
        setWsState((prev) => ({
          eventId,
          status: prev.eventId === eventId ? prev.status : 'disconnected',
          error: message,
        }));
      },
    });

    return () => {
      active = false;
      unsubscribe();
    };
  }, [eventId]);

  const isCurrentEvent = Boolean(eventId) && feedState.eventId === eventId;
  const loading = Boolean(eventId) && (!isCurrentEvent || !feedState.hasLoaded);
  const error = isCurrentEvent ? feedState.error : '';
  const messages = isCurrentEvent ? feedState.messages : [];

  const isCurrentWs = Boolean(eventId) && wsState.eventId === eventId;
  const wsStatus = isCurrentWs ? wsState.status : 'disconnected';
  const wsError = isCurrentWs ? wsState.error : '';

  if (loading) {
    return <p className="event-messages-status">Chargement des messages...</p>;
  }

  if (error) {
    return (
      <p className="event-messages-status event-messages-error" role="alert">
        {error}
      </p>
    );
  }

  return (
    <div className="event-messages-container">
      <div className="event-messages-live-bar">
        <span className={`event-ws-badge event-ws-badge--${wsStatus}`}>
          <span className="event-ws-dot" aria-hidden="true" />
          {STATUS_LABELS[wsStatus] || STATUS_LABELS.disconnected}
        </span>
        {wsError && (
          <span className="event-ws-error-text" role="status">
            {wsError}
          </span>
        )}
      </div>

      {messages.length === 0 ? (
        <p className="event-messages-status">
          Aucun message pour le moment. Soyez le premier à écrire !
        </p>
      ) : (
        <div className="event-messages-list">
          {messages.map((msg, index) => (
            <article
              key={msg.id ?? `${msg.senderId}-${msg.createdAt}-${index}`}
              className="event-message-item"
            >
              <div className="event-message-header">
                <span className="event-message-sender">{msg.senderName}</span>
                <time className="event-message-date" dateTime={msg.createdAt}>
                  {formatMessageDate(msg.createdAt)}
                </time>
              </div>
              <p className="event-message-content">{msg.content}</p>
            </article>
          ))}
        </div>
      )}
    </div>
  );
}