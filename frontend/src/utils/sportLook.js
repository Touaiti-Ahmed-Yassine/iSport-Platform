// Icône et teinte d'un sport d'après son nom.
// Même table que Dashboard.jsx et EventDetails.jsx : ces pages peuvent l'importer
// pour supprimer leur copie locale (à faire avec leurs responsables).
const SPORT_ICONS = [
  ['foot', '⚽', 'lav'],
  ['basket', '🏀', 'cyan'],
  ['volley', '🏐', 'cyan'],
  ['frisbee', '🥏', 'lime'],
  ['ultimate', '🥏', 'lime'],
  ['tennis', '🎾', 'lime'],
]

export function sportLook(name = '') {
  const lower = name.toLowerCase()
  const found = SPORT_ICONS.find(([key]) => lower.includes(key))
  return found
    ? { icon: found[1], tone: found[2] }
    : { icon: '🏅', tone: 'cyan' }
}
