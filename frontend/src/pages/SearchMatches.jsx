
import { useEffect, useMemo, useState } from 'react'
import { Link } from 'react-router-dom'
import { getUpcomingEvents, getSports } from '../services/eventService'
import './SearchMatches.css'

function SearchMatches() {
  const [events, setEvents] = useState([])
  const [sports, setSports] = useState([])
  const [search, setSearch] = useState('')
  const [sportId, setSportId] = useState('')
  const [date, setDate] = useState('')
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')

  useEffect(() => {
    let active = true

    async function loadData() {
      try {
        setLoading(true)
        setError('')

        const [eventsData, sportsData] = await Promise.all([
          getUpcomingEvents(),
          getSports(),
        ])

        if (active) {
          setEvents(Array.isArray(eventsData) ? eventsData : [])
          setSports(Array.isArray(sportsData) ? sportsData : [])
        }
      } catch (err) {
        if (active) setError(err.message || 'Impossible de charger les matchs.')
      } finally {
        if (active) setLoading(false)
      }
    }

    loadData()

    return () => {
      active = false
    }
  }, [])

  const filteredEvents = useMemo(() => {
    const term = search.trim().toLowerCase()

    return events.filter((event) => {
      const matchesSearch =
        !term ||
        event.titre?.toLowerCase().includes(term) ||
        event.lieu?.toLowerCase().includes(term)

      const matchesSport =
        !sportId || String(event.sport?.id) === sportId

      const matchesDate =
        !date || event.date?.slice(0, 10) === date

      return matchesSearch && matchesSport && matchesDate
    })
  }, [events, search, sportId, date])

  function clearFilters() {
    setSearch('')
    setSportId('')
    setDate('')
  }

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

      <div className="search-filters">
        <div className="search-field search-main-field">
          <label htmlFor="match-search">Recherche</label>
          <input
            id="match-search"
            type="search"
            placeholder="Nom du match ou lieu..."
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
                {sport.name}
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
        >
          Effacer
        </button>
      </div>

      <div className="search-results-heading">
        <div>
          <h2>Matchs disponibles</h2>
          <p>
            {filteredEvents.length} résultat(s)
          </p>
        </div>
      </div>

      {loading && <p className="search-message">Chargement des matchs...</p>}

      {error && <p className="search-error">{error}</p>}

      {!loading && !error && filteredEvents.length === 0 && (
        <div className="search-empty">
          <span>🏟️</span>
          <h3>Aucun match trouvé</h3>
          <p>Essayez de modifier vos critères de recherche.</p>
          <button type="button" onClick={clearFilters}>
            Effacer les filtres
          </button>
        </div>
      )}

      {!loading && !error && filteredEvents.length > 0 && (
        <div className="search-results-grid">
          {filteredEvents.map((event) => (
            <article className="search-event-card" key={event.id}>
              <div className="search-event-top">
                <span className="search-sport-badge">
                  {event.sport?.name || 'Sport'}
                </span>
                <span className="search-event-status">
                  {event.status === 'ANNULE' ? 'Annulé' : 'À venir'}
                </span>
              </div>

              <h3>{event.titre}</h3>

              <p className="search-event-location">
                📍 {event.lieu || 'Lieu non précisé'}
              </p>

              <div className="search-event-meta">
                <span>📅 {event.date}</span>
                <span>🕒 {event.heure?.slice(0, 5) || '--:--'}</span>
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
