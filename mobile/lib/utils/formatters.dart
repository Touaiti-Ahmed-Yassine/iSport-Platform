/// Formats de date en français sans dépendance (le paquet intl n'est pas requis).
const _jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];
const _mois = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre',
];

/// "sam. 20 décembre"
String formatDay(DateTime date) => '${_jours[date.weekday - 1]} ${date.day} ${_mois[date.month - 1]}';

/// "20/12/2026"
String formatShort(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

/// "18:30:00" → "18:30"
String formatTime(String heure) => heure.length >= 5 ? heure.substring(0, 5) : heure;

/// 90 → "1h30"
String formatDuration(int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest min';
  return rest == 0 ? '${hours}h' : '${hours}h${rest.toString().padLeft(2, '0')}';
}

/// Même correspondance sport → emoji que le web (utils/sportLook.js).
String sportIcon(String? name) {
  final lower = (name ?? '').toLowerCase();
  if (lower.contains('foot')) return '⚽';
  if (lower.contains('basket')) return '🏀';
  if (lower.contains('volley')) return '🏐';
  if (lower.contains('frisbee') || lower.contains('ultimate')) return '🥏';
  if (lower.contains('tennis')) return '🎾';
  return '🏅';
}
