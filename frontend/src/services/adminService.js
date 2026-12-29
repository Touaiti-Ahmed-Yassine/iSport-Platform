const API_BASE_URL = (
  import.meta.env.VITE_API_URL || 'http://localhost:8080'
).replace(/\/+$/, '')

const API_URL = `${API_BASE_URL}/api/admin`

async function adminRequest(path, method = 'GET', body = null) {
  const token = localStorage.getItem('token')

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
    throw new Error('Session expirée. Veuillez vous reconnecter.')
  }

  if (response.status === 403) {
    throw new Error("Vous n'avez pas l'autorisation d'effectuer cette action.")
  }

  if (!response.ok) {
    throw new Error(
      data.message || data.error || 'Une erreur est survenue.'
    )
  }

  return data
}

export function getAdminDashboard() {
  return adminRequest('/dashboard')
}

export function getAllUsers() {
  return adminRequest('/users')
}

export function updateUserRole(userId, role) {
  return adminRequest(`/users/${userId}/role`, 'PUT', { role })
}

export function updateUserStatus(userId, active) {
  return adminRequest(`/users/${userId}/status`, 'PATCH', { active })
}