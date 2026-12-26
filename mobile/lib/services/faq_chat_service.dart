import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_service.dart';

class FaqChatException implements Exception {
  final String message;

  const FaqChatException(this.message);

  @override
  String toString() => message;
}

class FaqChatResult {
  final String answer;
  final List<String> suggestions;
  final String source;

  const FaqChatResult({
    required this.answer,
    required this.suggestions,
    required this.source,
  });

  factory FaqChatResult.fromJson(Map<String, dynamic> json) {
    return FaqChatResult(
      answer: json['answer'] as String? ?? '',
      suggestions: (json['suggestions'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      source: json['source'] as String? ?? 'FAQ',
    );
  }
}

class FaqChatService {
  final http.Client _client;

  FaqChatService({http.Client? client}) : _client = client ?? http.Client();

  Future<FaqChatResult> sendQuestion({
    required String question,
    List<Map<String, String>> history = const [],
  }) async {
    http.Response response;

    try {
      response = await _client
          .post(
            Uri.parse('${ApiConfig.apiBaseUrl}/faq/chat'),
            headers: {
              'Content-Type': 'application/json; charset=UTF-8',
              if (ApiService.token != null)
                'Authorization': 'Bearer ${ApiService.token}',
            },
            body: utf8.encode(
              jsonEncode({
                'question': question,
                'history': history,
              }),
            ),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw const FaqChatException(
        'Impossible de contacter le serveur. Vérifiez votre connexion.',
      );
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return FaqChatResult.fromJson(decoded);
      }

      throw const FaqChatException(
        'Le serveur a retourné une réponse invalide.',
      );
    }

    final message = decoded is Map
        ? decoded['message'] as String? ?? decoded['error'] as String?
        : null;

    throw FaqChatException(
      message ?? 'Erreur du chatbot (code ${response.statusCode}).',
    );
  }

  void dispose() {
    _client.close();
  }
}
