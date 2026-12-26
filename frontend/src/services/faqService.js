const API_BASE_URL = (
  import.meta.env.VITE_API_URL || 'http://localhost:8080'
).replace(/\/+$/, '')

export async function sendFaqQuestion(question, history = []) {
  const response = await fetch(`${API_BASE_URL}/api/faq/chat`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      question,
      history: history.slice(-10),
    }),
  })

  const data = await response.json().catch(() => ({}))

  if (!response.ok) {
    throw new Error(
      data.message || data.detail || 'Unable to contact the FAQ assistant.'
    )
  }

  return data
}
