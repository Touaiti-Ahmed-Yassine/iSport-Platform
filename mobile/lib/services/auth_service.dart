import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/auth_models.dart';
import 'api_service.dart' show ApiService;
import 'token_storage.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({
    http.Client? client,
    TokenStorage? tokenStorage,
  })  : _client = client ?? http.Client(),
        _tokenStorage = tokenStorage ?? const TokenStorage();

  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;
  final TokenStorage _tokenStorage;

  Future<UserModel> register({
    required String login,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await _postJson(
      '/register',
      {
        'login': login.trim(),
        'email': email.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );

    final data = _decodeJsonMap(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final user = UserModel.fromJson(data);
        await _tokenStorage.saveLogin(user.login);
        return user;
      } on Object {
        throw const ApiException(
          'Réponse serveur invalide après inscription.',
        );
      }
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Impossible de créer le compte.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _postJson(
      '/login',
      {
        'email': email.trim(),
        'password': password,
      },
    );

    final data = _decodeJsonMap(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final auth = AuthResponseModel.fromJson(data);
        await _tokenStorage.saveSession(
          token: auth.token,
          login: auth.login,
        );
        ApiService.setInMemorySession(auth.token, auth.login);
        return auth;
      } on Object {
        throw const ApiException(
          'Réponse serveur invalide lors de la connexion.',
        );
      }
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Email ou mot de passe incorrect.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<UserModel?> getCurrentUser() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    final uri = Uri.parse('${ApiConfig.authBaseUrl}/me');

    http.Response response;

    try {
      response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'Le serveur ne répond pas (délai dépassé).',
      );
    } on http.ClientException {
      throw const ApiException(
        'Impossible de contacter le serveur. Vérifiez que le backend est démarré.',
      );
    }

    if (response.statusCode == 401) {
      await logout();
      return null;
    }

    final data = _decodeJsonMap(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final user = UserModel.fromJson(data);
        await _tokenStorage.saveLogin(user.login);
        ApiService.setInMemorySession(token, user.login);
        return user;
      } on Object {
        throw const ApiException(
          'Impossible de lire les informations du profil.',
        );
      }
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Impossible de récupérer la session.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<UserModel> updateProfile({
    required String login,
    required String email,
  }) async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('Session expirée, reconnectez-vous.');
    }

    final response = await _putJson(
      '/me',
      {
        'login': login.trim(),
        'email': email.trim(),
      },
      token: token,
    );

    final data = _decodeJsonMap(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final auth = AuthResponseModel.fromJson(data);

        await _tokenStorage.saveSession(
          token: auth.token,
          login: auth.login,
        );

        ApiService.setInMemorySession(auth.token, auth.login);

        return auth.toUser();
      } on Object {
        throw const ApiException(
          'Réponse serveur invalide lors de la modification du profil.',
        );
      }
    }

    if (response.statusCode == 401) {
      await logout();
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Impossible de modifier le profil.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmNewPassword,
  }) async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('Session expirée, reconnectez-vous.');
    }

    final response = await _putJson(
      '/change-password',
      {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmNewPassword': confirmNewPassword,
      },
      token: token,
    );

    if (response.statusCode == 204 ||
        (response.statusCode >= 200 && response.statusCode < 300)) {
      return;
    }

    final data = _decodeJsonMap(response);

    if (response.statusCode == 401) {
      await logout();
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Impossible de modifier le mot de passe.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<StatisticsModel> getMyStats() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw const ApiException('Session expirée, reconnectez-vous.');
    }

    final response = await _get(
      '/me/stats',
      token: token,
    );

    final data = _decodeJsonMap(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return StatisticsModel.fromJson(data);
      } on Object {
        throw const ApiException(
          'Impossible de lire les statistiques personnelles.',
        );
      }
    }

    if (response.statusCode == 401) {
      await logout();
    }

    throw ApiException(
      _extractErrorMessage(
        data,
        statusCode: response.statusCode,
        fallback: 'Impossible de récupérer les statistiques.',
      ),
      statusCode: response.statusCode,
    );
  }

  Future<void> logout() async {
    await _tokenStorage.clearSession();
    ApiService.currentLogin = null;
    await ApiService.logout();
  }

  Future<http.Response> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('${ApiConfig.authBaseUrl}$path');

    try {
      return await _client
          .post(
            uri,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Le serveur ne répond pas (délai dépassé).');
    } on http.ClientException {
      throw const ApiException(
        'Impossible de contacter le serveur. Vérifiez que le backend est démarré.',
      );
    }
  }

  Future<http.Response> _putJson(
    String path,
    Map<String, dynamic> body, {
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.authBaseUrl}$path');

    try {
      return await _client
          .put(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Le serveur ne répond pas (délai dépassé).');
    } on http.ClientException {
      throw const ApiException(
        'Impossible de contacter le serveur. Vérifiez que le backend est démarré.',
      );
    }
  }

  Future<http.Response> _get(
    String path, {
    required String token,
  }) async {
    final uri = Uri.parse('${ApiConfig.authBaseUrl}$path');

    try {
      return await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Le serveur ne répond pas (délai dépassé).');
    } on http.ClientException {
      throw const ApiException(
        'Impossible de contacter le serveur. Vérifiez que le backend est démarré.',
      );
    }
  }

  Map<String, dynamic> _decodeJsonMap(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return const {};
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      return const {};
    }

    return const {};
  }

  String _extractErrorMessage(
    Map<String, dynamic> data, {
    required int statusCode,
    required String fallback,
  }) {
    final message = data['message'];

    if (message is String && message.trim().isNotEmpty) {
      return message.trim();
    }

    final errors = data['errors'];

    if (errors is Map && errors.isNotEmpty) {
      final lines = errors.values
          .map((value) => value.toString().trim())
          .where((line) => line.isNotEmpty)
          .toList();

      if (lines.isNotEmpty) {
        return lines.join('\n');
      }
    } else if (errors is List && errors.isNotEmpty) {
      final lines = errors
          .map((value) => value.toString().trim())
          .where((line) => line.isNotEmpty)
          .toList();

      if (lines.isNotEmpty) {
        return lines.join('\n');
      }
    }

    final error = data['error'];

    if (error is String && error.trim().isNotEmpty) {
      return error.trim();
    }

    if (statusCode == 401) {
      return 'Session expirée, reconnectez-vous.';
    }

    if (statusCode == 409) {
      return 'Un compte existe déjà avec ces identifiants.';
    }

    return fallback;
  }
}
