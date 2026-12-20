import 'package:flutter/material.dart';
import '../theme.dart';

const _jours = [
  'lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'
];
const _mois = [
  'janvier', 'février', 'mars', 'avril', 'mai', 'juin',
  'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'
];

// "2026-12-25" -> "vendredi 25 décembre 2026"
String formatDate(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return '${_jours[d.weekday - 1]} ${d.day} ${_mois[d.month - 1]} ${d.year}';
}

// 90 -> "1h30"
String formatDuration(int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  final h = minutes ~/ 60;
  final r = minutes % 60;
  if (h == 0) return '$r min';
  return r == 0 ? '${h}h' : '${h}h${r.toString().padLeft(2, '0')}';
}

String two(int n) => n.toString().padLeft(2, '0');

// Date -> "2026-12-25" (format attendu par le backend)
String toIsoDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

// Icône + couleurs par sport (même logique que le web)
class SportLook {
  final String icon;
  final Color bg;
  final Color fg;
  const SportLook(this.icon, this.bg, this.fg);
}

SportLook sportLook(String? name) {
  final n = (name ?? '').toLowerCase();
  if (n.contains('foot')) return const SportLook('⚽', AppColors.lav, AppColors.blue);
  if (n.contains('basket')) return const SportLook('🏀', AppColors.cyanSoft, AppColors.teal);
  if (n.contains('volley')) return const SportLook('🏐', AppColors.cyanSoft, AppColors.teal);
  if (n.contains('frisbee')) return const SportLook('🥏', AppColors.limeSoft, AppColors.limeInk);
  if (n.contains('tennis')) return const SportLook('🎾', AppColors.limeSoft, AppColors.limeInk);
  return const SportLook('🏅', AppColors.cyanSoft, AppColors.teal);
}
