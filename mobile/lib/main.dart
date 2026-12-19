import 'package:flutter/material.dart';
import 'screens/events_list_screen.dart';
import 'services/api_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadSession(); // récupère le token enregistré
  runApp(const ISportApp());
}

class ISportApp extends StatelessWidget {
  const ISportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iSport',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const EventsListScreen(),
    );
  }
}
