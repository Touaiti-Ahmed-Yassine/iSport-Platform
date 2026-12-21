import 'sport.dart';

/// Ligne de résultat de GET /api/events/search (EventSummaryResponse côté backend).
class EventSummary {
  final int id;
  final String titre;
  final String? description;
  final Sport? sport;
  final DateTime date; // jour local, sans heure
  final String heure; // "18:30:00"
  final int? dureeMinutes;
  final String lieu;
  final int maxParticipants;
  final String status;
  final String? creatorLogin;

  const EventSummary({
    required this.id,
    required this.titre,
    this.description,
    this.sport,
    required this.date,
    required this.heure,
    this.dureeMinutes,
    required this.lieu,
    required this.maxParticipants,
    required this.status,
    this.creatorLogin,
  });

  factory EventSummary.fromJson(Map<String, dynamic> json) {
    // "2026-12-20" lu comme une date locale (pas d'heure, pas de fuseau).
    final parts = (json['date'] as String).split('-').map(int.parse).toList();
    final sportJson = json['sport'] as Map<String, dynamic>?;
    final creatorJson = json['creator'] as Map<String, dynamic>?;

    return EventSummary(
      id: (json['id'] as num).toInt(),
      titre: json['titre'] as String? ?? '',
      description: json['description'] as String?,
      sport: sportJson == null ? null : Sport.fromJson(sportJson),
      date: DateTime(parts[0], parts[1], parts[2]),
      heure: json['heure'] as String? ?? '',
      dureeMinutes: (json['dureeMinutes'] as num?)?.toInt(),
      lieu: json['lieu'] as String? ?? '',
      maxParticipants: (json['maxParticipants'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'OUVERT',
      creatorLogin: creatorJson?['login'] as String?,
    );
  }
}
