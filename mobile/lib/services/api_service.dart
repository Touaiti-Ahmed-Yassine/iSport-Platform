import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

// Un seul fichier pour parler au backend Spring Boot existant.
// Aucune règle métier ici : le backend décide (capacité, doublons, statut...).
class ApiService {
  // Adresse du backend :
  //  - émulateur Android : 10.0.2.2 = le PC
  //  - web/desktop : localhost
  //  - vrai téléphone : flutter run --dart-define=API_URL=http://IP_DU_PC:8080/api
  static const _envUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_envUrl.isNotEmpty) return _envUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080/api';
    }
    return 'http://localhost:8080/api';
  }

  static String? _token;
  static String? currentLogin;

  static bool get isLoggedIn => _token != null;

  // ---------- Session ----------
  // La connexion est faite par l'écran de login d'un autre membre de l'équipe.
  // Il doit appeler ApiService.saveSession(token, login) après un login réussi.
  static Future<void> saveSession(String token, String login) async {
    _token = token;
    currentLogin = login;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('login', login);
  }

  // Pour tester US-32 avant que le login mobile soit prêt :
  // flutter run --dart-define=TEST_TOKEN=xxx --dart-define=TEST_LOGIN=monlogin
  static const _testToken = String.fromEnvironment('TEST_TOKEN');
  static const _testLogin = String.fromEnvironment('TEST_LOGIN');

  static Future<void> loadSession() async {
    if (_testToken.isNotEmpty) {
      _token = _testToken;
      currentLogin = _testLogin;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    currentLogin = prefs.getString('login');
  }

  static Future<void> logout() async {
    _token = null;
    currentLogin = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('login');
  }

  // ---------- Requête générique ----------
  static Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  static Future<dynamic> _send(
    Future<http.Response> Function() call, {
    String defaultMessage = 'Une erreur est survenue.',
  }) async {
    http.Response res;
    try {
      res = await call().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Impossible de contacter le serveur');
    }

    dynamic body;
    if (res.body.isNotEmpty) {
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes));
      } catch (_) {
        body = null;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    if (res.statusCode == 401 && _token != null) {
      await logout();
      throw ApiException('Session expirée, reconnecte-toi.');
    }

    final backendMessage = body is Map ? body['message'] as String? : null;
    const byStatus = {
      401: 'Veuillez vous connecter.',
      404: 'Événement introuvable.',
      409: 'Action impossible : événement complet, annulé ou passé.',
    };
    throw ApiException(backendMessage ??
        byStatus[res.statusCode] ??
        '$defaultMessage (code ${res.statusCode})');
  }

  // ---------- Sports ----------
  static Future<List<Sport>> getSports() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/sports'), headers: _headers()),
      defaultMessage: 'Impossible de charger les sports',
    );
    return (data as List).map((e) => Sport.fromJson(e)).toList();
  }

  // ---------- Événements ----------
  static Future<List<Event>> getUpcomingEvents() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/events/upcoming'), headers: _headers()),
      defaultMessage: 'Impossible de charger les événements',
    );
    return (data as List).map((e) => Event.fromJson(e)).toList();
  }

  static Future<Event> getEvent(int id) async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/events/$id'), headers: _headers()),
      defaultMessage: "Impossible de charger l'événement",
    );
    return Event.fromJson(data);
  }

  // Même contrat que le web : POST /api/events
  static Future<Event> createEvent({
    required String titre,
    required int sportId,
    required String date,
    required String heure,
    required int dureeMinutes,
    required String lieu,
    required int maxParticipants,
  }) async {
    final data = await _send(
      () => http.post(
        Uri.parse('$baseUrl/events'),
        headers: _headers(json: true),
        body: jsonEncode({
          'titre': titre,
          'sport': {'id': sportId},
          'date': date,
          'heure': heure,
          'dureeMinutes': dureeMinutes,
          'lieu': lieu,
          'maxParticipants': maxParticipants,
        }),
      ),
      defaultMessage: "Impossible de créer l'événement",
    );
    return Event.fromJson(data);
  }

  // US-11 : POST /api/events/{id}/join
  static Future<Event> joinEvent(int id) => _participation(id, 'join');

  // US-12 : POST /api/events/{id}/leave
  static Future<Event> leaveEvent(int id) => _participation(id, 'leave');

  static Future<Event> _participation(int id, String action) async {
    final data = await _send(
      () => http.post(Uri.parse('$baseUrl/events/$id/$action'), headers: _headers()),
      defaultMessage: 'Action impossible',
    );
    return Event.fromJson(data);
  }
}
