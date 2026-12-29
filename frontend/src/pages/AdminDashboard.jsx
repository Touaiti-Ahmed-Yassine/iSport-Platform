import { useEffect, useState } from 'react'
import { Link } from 'react-router-dom'
import { getAdminDashboard } from '../services/adminService'
import './AdminDashboard.css'

const STATISTICS = [
  {
    key: 'totalUsers',
    label: 'Utilisateurs',
    icon: '👥',
    tone: 'cyan',
  },
  {
    key: 'totalAdmins',
    label: 'Administrateurs',
    icon: '🛡️',
    tone: 'lav',
  },
  {
    key: 'totalEvents',
    label: 'Total des matchs',
    icon: '🏆',
    tone: 'lime',
  },
  {
    key: 'upcomingEvents',
    label: 'Matchs à venir',
    icon: '📅',
    tone: 'cyan',
  },
  {
    key: 'completedEvents',
    label: 'Matchs terminés',
    icon: '✅',
    tone: 'lime',
  },
  {
    key: 'cancelledEvents',
    label: 'Matchs annulés',
    icon: '✖️',
    tone: 'lav',
  },
]

function AdminDashboard() {
  const [statistics, setStatistics] = useState(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')

  async function loadStatistics() {
    try {
      setError('')
      const data = await getAdminDashboard()
      setStatistics(data)
    } catch (err) {
      setError(err.message || 'Impossible de charger les statistiques.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    loadStatistics()
  }, [])

  return (
    <section className="admin-dashboard">
      <div className="admin-header">
        <div>
          <p className="admin-eyebrow">ISPORT / ADMINISTRATION</p>
          <h1>Administration</h1>
          <p className="admin-subtitle">
            Gérez la plateforme et consultez ses statistiques.
          </p>
        </div>

        <Link to="/admin/users" className="admin-primary">
          👥 Gérer les utilisateurs
        </Link>
      </div>

      {loading ? (
        <div className="admin-state">
          Chargement des statistiques...
        </div>
      ) : error ? (
        <div className="admin-state admin-error">
          <p>{error}</p>
          <button onClick={loadStatistics} className="admin-retry">
            Réessayer
          </button>
        </div>
      ) : (
        <>
          <div className="admin-section-heading">
            <h2>Vue d'ensemble</h2>
            <span>STATISTIQUES GLOBALES</span>
          </div>

          <div className="admin-statistics-grid">
            {STATISTICS.map((stat) => (
              <article className="admin-stat-card" key={stat.key}>
                <div className={`admin-stat-icon admin-tone-${stat.tone}`}>
                  {stat.icon}
                </div>

                <div className="admin-stat-content">
                  <span>{stat.label}</span>
                  <strong>
                    {statistics?.[stat.key] ?? 0}
                  </strong>
                </div>
              </article>
            ))}
          </div>

          <div className="admin-management-card">
            <div>
              <h2>Gestion des utilisateurs</h2>
              <p>
                Consultez les comptes, gérez les rôles et contrôlez
                leur statut sur la plateforme.
              </p>
            </div>

            <Link to="/admin/users" className="admin-secondary">
              Ouvrir la gestion →
            </Link>
          </div>
        </>
      )}
    </section>
  )
}

export default AdminDashboard