// Les noms de champs suivent exactement le JSON du backend (Event.java)
import 'sport.dart';
export 'sport.dart';

class Event {
  final int id;
  final String titre;
  final String? description;
  final Sport? sport;
  final String date; // "2026-12-25"
  final String heure; // "18:30:00"
  final int? dureeMinutes;
  final String lieu;
  final int maxParticipants;
  final String status; // OUVERT, COMPLET, ANNULE, TERMINE
  final String? creatorLogin;
  final int participantsCount;
  final List<String> participantLogins;

  Event({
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
    required this.participantsCount,
    required this.participantLogins,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    final sportJson = json['sport'];
    final creatorJson = json['creator'];
    return Event(
      id: json['id'] as int,
      titre: (json['titre'] ?? '') as String,
      description: json['description'] as String?,
      sport: sportJson is Map<String, dynamic> ? Sport.fromJson(sportJson) : null,
      date: (json['date'] ?? '') as String,
      heure: (json['heure'] ?? '') as String,
      dureeMinutes: json['dureeMinutes'] as int?,
      lieu: (json['lieu'] ?? '') as String,
      maxParticipants: (json['maxParticipants'] ?? 0) as int,
      status: (json['status'] ?? 'OUVERT') as String,
      creatorLogin:
          creatorJson is Map<String, dynamic> ? creatorJson['login'] as String? : null,
      participantsCount: (json['participantsCount'] ?? 0) as int,
      participantLogins:
          ((json['participantLogins'] ?? []) as List).map((e) => e.toString()).toList(),
    );
  }

  String get heureCourte => heure.length >= 5 ? heure.substring(0, 5) : heure;
  bool get isFull => status == 'COMPLET';
  bool get isCancelled => status == 'ANNULE';
  bool get isFinished => status == 'TERMINE';
  bool isParticipant(String? login) =>
      login != null &&
      participantLogins.any((p) => p.toLowerCase() == login.toLowerCase());
  bool isCreator(String? login) =>
      login != null &&
      creatorLogin != null &&
      creatorLogin!.toLowerCase() == login.toLowerCase();
}
