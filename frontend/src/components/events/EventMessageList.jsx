import { useEffect, useState } from 'react';
import { getEventMessages } from '../../services/messageService';
import './EventMessageList.css';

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

export default function EventMessageList({ eventId, refreshKey = 0 }) {
  const [messages, setMessages] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    if (!eventId) {
      setLoading(false);
      return undefined;
    }

    let cancelled = false;
    setLoading(true);
    setError('');

    getEventMessages(eventId)
      .then((data) => {
        if (!cancelled) {
          setMessages(Array.isArray(data) ? data : []);
        }
      })
      .catch((err) => {
        if (!cancelled) {
          setError(err.message || 'Impossible de charger les messages.');
        }
      })
      .finally(() => {
        if (!cancelled) {
          setLoading(false);
        }
      });

    return () => {
      cancelled = true;
    };
  }, [eventId, refreshKey]);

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

  if (messages.length === 0) {
    return (
      <p className="event-messages-status">
        Aucun message pour le moment. Soyez le premier à écrire !
      </p>
    );
  }

  return (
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
  );
}