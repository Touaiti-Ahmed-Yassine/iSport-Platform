
import { useEffect, useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { getUpcomingEvents, getSports } from '../services/eventService'
import './SearchMatches.css'

function formatDate(dateValue) {
  if (!dateValue) return 'Date non précisée'

  const dateString = String(dateValue).slice(0, 10)
  const date = new Date(`${dateString}T00:00:00`)

  if (Number.isNaN(date.getTime())) {
    return 'Date invalide'
  }

  return date.toLocaleDateString('fr-FR', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  })
}

function SearchMatches() {
  const [events, setEvents] = useState([])
  const [sports, setSports] = useState([])
  const [search, setSearch] = useState('')
  const [sportId, setSportId] = useState('')
  const [date, setDate] = useState('')
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [retryCount, setRetryCount] = useState(0)

  useEffect(() => {
    let active = true

    async function loadData() {
      setLoading(true)
      setError('')

      try {
        const [eventsData, sportsData] = await Promise.all([
          getUpcomingEvents(),
          getSports(),
        ])

        if (!active) return

        if (!Array.isArray(eventsData)) {
          throw new Error('Les données des matchs sont invalides.')
        }

        setEvents(eventsData.filter((event) => event && typeof event === 'object'))

        setSports(
          Array.isArray(sportsData)
            ? sportsData.filter((sport) => sport && typeof sport === 'object')
            : []
        )
      } catch (err) {
        if (active) {
          setError(
            err.message || 'Impossible de charger les matchs.'
          )
        }
      } finally {
        if (active) {
          setLoading(false)
        }
      }
    }

    loadData()

    return () => {
      active = false
    }
  }, [retryCount])

  const filteredEvents = useMemo(() => {
    const term = search.trim().toLowerCase()

    return events.filter((event) => {
      // Ne pas afficher les matchs annulés
      if (event.status === 'ANNULE') return false

      const title = String(event.titre || '').toLowerCase()
      const location = String(event.lieu || '').toLowerCase()
      const sportName = String(event.sport?.name || '').toLowerCase()

      const matchesSearch =
        !term ||
        title.includes(term) ||
        location.includes(term) ||
        sportName.includes(term)

      const matchesSport =
        !sportId || String(event.sport?.id) === sportId

      const eventDate = event.date
        ? String(event.date).slice(0, 10)
        : ''

      const matchesDate =
        !date || eventDate === date

      return matchesSearch && matchesSport && matchesDate
    })
  }, [events, search, sportId, date])

  function clearFilters() {
    setSearch('')
    setSportId('')
    setDate('')
  }

  function retryLoading() {
    setRetryCount((current) => current + 1)
  }

  const hasActiveFilters = Boolean(search || sportId || date)

  return (
    <section className="search-page">
      <header className="search-header">
        <div>
          <span className="search-eyebrow">ISPORT / EXPLORER</span>
          <h1>Rechercher un match</h1>
          <p>
            Trouvez une rencontre sportive et rejoignez d'autres joueurs.
          </p>
        </div>

        <span className="search-header-icon">🔎</span>
      </header>

      {/* Search filters */}
      <div className="search-filters">
        <div className="search-field search-main-field">
          <label htmlFor="match-search">Recherche</label>

          <input
            id="match-search"
            type="search"
            placeholder="Nom du match, sport ou lieu..."
            value={search}
            onChange={(event) => setSearch(event.target.value)}
          />
        </div>

        <div className="search-field">
          <label htmlFor="sport-filter">Sport</label>

          <select
            id="sport-filter"
            value={sportId}
            onChange={(event) => setSportId(event.target.value)}
          >
            <option value="">Tous les sports</option>

            {sports.map((sport) => (
              <option key={sport.id} value={sport.id}>
                {sport.name || 'Sport'}
              </option>
            ))}
          </select>
        </div>

        <div className="search-field">
          <label htmlFor="date-filter">Date</label>

          <input
            id="date-filter"
            type="date"
            value={date}
            onChange={(event) => setDate(event.target.value)}
          />
        </div>

        <button
          type="button"
          className="search-clear-btn"
          onClick={clearFilters}
          disabled={!hasActiveFilters}
        >
          Effacer
        </button>
      </div>

      {/* Results heading */}
      <div className="search-results-heading">
        <div>
          <h2>Matchs disponibles</h2>
          <p>
            {loading ? 'Chargement...' : `${filteredEvents.length} résultat(s)`}
          </p>
        </div>
      </div>

      {/* Loading */}
      {loading && (
        <p className="search-message">
          Chargement des matchs...
        </p>
      )}

      {/* Error */}
      {!loading && error && (
        <div className="search-empty">
          <span>⚠️</span>
          <h3>Impossible de charger les matchs</h3>
          <p>{error}</p>

          <button type="button" onClick={retryLoading}>
            Réessayer
          </button>
        </div>
      )}

      {/* Empty results */}
      {!loading && !error && filteredEvents.length === 0 && (
        <div className="search-empty">
          <span>🏟️</span>

          <h3>
            {hasActiveFilters
              ? 'Aucun match trouvé'
              : 'Aucun match disponible'}
          </h3>

          <p>
            {hasActiveFilters
              ? 'Essayez de modifier vos critères de recherche.'
              : 'Il n’y a actuellement aucun match à venir.'}
          </p>

          {hasActiveFilters && (
            <button type="button" onClick={clearFilters}>
              Effacer les filtres
            </button>
          )}
        </div>
      )}

      {/* Results */}
      {!loading && !error && filteredEvents.length > 0 && (
        <div className="search-results-grid">
          {filteredEvents.map((event) => (
            <article
              className="search-event-card"
              key={event.id}
            >
              <div className="search-event-top">
                <span className="search-sport-badge">
                  {event.sport?.name || 'Sport non précisé'}
                </span>

                <span className="search-event-status">
                  À venir
                </span>
              </div>

              <h3>
                {event.titre || 'Match sans titre'}
              </h3>

              <p className="search-event-location">
                📍 {event.lieu || 'Lieu non précisé'}
              </p>

              <div className="search-event-meta">
                <span>
                  📅 {formatDate(event.date)}
                </span>

                <span>
                  🕒 {event.heure?.slice(0, 5) || '--:--'}
                </span>
              </div>

              <div className="search-event-bottom">
                <span>
                  👥 {event.maxParticipants ?? '?'} joueurs max.
                </span>

                <Link to={`/events/${event.id}`}>
                  Voir le match →
                </Link>
              </div>
            </article>
          ))}
        </div>
      )}
    </section>
  )
}

export default SearchMatches
