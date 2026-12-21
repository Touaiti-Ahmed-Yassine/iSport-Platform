import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/event_search_filters.dart';
import '../models/event_summary.dart';
import '../models/page_response.dart';
import '../models/sport.dart';
import '../config/api_config.dart';

/// Erreur lisible renvoyée à l'écran.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Client des API utilisées par la recherche mobile (US-33).
/// [tokenProvider] fournit le JWT obtenu à la connexion (écran de login de l'équipe).
class EventSearchService {
  static const int pageSize = 10; // même valeur que le web (US-18)

  final Future<String?> Function() tokenProvider;
  final http.Client _client;

  EventSearchService({required this.tokenProvider, http.Client? client})
      : _client = client ?? http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await tokenProvider();
    return {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// GET /api/sports (route publique).
  Future<List<Sport>> getSports() async {
    final response = await _send(() async =>
        _client.get(Uri.parse('${ApiConfig.baseUrl}/api/sports'), headers: await _headers()));
    final list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return list.map((item) => Sport.fromJson(item as Map<String, dynamic>)).toList();
  }

  /// GET /api/events/search (US-14 à US-18).
  Future<PageResponse<EventSummary>> search(EventSearchFilters filters, {int page = 0}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/events/search').replace(
      queryParameters: {
        ...filters.toQuery(),
        'page': '$page',
        'size': '$pageSize',
      },
    );

    final response = await _send(() async => _client.get(uri, headers: await _headers()));
    final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return PageResponse.fromJson(json, EventSummary.fromJson);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException('Impossible de contacter le serveur');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    }

    if (response.statusCode == 401) {
      throw const ApiException('Session expirée : reconnectez-vous.', 401);
    }

    String? message;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) message = body['message'] as String?;
    } catch (_) {}

    throw ApiException(
      message ?? 'Erreur du serveur (code ${response.statusCode})',
      response.statusCode,
    );
  }
}
