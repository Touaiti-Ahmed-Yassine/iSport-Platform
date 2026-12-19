class ApiConfig {
  const ApiConfig._();

  static const String _rawBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static String get baseUrl => _rawBaseUrl.replaceAll(RegExp(r'/+$'), '');
  static String get authBaseUrl => '$baseUrl/api/auth';
}