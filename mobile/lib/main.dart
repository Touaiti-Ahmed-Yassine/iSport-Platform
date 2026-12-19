import 'package:material_ui/material_ui.dart';

import 'models/auth_models.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ISportApp());
}

class ISportApp extends StatelessWidget {
  const ISportApp({super.key, this.authService});

  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iSport Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
        ),
        inputDecorationTheme: const InputDecorationThemeData(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(10)),
            ),
          ),
        ),
      ),
      home: AuthGate(authService: authService ?? AuthService()),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  UserModel? _currentUser;
  String? _startupNotice;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await widget.authService.getCurrentUser();
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _startupNotice = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _currentUser = null;
        _startupNotice = e.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    await widget.authService.logout();
    if (!mounted) return;
    setState(() {
      _currentUser = null;
      _startupNotice = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_currentUser != null) {
      return HomeScreen(
        user: _currentUser!,
        authService: widget.authService,
        onLogout: _handleLogout,
        onUserRefreshed: (user) {
          setState(() {
            _currentUser = user;
          });
        },
      );
    }

    return LoginScreen(
      authService: widget.authService,
      initialNotice: _startupNotice,
      onLoginSuccess: (user) {
        setState(() {
          _currentUser = user;
          _startupNotice = null;
        });
      },
    );
  }
}