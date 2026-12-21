import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../models/event.dart';
import '../services/api_service.dart' show ApiException, ApiService;
import '../services/chat_service.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'event_chat_screen.dart';
import 'events_list_screen.dart' show StatusChip;

class EventDetailsScreen extends StatefulWidget {
  final int eventId;
  const EventDetailsScreen({super.key, required this.eventId});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Event? _event;
  bool _loading = true;
  bool _busy = false; // un appel join/leave est en cours
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final e = await ApiService.getEvent(widget.eventId);
      if (mounted) setState(() => _event = e);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // US-11 / US-12 : le backend applique toutes les règles
  Future<void> _toggleParticipation() async {
    final event = _event!;
    final isIn = event.isParticipant(ApiService.currentLogin);
    setState(() => _busy = true);
    try {
      final updated = isIn
          ? await ApiService.leaveEvent(event.id)
          : await ApiService.joinEvent(event.id);
      if (!mounted) return;
      setState(() => _event = updated);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isIn ? 'Tu as quitté le match.' : 'Tu participes à ce match !'),
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      // on recharge l'état réel (ex : le match est devenu complet entre-temps)
      try {
        final fresh = await ApiService.getEvent(event.id);
        if (mounted) setState(() => _event = fresh);
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Détails du match')),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty || _event == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error.isEmpty ? 'Événement introuvable' : _error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.danger)),
              TextButton(onPressed: _load, child: const Text('Réessayer')),
            ],
          ),
        ),
      );
    }

    final e = _event!;
    final look = sportLook(e.sport?.name);
    final isIn = e.isParticipant(ApiService.currentLogin);
    final locked = e.isCancelled || e.isFinished;
    final blockedByCapacity = e.isFull && !isIn;
    final canPress = !locked && !blockedByCapacity && !_busy;

    String buttonLabel;
    if (e.isCancelled) {
      buttonLabel = 'Match annulé';
    } else if (e.isFinished) {
      buttonLabel = 'Match terminé';
    } else if (isIn) {
      buttonLabel = 'Quitter le match';
    } else if (e.isFull) {
      buttonLabel = 'Match complet';
    } else {
      buttonLabel = 'Rejoindre le match';
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: look.bg, borderRadius: BorderRadius.circular(14)),
                    child: Text(look.icon, style: const TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.sport?.name ?? 'Sport',
                            style: TextStyle(
                                color: look.fg, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        StatusChip(status: e.status),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(e.titre,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
              if (e.description != null && e.description!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(e.description!, style: const TextStyle(color: AppColors.muted)),
              ],
              const Divider(height: 28, color: AppColors.line),
              _info(Icons.calendar_today_outlined, formatDate(e.date)),
              _info(
                Icons.schedule,
                '${e.heureCourte}'
                '${formatDuration(e.dureeMinutes).isEmpty ? '' : ' · ${formatDuration(e.dureeMinutes)}'}',
              ),
              _info(Icons.place_outlined, e.lieu),
              _info(Icons.group_outlined,
                  '${e.participantsCount} / ${e.maxParticipants} participants'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Participants',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              if (e.participantLogins.isEmpty)
                const Text('Personne pour le moment.',
                    style: TextStyle(color: AppColors.muted))
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: e.participantLogins
                      .map((l) => Chip(
                            label: Text(l),
                            backgroundColor: l == ApiService.currentLogin
                                ? AppColors.limeSoft
                                : AppColors.lav,
                            side: BorderSide.none,
                          ))
                      .toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (isIn && !locked)
          OutlinedButton(
            onPressed: canPress ? _toggleParticipation : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _busy
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(buttonLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          )
        else
          GradientButton(
            label: buttonLabel,
            loading: _busy,
            onPressed: canPress ? _toggleParticipation : null,
          ),
        if (e.isCreator(ApiService.currentLogin) || isIn) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EventChatScreen(
                    eventId: e.id,
                    eventTitle: e.titre,
                    currentUserLogin: ApiService.currentLogin,
                    chatService: ChatService(
                      baseUrl: ApiConfig.apiBaseUrl,
                      getToken: () => ApiService.token,
                    ),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text(
              'Discussion',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.teal,
              side: const BorderSide(color: AppColors.teal),
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _info(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.teal),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.ink))),
          ],
        ),
      );
}
