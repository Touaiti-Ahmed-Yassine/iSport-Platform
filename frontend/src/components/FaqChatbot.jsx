
import { useEffect, useRef, useState } from 'react'
import { sendFaqQuestion } from '../services/faqService'
import './FaqChatbot.css'

const INITIAL_SUGGESTIONS = [
  'How do I create an account?',
  'How do I create an event?',
  'How do I join an event?',
  'How do I change my password?',
]

function FaqChatbot() {
  const [isOpen, setIsOpen] = useState(false)
  const [question, setQuestion] = useState('')
  const [isLoading, setIsLoading] = useState(false)
  const [messages, setMessages] = useState([
    {
      id: 1,
      role: 'assistant',
      content: 'Hello! I am the iSport assistant. How can I help you?',
    },
  ])

  const messagesEndRef = useRef(null)
  const inputRef = useRef(null)

  useEffect(() => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' })
  }, [messages, isLoading, isOpen])

  useEffect(() => {
    if (isOpen) {
      inputRef.current?.focus()
    }
  }, [isOpen])

  async function handleSend(customQuestion) {
    const text = (customQuestion ?? question).trim()

    if (!text || isLoading) return

    setQuestion('')
    setMessages((current) => [
      ...current,
      {
        id: Date.now(),
        role: 'user',
        content: text,
      },
    ])
    setIsLoading(true)

    try {
      const history = messages
        .slice(-10)
        .map(({ role, content }) => ({ role, content }))

      const data = await sendFaqQuestion(text, history)

      setMessages((current) => [
        ...current,
        {
          id: Date.now() + 1,
          role: 'assistant',
          content: data.answer || 'I could not generate an answer.',
          source: data.source,
        },
      ])
    } catch (error) {
      setMessages((current) => [
        ...current,
        {
          id: Date.now() + 1,
          role: 'assistant',
          content:
            error.message ||
            'The FAQ assistant is temporarily unavailable. Please try again.',
          isError: true,
        },
      ])
    } finally {
      setIsLoading(false)
    }
  }

  function handleSubmit(event) {
    event.preventDefault()
    handleSend()
  }

  return (
    <div className="faq-chatbot">
      {isOpen && (
        <section
          className="faq-chat-panel"
          aria-label="iSport FAQ assistant"
        >
          <header className="faq-chat-header">
            <div className="faq-chat-header-info">
              <div className="faq-chat-avatar">i</div>
              <div>
                <strong>iSport Assistant</strong>
                <span>
                  <span className="faq-online-dot" />
                  Here to help
                </span>
              </div>
            </div>

            <button
              type="button"
              className="faq-close-button"
              onClick={() => setIsOpen(false)}
              aria-label="Close chat"
            >
              ×
            </button>
          </header>

          <div className="faq-chat-messages" aria-live="polite">
            <div className="faq-chat-date">iSPORT SUPPORT</div>

            {messages.map((message) => (
              <div
                key={message.id}
                className={`faq-message faq-message-${message.role}`}
              >
                <div
                  className={`faq-message-bubble ${
                    message.isError ? 'faq-message-error' : ''
                  }`}
                >
                  {message.content}
                </div>

                {message.source && (
                  <span className="faq-message-source">
                    Source: {message.source}
                  </span>
                )}
              </div>
            ))}

            {messages.length === 1 && (
              <div className="faq-suggestions">
                <span>QUICK QUESTIONS</span>
                {INITIAL_SUGGESTIONS.map((suggestion) => (
                  <button
                    type="button"
                    key={suggestion}
                    disabled={isLoading}
                    onClick={() => handleSend(suggestion)}
                  >
                    {suggestion}
                    <span>→</span>
                  </button>
                ))}
              </div>
            )}

            {isLoading && (
              <div className="faq-message faq-message-assistant">
                <div className="faq-message-bubble faq-typing">
                  <span />
                  <span />
                  <span />
                </div>
              </div>
            )}

            <div ref={messagesEndRef} />
          </div>

          <form className="faq-chat-form" onSubmit={handleSubmit}>
            <input
              ref={inputRef}
              type="text"
              value={question}
              onChange={(event) => setQuestion(event.target.value)}
              placeholder="Ask me anything about iSport..."
              maxLength={1000}
              disabled={isLoading}
              aria-label="Your question"
            />

            <button
              type="submit"
              disabled={!question.trim() || isLoading}
              aria-label="Send message"
            >
  <svg
    xmlns="http://www.w3.org/2000/svg"
    width="20"
    height="20"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    strokeWidth="2"
    strokeLinecap="round"
    strokeLinejoin="round"
    aria-hidden="true"
  >
    <path d="M22 2 11 13" />
    <path d="m22 2-7 20-4-9-9-4Z" />
  </svg>
</button>
          </form>

          <div className="faq-chat-footer">
            Powered by iSport AI
          </div>
        </section>
      )}

      <button
        type="button"
        className={`faq-chat-launcher ${isOpen ? 'is-open' : ''}`}
        onClick={() => setIsOpen((current) => !current)}
        aria-label={isOpen ? 'Close FAQ assistant' : 'Open FAQ assistant'}
        aria-expanded={isOpen}
      >
        {isOpen ? '×' : '✦'}
        {!isOpen && <span>Ask iSport</span>}
      </button>
    </div>
  )
}

export default FaqChatbot
