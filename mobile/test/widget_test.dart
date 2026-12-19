import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/screens/login_screen.dart';
import 'package:mobile/services/auth_service.dart';

void main() {
  testWidgets('Affiche le formulaire de connexion iSport', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authService: AuthService(),
          onLoginSuccess: (_) {},
        ),
      ),
    );

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Créer un compte'), findsOneWidget);
  });
}