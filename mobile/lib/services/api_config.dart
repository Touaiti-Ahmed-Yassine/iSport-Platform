/// Adresse du backend Spring Boot.
/// Par défaut : émulateur Android (10.0.2.2 = localhost de l'ordinateur).
/// Autre cible : flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
