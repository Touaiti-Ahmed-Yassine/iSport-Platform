import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';

/// Contract for event chat operations in Flutter (US-34).
///
/// ASSUMPTION - confirm with Amine (US-19/US-20/US-21):
/// Default REST paths assumed until the messaging backend is merged into main:
///   GET  {baseUrl}/events/{eventId}/messages
///   POST {baseUrl}/events/{eventId}/messages  body: {"content": "..."}
/// Designed to plug directly into ApiService.baseUrl and JWT token from US-32.
class ChatServiceException implements Exception {
  final String message;
  const ChatServiceException(this.message);
  @override
  String toString() => message;
}

class ChatService {
  final String baseUrl;
  final String? Function() getToken;
  final http.Client _client;

  ChatService({
    required this.baseUrl,
    required this.getToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Map<String, String> _headers({bool json = false}) {
    final token = getToken();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<ChatMessage>> getMessages(int eventId) async {
    http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse('$baseUrl/events/$eventId/messages'),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ChatServiceException('Impossible de contacter le serveur.');
    }

    if (response.statusCode == 401) {
      throw const ChatServiceException('Session expirée, veuillez vous reconnecter.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ChatServiceException(
        'Impossible de charger les messages (code ${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList();
  }

  Future<ChatMessage> sendMessage(int eventId, String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      throw const ChatServiceException('Le message ne peut pas être vide.');
    }

    http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$baseUrl/events/$eventId/messages'),
            headers: _headers(json: true),
            body: jsonEncode({'content': trimmed}),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ChatServiceException('Connexion perdue. Réessayez plus tard.');
    }

    if (response.statusCode == 401) {
      throw const ChatServiceException('Session expirée, veuillez vous reconnecter.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ChatServiceException(
        "Impossible d'envoyer le message (code ${response.statusCode}).",
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    return ChatMessage.fromJson(decoded as Map<String, dynamic>);
  }
}
