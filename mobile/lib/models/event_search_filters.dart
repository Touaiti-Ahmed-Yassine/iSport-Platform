/// Filtres de recherche (US-14, US-15, US-16) — mêmes paramètres que le web.
class EventSearchFilters {
  final int? sportId;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String lieu;

  const EventSearchFilters({this.sportId, this.dateFrom, this.dateTo, this.lieu = ''});

  static const empty = EventSearchFilters();

  bool get isEmpty => sportId == null && dateFrom == null && dateTo == null && lieu.trim().isEmpty;

  /// Paramètres de requête ; les filtres vides ne sont pas envoyés.
  Map<String, String> toQuery() {
    final query = <String, String>{};
    if (sportId != null) query['sportId'] = '$sportId';
    if (dateFrom != null) query['dateFrom'] = _isoDate(dateFrom!);
    if (dateTo != null) query['dateTo'] = _isoDate(dateTo!);
    if (lieu.trim().isNotEmpty) query['lieu'] = lieu.trim();
    return query;
  }

  static String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
