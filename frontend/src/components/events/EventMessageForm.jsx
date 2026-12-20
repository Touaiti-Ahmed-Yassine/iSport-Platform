import { useState } from "react";
import { sendEventMessage } from "../../services/messageService";
import "./EventMessageForm.css";

const MAX_LENGTH = 1000;

export default function EventMessageForm({ eventId, onMessageSent, disabled = false }) {
  const [content, setContent] = useState("");
  const [isSending, setIsSending] = useState(false);
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  const handleChange = (e) => {
    setContent(e.target.value);
    if (error) setError("");
    if (success) setSuccess("");
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const trimmed = content.trim();

    if (!trimmed) {
      setError("Veuillez saisir un message avant d'envoyer.");
      return;
    }
    if (trimmed.length > MAX_LENGTH) {
      setError(`Le message ne doit pas dépasser ${MAX_LENGTH} caractères.`);
      return;
    }

    setIsSending(true);
    setError("");
    setSuccess("");

    try {
      const savedMessage = await sendEventMessage(eventId, trimmed);
      setContent("");
      setSuccess("Message envoyé.");
      onMessageSent?.(savedMessage);
    } catch (err) {
      setError(err.message || "Erreur lors de l'envoi du message.");
    } finally {
      setIsSending(false);
    }
  };

  const remaining = MAX_LENGTH - content.length;

  return (
    <form className="event-message-form" onSubmit={handleSubmit} noValidate>
      <label htmlFor={`event-msg-${eventId}`} className="event-message-form__label">
        Envoyer un message
      </label>

      <textarea
        id={`event-msg-${eventId}`}
        className="event-message-form__textarea"
        rows={3}
        maxLength={MAX_LENGTH}
        placeholder="Écrivez votre message aux participants..."
        value={content}
        onChange={handleChange}
        disabled={disabled || isSending}
      />

      <div className="event-message-form__footer">
        <span className="event-message-form__counter">
          {remaining} caractère{remaining > 1 ? "s" : ""} restant{remaining > 1 ? "s" : ""}
        </span>

        <button
          type="submit"
          className="event-message-form__button"
          disabled={disabled || isSending || !content.trim()}
        >
          {isSending ? "Envoi..." : "Envoyer"}
        </button>
      </div>

      {error && (
        <p className="event-message-form__error" role="alert">
          {error}
        </p>
      )}

      {success && (
        <p className="event-message-form__success" role="status">
          {success}
        </p>
      )}
    </form>
  );
}