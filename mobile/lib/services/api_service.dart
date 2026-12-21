import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/event.dart';
import 'token_storage.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Shared REST client for sports, events, and participation (US-32).
/// Uses unified [ApiConfig] and encrypted [TokenStorage] (`flutter_secure_storage`).
class ApiService {
  static const TokenStorage _storage = TokenStorage();

  static String get baseUrl => ApiConfig.apiBaseUrl;

  static String? _token;
  static String? currentLogin;

  static String? get token => _token;
  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  // ---------- Session ----------
  static Future<void> saveSession(String token, String login) async {
    _token = token;
    currentLogin = login;
    await _storage.saveSession(token: token, login: login);
  }

  static void setInMemorySession(String token, String login) {
    _token = token;
    currentLogin = login;
  }

  static Future<void> loadSession() async {
    _token = await _storage.getToken();
    currentLogin = await _storage.getLogin();
  }

  static Future<void> logout() async {
    _token = null;
    currentLogin = null;
    await _storage.clearSession();
  }

  // ---------- Requête générique ----------
  static Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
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
      throw ApiException('Session expirée, reconnectez-vous.');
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
    return (data as List)
        .map((e) => Sport.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // ---------- Événements ----------
  static Future<List<Event>> getUpcomingEvents() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/events/upcoming'), headers: _headers()),
      defaultMessage: 'Impossible de charger les événements',
    );
    return (data as List)
        .map((e) => Event.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<Event> getEvent(int id) async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/events/$id'), headers: _headers()),
      defaultMessage: "Impossible de charger l'événement",
    );
    return Event.fromJson(data as Map<String, dynamic>);
  }

  // POST /api/events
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
    return Event.fromJson(data as Map<String, dynamic>);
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
    return Event.fromJson(data as Map<String, dynamic>);
  }
}
