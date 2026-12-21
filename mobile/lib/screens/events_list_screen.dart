import 'package:flutter/material.dart';

import '../models/auth_models.dart';
import '../models/event.dart';
import '../services/api_service.dart' show ApiService;
import '../services/auth_service.dart';
import '../services/event_search_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'create_event_screen.dart';
import 'event_details_screen.dart';
import 'event_search_screen.dart';
import 'profile_screen.dart';

class EventsListScreen extends StatefulWidget {
  final Future<void> Function()? onLogout;
  final UserModel user;
  final AuthService authService;
  final ValueChanged<UserModel>? onProfileUpdated;

  const EventsListScreen({
    super.key,
    required this.user,
    required this.authService,
    this.onLogout,
    this.onProfileUpdated,
  });

  @override
  State<EventsListScreen> createState() => _EventsListScreenState();
}

class _EventsListScreenState extends State<EventsListScreen> {
  late Future<List<Event>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.getUpcomingEvents();
  }

  Future<void> _reload() async {
    final f = ApiService.getUpcomingEvents();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {
      // L'erreur est affichée par le FutureBuilder.
    }
  }

  Future<void> _openDetails(Event e) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(eventId: e.id),
      ),
    );
    _reload();
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateEventScreen()),
    );

    if (created == true) {
      _reload();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Match créé avec succès !')),
      );
    }
  }

  Future<void> _openSearch() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventSearchScreen(
          service: EventSearchService(
            tokenProvider: () async => ApiService.token,
          ),
          onOpenEvent: (summary) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EventDetailsScreen(eventId: summary.id),
              ),
            );
          },
        ),
      ),
    );
    _reload();
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          user: widget.user,
          authService: widget.authService,
          onProfileUpdated: widget.onProfileUpdated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Matchs à venir'),
        actions: [
          IconButton(
            tooltip: 'Rechercher',
            icon: const Icon(Icons.search),
            onPressed: _openSearch,
          ),
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: _openProfile,
          ),
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Se déconnecter',
              icon: const Icon(Icons.logout),
              onPressed: widget.onLogout,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Créer un match'),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<Event>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return ListView(
                children: const [
                  SizedBox(height: 200),
                  Center(child: CircularProgressIndicator()),
                ],
              );
            }

            if (snap.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 120),
                  Text(
                    '${snap.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _reload,
                      child: const Text('Réessayer'),
                    ),
                  ),
                ],
              );
            }

            final events = snap.data!;

            if (events.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 160),
                  Center(
                    child: Text(
                      'Aucun match à venir. Crée le premier !',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _EventCard(
                event: events[i],
                onTap: () => _openDetails(events[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final Event event;
  final VoidCallback onTap;

  const _EventCard({
    required this.event,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final look = sportLook(event.sport?.name);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: look.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  look.icon,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${formatDate(event.date)} · ${event.heureCourte}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      event.lieu,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusChip(status: event.status),
                  const SizedBox(height: 6),
                  Text(
                    '${event.participantsCount}/${event.maxParticipants}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late String label;
    late Color bg;
    late Color fg;

    switch (status) {
      case 'COMPLET':
        label = 'Complet';
        bg = AppColors.lav;
        fg = AppColors.blue;
        break;
      case 'ANNULE':
        label = 'Annulé';
        bg = AppColors.dangerSoft;
        fg = AppColors.danger;
        break;
      case 'TERMINE':
        label = 'Terminé';
        bg = AppColors.line;
        fg = AppColors.muted;
        break;
      default:
        label = 'Ouvert';
        bg = AppColors.limeSoft;
        fg = AppColors.limeInk;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
