
import { useEffect, useRef, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { createEvent, getSports } from '../services/eventService'
import './CreateEvent.css'

const EMPTY_FORM = {
  titre: '',
  sportId: '',
  date: '',
  heure: '',
  dureeMinutes: 90,
  lieu: '',
  maxParticipants: 10,
}

const DURATIONS = [
  { label: '1h', minutes: 60 },
  { label: '1h30', minutes: 90 },
  { label: '2h', minutes: 120 },
]

const SPORT_ICONS = [
  ['foot', '⚽'],
  ['basket', '🏀'],
  ['volley', '🏐'],
  ['frisbee', '🥏'],
  ['tennis', '🎾'],
]

function iconFor(name) {
  const lower = String(name || '').toLowerCase()
  const found = SPORT_ICONS.find(([key]) => lower.includes(key))

  return found ? found[1] : '🏅'
}

function todayLocal() {
  const now = new Date()
  const local = new Date(now.getTime() - now.getTimezoneOffset() * 60000)

  return local.toISOString().slice(0, 10)
}

function openPicker(ref) {
  try {
    ref.current?.showPicker()
  } catch {
    // Le champ reste utilisable si showPicker n'est pas disponible.
  }
}

function validate(form) {
  const errors = {}

  const title = String(form.titre || '').trim()
  const location = String(form.lieu || '').trim()
  const participants = Number(form.maxParticipants)
  const duration = Number(form.dureeMinutes)

  if (!title) {
    errors.titre = 'Le titre est obligatoire'
  } else if (title.length < 3) {
    errors.titre = 'Le titre doit contenir au moins 3 caractères'
  } else if (title.length > 100) {
    errors.titre = 'Le titre ne doit pas dépasser 100 caractères'
  }

  if (!form.sportId) {
    errors.sportId = 'Choisis un sport'
  }

  if (!location) {
    errors.lieu = 'Le lieu est obligatoire'
  }

  if (!form.date) {
    errors.date = 'La date est obligatoire'
  }

  if (!form.heure) {
    errors.heure = "L'heure est obligatoire"
  }

  if (form.date && form.heure) {
    const start = new Date(`${form.date}T${form.heure}`)

    if (Number.isNaN(start.getTime())) {
      errors.date = 'La date ou l’heure est invalide'
    } else if (start <= new Date()) {
      errors.date = "La date et l'heure doivent être dans le futur"
    }
  }

  if (!DURATIONS.some((item) => item.minutes === duration)) {
    errors.dureeMinutes = 'Choisis une durée valide'
  }

  if (!Number.isInteger(participants) || participants < 1 || participants > 100) {
    errors.maxParticipants = 'Le nombre de joueurs doit être compris entre 1 et 100'
  }

  return errors
}

function CreateEvent() {
  const navigate = useNavigate()

  const [form, setForm] = useState(EMPTY_FORM)
  const [errors, setErrors] = useState({})
  const [sports, setSports] = useState([])
  const [loadingSports, setLoadingSports] = useState(true)
  const [submitError, setSubmitError] = useState('')
  const [submitting, setSubmitting] = useState(false)

  const dateRef = useRef(null)
  const timeRef = useRef(null)

  useEffect(() => {
    let ignore = false

    async function loadSports() {
      setLoadingSports(true)
      setSubmitError('')

      try {
        const data = await getSports()

        if (!ignore) {
          if (Array.isArray(data)) {
            setSports(data)
          } else {
            setSports([])
            setSubmitError('La liste des sports reçue est invalide.')
          }
        }
      } catch (err) {
        if (!ignore) {
          setSports([])
          setSubmitError(
            err.message || 'Impossible de charger la liste des sports.'
          )
        }
      } finally {
        if (!ignore) {
          setLoadingSports(false)
        }
      }
    }

    loadSports()

    return () => {
      ignore = true
    }
  }, [])

  function clearFieldError(name) {
    setErrors((current) => {
      const next = { ...current }
      delete next[name]
      return next
    })
  }

  function handleChange(event) {
    const { name, value } = event.target

    setForm((current) => ({
      ...current,
      [name]: value,
    }))

    clearFieldError(name)

    // La date et l'heure doivent être validées ensemble.
    if (name === 'date' || name === 'heure') {
      setErrors((current) => {
        const next = { ...current }
        delete next.date
        delete next.heure
        return next
      })
    }

    setSubmitError('')
  }

  function selectSport(id) {
    setForm((current) => ({
      ...current,
      sportId: String(id),
    }))

    clearFieldError('sportId')
    setSubmitError('')
  }

  function selectDuration(minutes) {
    setForm((current) => ({
      ...current,
      dureeMinutes: minutes,
    }))

    clearFieldError('dureeMinutes')
    setSubmitError('')
  }

  function changePlayers(delta) {
    setForm((current) => ({
      ...current,
      maxParticipants: Math.min(
        100,
        Math.max(1, Number(current.maxParticipants) + delta)
      ),
    }))

    clearFieldError('maxParticipants')
    setSubmitError('')
  }

  function handleCancel() {
    if (submitting) return

    setForm(EMPTY_FORM)
    setErrors({})
    setSubmitError('')
  }

  async function handleSubmit(event) {
    event.preventDefault()

    if (submitting) return

    setSubmitError('')

    const foundErrors = validate(form)
    setErrors(foundErrors)

    if (Object.keys(foundErrors).length > 0) {
      return
    }

    if (loadingSports || sports.length === 0) {
      setSubmitError(
        'Aucun sport disponible. Impossible de créer le match pour le moment.'
      )
      return
    }

    const selectedSport = sports.find(
      (sport) => String(sport.id) === String(form.sportId)
    )

    if (!selectedSport) {
      setErrors((current) => ({
        ...current,
        sportId: 'Le sport sélectionné est invalide',
      }))
      return
    }

    try {
      setSubmitting(true)

      await createEvent({
        titre: form.titre.trim(),
        sport: {
          id: Number(form.sportId),
        },
        date: form.date,
        heure: form.heure,
        dureeMinutes: Number(form.dureeMinutes),
        lieu: form.lieu.trim(),
        maxParticipants: Number(form.maxParticipants),
      })

      navigate('/tableau-de-bord', {
        state: { created: true },
      })
    } catch (err) {
      setSubmitError(
        err.message || 'Une erreur est survenue lors de la création du match.'
      )
    } finally {
      setSubmitting(false)
    }
  }

  return (
    <section className="create-match">
      <header className="cm-header">
        <h2>Créer un match</h2>
        <p>
          Remplissez les détails pour trouver des partenaires de jeu dans votre
          ville et planifier une session sans friction.
        </p>
      </header>

      <form onSubmit={handleSubmit} noValidate>
        {/* 1. Titre */}
        <div className="cm-section">
          <h3 className="cm-label">
            <span className="cm-step">1</span>
            TITRE DU MATCH
          </h3>

          <div className="cm-field">
            <input
              name="titre"
              type="text"
              placeholder="Ex : Pickup Game du samedi"
              value={form.titre}
              onChange={handleChange}
              maxLength={100}
              disabled={submitting}
            />
          </div>

          {errors.titre && (
            <p className="cm-error">{errors.titre}</p>
          )}
        </div>

        {/* 2. Sport */}
        <div className="cm-section">
          <h3 className="cm-label">
            <span className="cm-step">2</span>
            CHOISIR LE SPORT
            <span className="cm-hint">Sélection unique</span>
          </h3>

          {loadingSports && (
            <p className="cm-muted">Chargement des sports...</p>
          )}

          {!loadingSports && sports.length === 0 && (
            <p className="cm-error">
              Aucun sport disponible pour le moment.
            </p>
          )}

          <div className="cm-sports">
            {sports.map((sport) => (
              <button
                type="button"
                key={sport.id}
                className={
                  String(sport.id) === form.sportId
                    ? 'cm-sport cm-sport-active'
                    : 'cm-sport'
                }
                onClick={() => selectSport(sport.id)}
                disabled={submitting}
              >
                <span className="cm-sport-icon">
                  {iconFor(sport.name)}
                </span>

                <span className="cm-sport-name">
                  {sport.name || 'Sport'}
                </span>
              </button>
            ))}
          </div>

          {errors.sportId && (
            <p className="cm-error">{errors.sportId}</p>
          )}
        </div>

        {/* 3. Location */}
        <div className="cm-section">
          <h3 className="cm-label">
            <span className="cm-step">3</span>
            LIEU &amp; TERRAIN
          </h3>

          <div className="cm-field">
            <span className="cm-field-pin">📍</span>

            <input
              name="lieu"
              type="text"
              placeholder="Ex : Wilcox Park - Court #2"
              value={form.lieu}
              onChange={handleChange}
              disabled={submitting}
            />
          </div>

          {errors.lieu && (
            <p className="cm-error">{errors.lieu}</p>
          )}
        </div>

        {/* 4. Date and time */}
        <div className="cm-section">
          <h3 className="cm-label">
            <span className="cm-step">4</span>
            DATE &amp; HORAIRES
          </h3>

          <div className="cm-row">
            <div>
              <label className="cm-sublabel" htmlFor="date">
                Date de la rencontre
              </label>

              <div
                className="cm-field cm-field-click"
                onClick={() => openPicker(dateRef)}
              >
                <span className="cm-field-pin">📅</span>

                <input
                  id="date"
                  ref={dateRef}
                  name="date"
                  type="date"
                  min={todayLocal()}
                  value={form.date}
                  onChange={handleChange}
                  disabled={submitting}
                />
              </div>

              {errors.date && (
                <p className="cm-error">{errors.date}</p>
              )}
            </div>

            <div>
              <label className="cm-sublabel" htmlFor="heure">
                Coup d'envoi
              </label>

              <div
                className="cm-field cm-field-click"
                onClick={() => openPicker(timeRef)}
              >
                <span className="cm-field-pin">🕒</span>

                <input
                  id="heure"
                  ref={timeRef}
                  name="heure"
                  type="time"
                  value={form.heure}
                  onChange={handleChange}
                  disabled={submitting}
                />
              </div>

              {errors.heure && (
                <p className="cm-error">{errors.heure}</p>
              )}
            </div>

            <div>
              <span className="cm-sublabel">Durée estimée</span>

              <div className="cm-durations">
                {DURATIONS.map((duration) => (
                  <button
                    type="button"
                    key={duration.minutes}
                    className={
                      Number(form.dureeMinutes) === duration.minutes
                        ? 'cm-duration cm-duration-active'
                        : 'cm-duration'
                    }
                    onClick={() => selectDuration(duration.minutes)}
                    disabled={submitting}
                  >
                    {duration.label}
                  </button>
                ))}
              </div>

              {errors.dureeMinutes && (
                <p className="cm-error">{errors.dureeMinutes}</p>
              )}
            </div>
          </div>
        </div>

        {/* 5. Participants */}
        <div className="cm-section">
          <h3 className="cm-label">
            <span className="cm-step">5</span>
            JOUEURS
          </h3>

          <div className="cm-players">
            <div>
              <strong>Jauge totale de joueurs</strong>
              <p className="cm-muted">
                Nombre maximum de participants
              </p>
            </div>

            <div className="cm-counter">
              <button
                type="button"
                onClick={() => changePlayers(-1)}
                disabled={submitting || Number(form.maxParticipants) <= 1}
                aria-label="Diminuer le nombre de joueurs"
              >
                −
              </button>

              <span>{form.maxParticipants}</span>

              <button
                type="button"
                onClick={() => changePlayers(1)}
                disabled={submitting || Number(form.maxParticipants) >= 100}
                aria-label="Augmenter le nombre de joueurs"
              >
                +
              </button>
            </div>
          </div>

          {errors.maxParticipants && (
            <p className="cm-error">{errors.maxParticipants}</p>
          )}
        </div>

        {/* General error */}
        {submitError && (
          <p className="cm-error">{submitError}</p>
        )}

        {/* Footer */}
        <div className="cm-footer">
          <button
            type="button"
            className="cm-cancel"
            onClick={handleCancel}
            disabled={submitting}
          >
            Annuler
          </button>

          <button
            type="submit"
            className="cm-submit"
            disabled={submitting || loadingSports || sports.length === 0}
          >
            {submitting ? 'Publication...' : 'Publier le match'}
          </button>
        </div>
      </form>
    </section>
  )
}

export default CreateEvent
