import 'package:flutter/material.dart';

import 'config/api_config.dart';
import 'models/auth_models.dart';
import 'screens/event_details_screen.dart';
import 'screens/events_list_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart' show ApiService;
import 'services/auth_service.dart';
import 'services/push_notification_service.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadSession();
  runApp(const ISportApp());
}

class ISportApp extends StatelessWidget {
  const ISportApp({super.key, this.authService});

  final AuthService? authService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'iSport',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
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
  late final PushNotificationCoordinator _pushCoordinator;
  bool _loading = true;
  UserModel? _currentUser;
  String? _startupNotice;

  @override
  void initState() {
    super.initState();
    _pushCoordinator = PushNotificationCoordinator(
      provider: PlaceholderPushProvider(),
      baseUrl: ApiConfig.apiBaseUrl,
      getAuthToken: () => ApiService.token,
      onOpenEvent: (eventId) {
        _navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => EventDetailsScreen(eventId: eventId),
          ),
        );
      },
    );
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final user = await widget.authService.getCurrentUser();
      if (!mounted) return;

      if (user != null) {
        await _pushCoordinator.initialize();
        await _pushCoordinator.retryPendingRegistration();
      }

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

  Future<void> _handleLoginSuccess(UserModel user) async {
    await _pushCoordinator.initialize();
    await _pushCoordinator.retryPendingRegistration();

    if (!mounted) return;

    setState(() {
      _currentUser = user;
      _startupNotice = null;
    });
  }

  void _handleProfileUpdated(UserModel user) {
    if (!mounted) return;

    setState(() {
      _currentUser = user;
    });
  }

  Future<void> _handleLogout() async {
    await _pushCoordinator.unregisterOnLogout();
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
      return EventsListScreen(
        user: _currentUser!,
        authService: widget.authService,
        onLogout: _handleLogout,
        onProfileUpdated: _handleProfileUpdated,
      );
    }

    return LoginScreen(
      authService: widget.authService,
      initialNotice: _startupNotice,
      onLoginSuccess: _handleLoginSuccess,
    );
  }
}
