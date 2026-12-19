
import { useCallback, useEffect, useState } from 'react'
import './Sports.css'

const API_URL = 'http://localhost:8080/api/sports'

function getErrorMessage(error, fallback) {
  return error instanceof Error && error.message
    ? error.message
    : fallback
}

async function getResponseError(response, fallback) {
  try {
    const data = await response.json()

    return data?.message || data?.error || fallback
  } catch {
    return fallback
  }
}

function Sports() {
  const [sports, setSports] = useState([])
  const [name, setName] = useState('')
  const [editingId, setEditingId] = useState(null)

  const [loading, setLoading] = useState(true)
  const [saving, setSaving] = useState(false)
  const [deletingId, setDeletingId] = useState(null)

  const [error, setError] = useState('')
  const [success, setSuccess] = useState('')

  // Load sports
  const fetchSports = useCallback(async (showLoading = true) => {
    if (showLoading) {
      setLoading(true)
    }

    setError('')

    try {
      const response = await fetch(API_URL)

      if (!response.ok) {
        throw new Error(
          await getResponseError(
            response,
            'Impossible de charger les sports.'
          )
        )
      }

      const data = await response.json()

      if (!Array.isArray(data)) {
        throw new Error('Les données reçues sont invalides.')
      }

      const validSports = data.filter(
        (sport) =>
          sport &&
          sport.id !== null &&
          sport.id !== undefined &&
          typeof sport.name === 'string'
      )

      setSports(validSports)
      return true
    } catch (err) {
      setError(
        getErrorMessage(
          err,
          'Une erreur est survenue lors du chargement des sports.'
        )
      )

      return false
    } finally {
      if (showLoading) {
        setLoading(false)
      }
    }
  }, [])

  useEffect(() => {
    fetchSports()

  }, [fetchSports])

  // Add or update a sport
  async function handleSubmit(event) {
    event.preventDefault()

    if (saving || deletingId !== null) return

    const cleanName = name.trim()

    setError('')
    setSuccess('')

    if (cleanName.length < 2) {
      setError('Le nom du sport doit contenir au moins 2 caractères.')
      return
    }

    if (cleanName.length > 50) {
      setError('Le nom du sport ne peut pas dépasser 50 caractères.')
      return
    }

    const duplicate = sports.some(
      (sport) =>
        sport.name.trim().toLowerCase() === cleanName.toLowerCase() &&
        String(sport.id) !== String(editingId)
    )

    if (duplicate) {
      setError('Ce sport existe déjà.')
      return
    }

    const wasEditing = editingId !== null

    if (wasEditing && !String(editingId).trim()) {
      setError('Identifiant du sport invalide.')
      return
    }

    try {
      setSaving(true)

      const url = wasEditing
        ? `${API_URL}/${encodeURIComponent(editingId)}`
        : API_URL

      const response = await fetch(url, {
        method: wasEditing ? 'PUT' : 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          name: cleanName,
        }),
      })

      if (!response.ok) {
        throw new Error(
          await getResponseError(
            response,
            wasEditing
              ? 'Impossible de modifier ce sport.'
              : 'Impossible d’ajouter ce sport.'
          )
        )
      }

      setName('')
      setEditingId(null)

      const refreshed = await fetchSports(false)

      if (refreshed) {
        setSuccess(
          wasEditing
            ? 'Sport modifié avec succès.'
            : 'Sport ajouté avec succès.'
        )
      } else {
        setSuccess(
          wasEditing
            ? 'Sport modifié, mais la liste n’a pas pu être actualisée.'
            : 'Sport ajouté, mais la liste n’a pas pu être actualisée.'
        )
      }
    } catch (err) {
      setError(
        getErrorMessage(
          err,
          'Une erreur est survenue lors de l’enregistrement.'
        )
      )
    } finally {
      setSaving(false)
    }
  }

  // Select a sport for editing
  function handleEdit(sport) {
    if (saving || deletingId !== null || !sport) return

    setName(sport.name || '')
    setEditingId(sport.id)
    setError('')
    setSuccess('')

    window.scrollTo({
      top: 0,
      behavior: 'smooth',
    })
  }

  // Delete a sport
  async function handleDelete(id) {
    if (saving || deletingId !== null || id === null || id === undefined) {
      return
    }

    const confirmed = window.confirm(
      'Voulez-vous vraiment supprimer ce sport ?'
    )

    if (!confirmed) return

    setDeletingId(id)
    setError('')
    setSuccess('')

    try {
      const response = await fetch(
        `${API_URL}/${encodeURIComponent(id)}`,
        {
          method: 'DELETE',
        }
      )

      if (!response.ok) {
        throw new Error(
          await getResponseError(
            response,
            'Impossible de supprimer ce sport.'
          )
        )
      }

      if (String(editingId) === String(id)) {
        setEditingId(null)
        setName('')
      }

      const refreshed = await fetchSports(false)

      if (refreshed) {
        setSuccess('Sport supprimé avec succès.')
      } else {
        setSuccess(
          'Sport supprimé, mais la liste n’a pas pu être actualisée.'
        )
      }
    } catch (err) {
      setError(
        getErrorMessage(
          err,
          'Une erreur est survenue lors de la suppression.'
        )
      )
    } finally {
      setDeletingId(null)
    }
  }

  // Cancel editing
  function handleCancel() {
    if (saving) return

    setName('')
    setEditingId(null)
    setError('')
    setSuccess('')
  }

  // Clear messages when changing the name
  function handleNameChange(event) {
    setName(event.target.value)

    if (error) setError('')
    if (success) setSuccess('')
  }

  return (
    <div className="sports-page">

      {/* Page header */}
      <header className="sports-header">
        <h1>iSport</h1>
        <p>Plateforme de gestion sportive</p>
      </header>

      {/* Add / Edit form */}
      <section className="sports-panel">

        <h2>
          {editingId !== null
            ? 'Modifier un sport'
            : 'Ajouter un sport'}
        </h2>

        <form onSubmit={handleSubmit}>
          <input
            type="text"
            placeholder="Nom du sport..."
            value={name}
            onChange={handleNameChange}
            minLength={2}
            maxLength={50}
            autoComplete="off"
            aria-label="Nom du sport"
            required
            disabled={saving || deletingId !== null}
          />

          <button
            type="submit"
            disabled={
              saving ||
              deletingId !== null ||
              name.trim().length < 2
            }
          >
            {saving
              ? 'Enregistrement...'
              : editingId !== null
                ? 'Enregistrer les modifications'
                : 'Ajouter le sport'}
          </button>

          {editingId !== null && (
            <button
              type="button"
              onClick={handleCancel}
              disabled={saving}
            >
              Annuler
            </button>
          )}
        </form>

        {error && (
          <p className="error" role="alert">
            {error}
          </p>
        )}

        {success && (
          <p className="success-message" role="status">
            {success}
          </p>
        )}

      </section>

      {/* Sports list */}
      <section className="sports-panel">

        <h2>
          Sports disponibles ({sports.length})
        </h2>

        {loading && (
          <p role="status">
            Chargement des sports...
          </p>
        )}

        {!loading && error && sports.length === 0 && (
          <div>
            <p>Aucune donnée disponible.</p>

            <button
              type="button"
              onClick={() => fetchSports()}
            >
              Réessayer
            </button>
          </div>
        )}

        {!loading && sports.length === 0 && !error && (
          <p>
            Aucun sport disponible pour le moment.
          </p>
        )}

        {!loading && sports.length > 0 && (
          <div className="sports-list">

            {sports.map((sport) => (
              <article
                className="sport-item"
                key={sport.id}
              >
                <span>{sport.name}</span>

                <div className="actions">

                  <button
                    type="button"
                    onClick={() => handleEdit(sport)}
                    disabled={saving || deletingId !== null}
                  >
                    Modifier
                  </button>

                  <button
                    type="button"
                    className="delete-button"
                    onClick={() => handleDelete(sport.id)}
                    disabled={deletingId !== null || saving}
                  >
                    {deletingId === sport.id
                      ? 'Suppression...'
                      : 'Supprimer'}
                  </button>

                </div>
              </article>
            ))}

          </div>
        )}

        {!loading && sports.length > 0 && (
          <button
            type="button"
            onClick={() => fetchSports()}
            disabled={saving || deletingId !== null}
          >
            Actualiser la liste
          </button>
        )}

      </section>

    </div>
  )
}

export default Sports
