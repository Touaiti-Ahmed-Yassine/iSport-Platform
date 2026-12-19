
const API_URL = 'http://localhost:8080/api/auth'

async function post(path, body) {
  const response = await fetch(`${API_URL}${path}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })

  const data = await response.json().catch(() => ({}))

  if (!response.ok) {
    throw new Error(data.message || 'Une erreur est survenue.')
  }

  return data
}

async function authenticatedRequest(path, method, body = null) {
  const token = getToken()

  if (!token) {
    throw new Error('Vous devez être connecté.')
  }

  const options = {
    method,
    headers: {
      Authorization: `Bearer ${token}`,
      ...(body !== null ? { 'Content-Type': 'application/json' } : {}),
    },
  }

  if (body !== null) {
    options.body = JSON.stringify(body)
  }

  const response = await fetch(`${API_URL}${path}`, options)

  const data = await response.json().catch(() => ({}))

  if (response.status === 401) {
    logout()
    throw new Error('Session expirée. Veuillez vous reconnecter.')
  }

  if (!response.ok) {
    throw new Error(data.message || 'Une erreur est survenue.')
  }

  return data
}

export const register = (payload) => post('/register', payload)

export async function login(payload) {
  const data = await post('/login', payload)
  localStorage.setItem('token', data.token)
  return data
}

export function logout() {
  localStorage.removeItem('token')
}

export function getToken() {
  return localStorage.getItem('token')
}

export async function getCurrentUser() {
  const token = getToken()

  if (!token) return null

  const response = await fetch(`${API_URL}/me`, {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  })

  if (response.status === 401) {
    logout()
    return null
  }

  if (!response.ok) {
    throw new Error('Impossible de récupérer la session.')
  }

  return response.json()
}

// Update profile
export async function updateProfile(payload) {
  const data = await authenticatedRequest('/me', 'PUT', payload)

  // The backend returns a new token after updating the profile.
  if (data.token) {
    localStorage.setItem('token', data.token)
  }

  return data
}

// Change password
export async function changePassword(payload) {
  await authenticatedRequest('/change-password', 'PUT', payload)
}
