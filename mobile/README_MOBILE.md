# iSport Mobile (Flutter) — US-32

## 1. Générer les dossiers Android/iOS (une seule fois)
Dans le dossier `mobile/` (ce dossier) :
    flutter create . --project-name isport_mobile --org com.isport
    flutter pub get
(`flutter create .` n'écrase pas `lib/` ni `pubspec.yaml` ; si besoin, remets-les après.)

## 2. Lancer
Backend d'abord (`http://localhost:8080`), puis :
- Émulateur Android : `flutter run`
- Vrai téléphone (même Wi-Fi que le PC) : `flutter run --dart-define=API_URL=http://IP_DU_PC:8080/api`
- Chrome : `flutter run -d chrome --web-port 5173` (port autorisé par le CORS du backend)

## 3. Contrat backend utilisé (rien de nouveau)
GET /api/sports · GET /api/events/upcoming · GET /api/events/{id}
POST /api/events · POST /api/events/{id}/join · POST /api/events/{id}/leave

## 4. Connexion
Hors US-32 (autre membre). Pour tester avant son écran de login :
1. Récupère un token : POST http://localhost:8080/api/auth/login {email, password} (Postman)
2. `flutter run --dart-define=TEST_TOKEN=<token> --dart-define=TEST_LOGIN=<ton login>`
Son écran de login doit appeler `ApiService.saveSession(token, login)`.
