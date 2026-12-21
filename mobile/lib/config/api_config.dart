import 'package:flutter/foundation.dart';

/// Unified backend API configuration shared by all mobile services.
///
/// - Android emulator: defaults to `http://10.0.2.2:8080`
/// - Web / Desktop / iOS simulator: defaults to `http://localhost:8080`
/// - Physical device / custom server: pass `--dart-define=API_BASE_URL=http://<IP>:8080`
class ApiConfig {
  const ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  static String get apiBaseUrl => '$baseUrl/api';
  static String get authBaseUrl => '$apiBaseUrl/auth';
}
