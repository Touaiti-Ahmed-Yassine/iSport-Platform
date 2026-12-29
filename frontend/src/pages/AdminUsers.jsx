import { useEffect, useMemo, useState } from 'react'
import {
getAllUsers,
updateUserRole,
updateUserStatus,
} from '../services/adminService'
import './AdminUsers.css'

function AdminUsers({ currentUser }) {
const [users, setUsers] = useState([])
const [search, setSearch] = useState('')
const [filter, setFilter] = useState('ALL')
const [loading, setLoading] = useState(true)
const [error, setError] = useState('')
const [success, setSuccess] = useState('')
const [updatingId, setUpdatingId] = useState(null)

async function loadUsers() {
try {
setError('')
const data = await getAllUsers()
setUsers(Array.isArray(data) ? data : [])
} catch (err) {
setError(err.message || 'Impossible de charger les utilisateurs.')
} finally {
setLoading(false)
}
}

useEffect(() => {
loadUsers()
}, [])

const filteredUsers = useMemo(() => {
const normalizedSearch = search.trim().toLowerCase()

return users.filter((user) => {
  const matchesSearch =
    !normalizedSearch ||
    user.login?.toLowerCase().includes(normalizedSearch) ||
    user.email?.toLowerCase().includes(normalizedSearch)

  const matchesFilter =
    filter === 'ALL' ||
    (filter === 'ADMIN' && user.role === 'ADMIN') ||
    (filter === 'USER' && user.role === 'USER') ||
    (filter === 'ACTIVE' && user.active) ||
    (filter === 'INACTIVE' && !user.active)

  return matchesSearch && matchesFilter
})

}, [users, search, filter])

async function handleRoleChange(user, role) {
if (user.id === currentUser?.id) {
setError('Vous ne pouvez pas modifier votre propre rôle.')
return
}

const confirmed = window.confirm(
  `Voulez-vous vraiment attribuer le rôle ${role} à ${user.login} ?`
)

if (!confirmed) return

try {
  setUpdatingId(user.id)
  setError('')
  setSuccess('')

  const updatedUser = await updateUserRole(user.id, role)

  setUsers((current) =>
    current.map((item) =>
      item.id === user.id ? updatedUser : item
    )
  )

  setSuccess(`Le rôle de ${user.login} a été modifié.`)
} catch (err) {
  setError(err.message || 'Impossible de modifier le rôle.')
} finally {
  setUpdatingId(null)
}

}

async function handleStatusChange(user) {
if (user.id === currentUser?.id) {
setError('Vous ne pouvez pas désactiver votre propre compte.')
return
}

const nextStatus = !user.active
const action = nextStatus ? 'activer' : 'désactiver'

const confirmed = window.confirm(
  `Voulez-vous vraiment ${action} le compte de ${user.login} ?`
)

if (!confirmed) return

try {
  setUpdatingId(user.id)
  setError('')
  setSuccess('')

  const updatedUser = await updateUserStatus(user.id, nextStatus)

  setUsers((current) =>
    current.map((item) =>
      item.id === user.id ? updatedUser : item
    )
  )

  setSuccess(
    `Le compte de ${user.login} a été ${nextStatus ? 'activé' : 'désactivé'}.`
  )
} catch (err) {
  setError(err.message || 'Impossible de modifier le statut.')
} finally {
  setUpdatingId(null)
}

}

return (
<section className="admin-users">
<div className="admin-users-header">
<div>
<p className="admin-eyebrow">ISPORT / ADMINISTRATION</p>
<h1>Utilisateurs</h1>
<p className="admin-users-subtitle">
Consultez et gérez les comptes de la plateforme.
</p>
</div>

    <button
      type="button"
      className="admin-refresh-button"
      onClick={loadUsers}
      disabled={loading}
    >
      ↻ Actualiser
    </button>
  </div>

  <div className="admin-users-summary">
    <div>
      <strong>{users.length}</strong>
      <span>Comptes au total</span>
    </div>
    <div>
      <strong>{users.filter((user) => user.active).length}</strong>
      <span>Comptes actifs</span>
    </div>
    <div>
      <strong>{users.filter((user) => user.role === 'ADMIN').length}</strong>
      <span>Administrateurs</span>
    </div>
  </div>

  {success && (
    <div className="admin-users-success" role="status">
      {success}
    </div>
  )}

  {error && (
    <div className="admin-users-error" role="alert">
      {error}
    </div>
  )}

  <div className="admin-users-toolbar">
    <input
      type="search"
      placeholder="Rechercher par nom ou email..."
      value={search}
      onChange={(event) => setSearch(event.target.value)}
      aria-label="Rechercher un utilisateur"
    />

    <select
      value={filter}
      onChange={(event) => setFilter(event.target.value)}
      aria-label="Filtrer les utilisateurs"
    >
      <option value="ALL">Tous les comptes</option>
      <option value="ADMIN">Administrateurs</option>
      <option value="USER">Utilisateurs</option>
      <option value="ACTIVE">Comptes actifs</option>
      <option value="INACTIVE">Comptes désactivés</option>
    </select>
  </div>

  {loading ? (
    <div className="admin-users-state">
      Chargement des utilisateurs...
    </div>
  ) : (
    <div className="admin-users-table-wrapper">
      <table className="admin-users-table">
        <thead>
          <tr>
            <th>Utilisateur</th>
            <th>Téléphone</th>
            <th>Ville</th>
            <th>Rôle</th>
            <th>Statut</th>
            <th>Actions</th>
          </tr>
        </thead>

        <tbody>
          {filteredUsers.map((user) => {
            const isCurrentUser = user.id === currentUser?.id
            const isUpdating = updatingId === user.id

            return (
              <tr key={user.id}>
                <td>
                  <div className="admin-user-identity">
                    <strong>{user.login}</strong>
                    <span>{user.email}</span>
                    {isCurrentUser && (
                      <small>Votre compte</small>
                    )}
                  </div>
                </td>

                <td>{user.telephone || '—'}</td>
                <td>{user.ville || '—'}</td>

                <td>
                  <span
                    className={`admin-role-badge ${
                      user.role === 'ADMIN'
                        ? 'admin-role-admin'
                        : 'admin-role-user'
                    }`}
                  >
                    {user.role}
                  </span>
                </td>

                <td>
                  <span
                    className={`admin-status-badge ${
                      user.active
                        ? 'admin-status-active'
                        : 'admin-status-inactive'
                    }`}
                  >
                    {user.active ? 'Actif' : 'Désactivé'}
                  </span>
                </td>

                <td>
                  <div className="admin-user-actions">
                    <select
                      value={user.role}
                      onChange={(event) =>
                        handleRoleChange(user, event.target.value)
                      }
                      disabled={isCurrentUser || isUpdating || !user.active}
                      aria-label={`Modifier le rôle de ${user.login}`}
                    >
                      <option value="USER">USER</option>
                      <option value="ADMIN">ADMIN</option>
                    </select>

                    <button
                      type="button"
                      className={
                        user.active
                          ? 'admin-deactivate-button'
                          : 'admin-activate-button'
                      }
                      onClick={() => handleStatusChange(user)}
                      disabled={isCurrentUser || isUpdating}
                    >
                      {isUpdating
                        ? '...'
                        : user.active
                          ? 'Désactiver'
                          : 'Activer'}
                    </button>
                  </div>
                </td>
              </tr>
            )
          })}

          {filteredUsers.length === 0 && (
            <tr>
              <td colSpan="6" className="admin-users-empty">
                Aucun utilisateur trouvé.
              </td>
            </tr>
          )}
        </tbody>
      </table>
    </div>
  )}

  <p className="admin-users-count">
    {filteredUsers.length} utilisateur(s) affiché(s)
  </p>
</section>

)
}

export default AdminUsers