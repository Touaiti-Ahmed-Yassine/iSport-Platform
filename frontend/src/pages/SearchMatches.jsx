import { useEffect, useRef, useState } from 'react'
import { Link } from 'react-router-dom'
import { getSports, searchEvents } from '../services/eventService'
import { sportLook } from '../utils/sportLook'
import './SearchMatches.css'

// US-18 : taille de page par défaut (doit rester ≤ 50, limite du backend).
const PAGE_SIZE = 10

const EMPTY_FILTERS = {
  sportId: '',
  dateFrom: '',
  dateTo: '',
  lieu: '',
}

function todayLocal() {
  const now = new Date()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  return `${now.getFullYear()}-${month}-${day}`
}

// "2026-12-20" → Date locale (évite le décalage UTC de new Date("2026-12-20")).
function parseLocalDate(value) {
  const [year, month, day] = value.split('-').map(Number)
  return new Date(year, month - 1, day)
}

function formatDay(dateString) {
  return parseLocalDate(dateString).toLocaleDateString('fr-FR', {
    weekday: 'short',
    day: 'numeric',
    month: 'long',
  })
}

function formatTime(heure) {
  return heure ? heure.slice(0, 5) : ''
}

function formatDuration(minutes) {
  if (!minutes) return ''
  const hours = Math.floor(minutes / 60)
  const rest = minutes % 60
  if (hours === 0) return `${rest} min`
  return rest === 0 ? `${hours}h` : `${hours}h${String(rest).padStart(2, '0')}`
}

function validateFilters(filters) {
  if (filters.dateFrom && filters.dateTo && filters.dateFrom > filters.dateTo) {
    return 'La date de début doit être antérieure ou égale à la date de fin.'
  }
  if (filters.lieu.trim().length > 100) {
    return 'Le lieu recherché ne doit pas dépasser 100 caractères.'
  }
  return ''
}

function hasActiveFilters(filters) {
  return Boolean(filters.sportId || filters.dateFrom || filters.dateTo || filters.lieu.trim())
}

function SearchMatches() {
  const [sports, setSports] = useState([])

  // Brouillon du formulaire, et filtres réellement appliqués à la recherche.
  // Changer de page réutilise `applied` : les filtres sont conservés (US-18).
  const [form, setForm] = useState(EMPTY_FILTERS)
  const [applied, setApplied] = useState(EMPTY_FILTERS)
  const [page, setPage] = useState(0)
  const [reloadKey, setReloadKey] = useState(0)

  const [result, setResult] = useState(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState('')
  const [formError, setFormError] = useState('')

  const resultsRef = useRef(null)

  useEffect(() => {
    let ignore = false

    getSports()
      .then((data) => {
        if (!ignore) setSports(data)
      })
      .catch(() => {
        // Le filtre sport reste vide ; la recherche fonctionne quand même.
      })

    return () => {
      ignore = true
    }
  }, [])

  useEffect(() => {
    let ignore = false

    async function runSearch() {
      setLoading(true)
      setError('')

      try {
        const data = await searchEvents({ ...applied, page, size: PAGE_SIZE })
        if (ignore) return

        // Page devenue vide (ex. événements supprimés entre-temps) : revenir à la dernière page.
        if (data.content.length === 0 && data.totalPages > 0 && page >= data.totalPages) {
          setPage(data.totalPages - 1)
          return
        }

        setResult(data)
      } catch (err) {
        if (!ignore) setError(err.message)
      } finally {
        if (!ignore) setLoading(false)
      }
    }

    runSearch()

    return () => {
      ignore = true
    }
  }, [applied, page, reloadKey])

  function handleChange(event) {
    const { name, value } = event.target
    setForm((current) => ({ ...current, [name]: value }))
  }

  function handleSubmit(event) {
    event.preventDefault()

    const message = validateFilters(form)
    setFormError(message)
    if (message) return

    // Nouveau filtre : retour à la première page.
    setApplied({ ...form, lieu: form.lieu.trim() })
    setPage(0)
    setReloadKey((key) => key + 1)
  }

  function handleReset() {
    setForm(EMPTY_FILTERS)
    setFormError('')
    setApplied(EMPTY_FILTERS)
    setPage(0)
    setReloadKey((key) => key + 1)
  }

  function goToPage(nextPage) {
    setPage(nextPage)
    resultsRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' })
  }

  const sportName = (id) => sports.find((sport) => String(sport.id) === String(id))?.name

  const chips = []
  if (applied.sportId) chips.push(sportName(applied.sportId) || 'Sport choisi')
  if (applied.dateFrom && applied.dateFrom === applied.dateTo) {
    chips.push(`Le ${formatDay(applied.dateFrom)}`)
  } else {
    if (applied.dateFrom) chips.push(`À partir du ${formatDay(applied.dateFrom)}`)
    if (applied.dateTo) chips.push(`Jusqu'au ${formatDay(applied.dateTo)}`)
  }
  if (applied.lieu) chips.push(`Lieu : « ${applied.lieu} »`)

  const events = result?.content ?? []
  const total = result?.totalElements ?? 0
  const filtersActive = hasActiveFilters(applied)

  return (
    <section className="search-page">
      <header className="sm-header">
        <h1>Rechercher des matchs</h1>
        <p>Trouvez un match à venir par sport, par date ou par lieu.</p>
      </header>

      <form className="sm-filters" onSubmit={handleSubmit} noValidate>
        <div className="sm-field">
          <label htmlFor="sm-sport">Sport</label>
          <select id="sm-sport" name="sportId" value={form.sportId} onChange={handleChange}>
            <option value="">Tous les sports</option>
            {sports.map((sport) => (
              <option key={sport.id} value={sport.id}>
                {sport.name}
              </option>
            ))}
          </select>
        </div>

        <div className="sm-field">
          <label htmlFor="sm-date-from">Du</label>
          <input
            id="sm-date-from"
            name="dateFrom"
            type="date"
            min={todayLocal()}
            value={form.dateFrom}
            onChange={handleChange}
          />
        </div>

        <div className="sm-field">
          <label htmlFor="sm-date-to">Au</label>
          <input
            id="sm-date-to"
            name="dateTo"
            type="date"
            min={form.dateFrom || todayLocal()}
            value={form.dateTo}
            onChange={handleChange}
          />
        </div>

        <div className="sm-field sm-field-wide">
          <label htmlFor="sm-lieu">Lieu</label>
          <input
            id="sm-lieu"
            name="lieu"
            type="search"
            maxLength={100}
            placeholder="Ex : Menzah, Parc du Belvédère, Radès…"
            value={form.lieu}
            onChange={handleChange}
          />
        </div>

        <div className="sm-actions">
          <button type="submit" className="sm-btn sm-btn-primary" disabled={loading}>
            Rechercher
          </button>
          <button type="button" className="sm-btn sm-btn-ghost" onClick={handleReset}>
            Réinitialiser
          </button>
        </div>

        <p className="sm-hint">Pour une date précise, choisissez la même date dans « Du » et « Au ».</p>
        {formError && <p className="sm-form-error" role="alert">{formError}</p>}
      </form>

      <div className="sm-summary" ref={resultsRef}>
        <p className="sm-count" aria-live="polite">
          {loading && !result
            ? 'Recherche en cours…'
            : `${total} match${total > 1 ? 's' : ''} trouvé${total > 1 ? 's' : ''}`}
        </p>
        {chips.length > 0 && (
          <ul className="sm-chips">
            {chips.map((chip) => (
              <li key={chip}>{chip}</li>
            ))}
          </ul>
        )}
      </div>

      {error && (
        <div className="sm-state sm-state-error" role="alert">
          <p>{error}</p>
          <button type="button" className="sm-btn sm-btn-primary" onClick={() => setReloadKey((key) => key + 1)}>
            Réessayer
          </button>
        </div>
      )}

      {!error && loading && !result && <div className="sm-state">Chargement des matchs…</div>}

      {!error && result && events.length === 0 && !loading && (
        <div className="sm-state">
          <p className="sm-state-title">Aucun match ne correspond à votre recherche.</p>
          {filtersActive ? (
            <>
              <p>Essayez un autre sport, d'autres dates ou un lieu plus général.</p>
              <button type="button" className="sm-btn sm-btn-ghost" onClick={handleReset}>
                Réinitialiser les filtres
              </button>
            </>
          ) : (
            <Link to="/creer-match" className="sm-btn sm-btn-primary">
              Organiser un match
            </Link>
          )}
        </div>
      )}

      {!error && events.length > 0 && (
        <ul className={loading ? 'sm-list sm-list-loading' : 'sm-list'} aria-busy={loading}>
          {events.map((event) => {
            const look = sportLook(event.sport?.name)

            return (
              <li className="sm-item" key={event.id}>
                <span className={`sm-icon sm-tone-${look.tone}`} aria-hidden="true">
                  {look.icon}
                </span>

                <div className="sm-info">
                  <div className="sm-item-title">
                    <Link to={`/events/${event.id}`}>{event.titre}</Link>
                    <span className="sm-badge">{event.sport?.name}</span>
                  </div>
                  <p className="sm-meta">
                    <span>📍 {event.lieu}</span>
                    <span>
                      🗓 {formatDay(event.date)} à {formatTime(event.heure)}
                      {event.dureeMinutes ? ` · ${formatDuration(event.dureeMinutes)}` : ''}
                    </span>
                  </p>
                  {event.creator?.login && <p className="sm-organizer">Organisé par {event.creator.login}</p>}
                </div>

                <div className="sm-side">
                  <strong>{event.maxParticipants} joueurs max</strong>
                  <Link to={`/events/${event.id}`} className="sm-details">
                    Voir détails →
                  </Link>
                </div>
              </li>
            )
          })}
        </ul>
      )}

      {!error && result && result.totalPages > 1 && (
        <nav className="sm-pagination" aria-label="Pagination des résultats">
          <button
            type="button"
            className="sm-btn sm-btn-ghost"
            onClick={() => goToPage(page - 1)}
            disabled={result.first || loading}
          >
            ← Précédent
          </button>
          <span>
            Page <strong>{result.page + 1}</strong> sur {result.totalPages}
          </span>
          <button
            type="button"
            className="sm-btn sm-btn-ghost"
            onClick={() => goToPage(page + 1)}
            disabled={result.last || loading}
          >
            Suivant →
          </button>
        </nav>
      )}
    </section>
  )
}

export default SearchMatches
