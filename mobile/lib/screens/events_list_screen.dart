import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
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
      // The FutureBuilder displays the error.
    }
  }

  Future<void> _openDetails(Event event) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EventDetailsScreen(eventId: event.id),
      ),
    );

    if (mounted) {
      _reload();
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const CreateEventScreen(),
      ),
    );

    if (created == true) {
      _reload();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Match créé avec succès !'),
        ),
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
                builder: (_) => EventDetailsScreen(
                  eventId: summary.id,
                ),
              ),
            );
          },
        ),
      ),
    );

    if (mounted) {
      _reload();
    }
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          user: widget.user,
          authService: widget.authService,
          onProfileUpdated: widget.onProfileUpdated,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  void _openFaqChat() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => const _FaqChatSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleSpacing: 20,
        title: const Text(
          'iSport',
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Assistant FAQ',
            icon: const Icon(Icons.smart_toy_outlined),
            color: AppColors.blue,
            onPressed: _openFaqChat,
          ),
          IconButton(
            tooltip: 'Rechercher',
            icon: const Icon(Icons.search),
            color: AppColors.ink,
            onPressed: _openSearch,
          ),
          IconButton(
            tooltip: 'Mon profil',
            icon: const Icon(Icons.account_circle_outlined),
            color: AppColors.ink,
            onPressed: _openProfile,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'faqChatFloatingButton',
        onPressed: _openFaqChat,
        backgroundColor: AppColors.lime,
        foregroundColor: AppColors.ink,
        elevation: 5,
        icon: const Icon(Icons.smart_toy_outlined),
        label: const Text(
          'Ask iSport',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        color: AppColors.teal,
        child: FutureBuilder<List<Event>>(
          future: _future,
          builder: (context, snap) {
            final events = snap.data ?? <Event>[];
            final isLoading =
                snap.connectionState != ConnectionState.done && !snap.hasError;

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 112),
              children: [
                const Text(
                  'Prêt à fouler le parquet ?',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Bienvenue !',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Retrouve tes prochains rendez-vous sportifs.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 25,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'Événements à venir',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    if (!isLoading && !snap.hasError)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lav,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${events.length} match${events.length > 1 ? 's' : ''}',
                          style: const TextStyle(
                            color: AppColors.blue,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                const Text(
                  'Les prochaines sessions sportives planifiées.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 38),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.teal),
                    ),
                  )
                else if (snap.hasError)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.cloud_off_outlined,
                          color: AppColors.danger,
                          size: 30,
                        ),
                        const SizedBox(height: 9),
                        Text(
                          'Impossible de charger les matchs.\n${snap.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  )
                else if (events.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 25,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.line),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withOpacity(0.035),
                          blurRadius: 16,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.event_available_outlined,
                          color: AppColors.teal,
                          size: 32,
                        ),
                        SizedBox(height: 9),
                        Text(
                          "Aucun match prévu pour le moment.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...events.map(
                    (event) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EventCard(
                        event: event,
                        onTap: () => _openDetails(event),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                _MissingPlayerCard(onCreate: _openCreate),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ============================================================
// FAQ CHATBOT
// ============================================================

class _FaqChatSheet extends StatefulWidget {
  const _FaqChatSheet();

  @override
  State<_FaqChatSheet> createState() => _FaqChatSheetState();
}

class _FaqChatSheetState extends State<_FaqChatSheet> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = false;

  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'assistant',
      'content': 'Hello! I am the iSport assistant. How can I help you?',
      'source': null,
    },
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _isLoading) return;

    // Keep the previous conversation for follow-up questions.
    final allHistory = _messages
        .map(
          (message) => {
            'role': message['role'],
            'content': message['content'],
          },
        )
        .toList();
    // The API accepts at most 12 history messages. Keep the latest 10.
    final history = allHistory.length > 10
        ? allHistory.sublist(allHistory.length - 10)
        : allHistory;

    setState(() {
      _messages.add({
        'role': 'user',
        'content': question,
        'source': null,
      });

      _controller.clear();
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.apiBaseUrl}/faq/chat'),
            headers: {
              'Content-Type': 'application/json',
              if (ApiService.token != null)
                'Authorization': 'Bearer ${ApiService.token}',
            },
            body: jsonEncode({
              'question': question,
              'history': history,
            }),
          )
          .timeout(const Duration(seconds: 30));

      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map ? decoded['message']?.toString() : null;

        throw Exception(
          message ?? 'Unable to contact the FAQ assistant.',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid response from the FAQ assistant.');
      }

      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': decoded['answer']?.toString() ??
              'I could not generate an answer.',
          'source': decoded['source']?.toString(),
        });
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': 'Sorry, the assistant is temporarily unavailable. '
              'Please try again.\n\n$error',
          'source': null,
          'isError': true,
        });
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: screenHeight * 0.78,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(22),
          ),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 16,
              ),
              decoration: const BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.smart_toy_outlined,
                      color: AppColors.ink,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'iSport Assistant',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.circle,
                              color: AppColors.lime,
                              size: 8,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Here to help',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Messages
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length + (_isLoading ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isLoading && index == _messages.length) {
                    return const _TypingIndicator();
                  }

                  final message = _messages[index];
                  final isUser = message['role'] == 'user';

                  return _FaqMessageBubble(
                    content: message['content'].toString(),
                    isUser: isUser,
                    source: message['source']?.toString(),
                    isError: message['isError'] == true,
                  );
                },
              ),
            ),

            // Input
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppColors.line),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_isLoading,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Ask me anything about iSport...',
                        counterText: '',
                        filled: true,
                        fillColor: AppColors.bg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: IconButton(
                      onPressed: _isLoading ? null : _sendMessage,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.muted,
                      ),
                      icon: const Icon(
                        Icons.send_rounded,
                        size: 21,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FaqMessageBubble extends StatelessWidget {
  final String content;
  final bool isUser;
  final String? source;
  final bool isError;

  const _FaqMessageBubble({
    required this.content,
    required this.isUser,
    this.source,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: isUser
                    ? AppColors.teal
                    : isError
                        ? AppColors.dangerSoft
                        : AppColors.bg,
                borderRadius: BorderRadius.circular(15),
                border: isUser ? null : Border.all(color: AppColors.line),
              ),
              child: Text(
                content,
                style: TextStyle(
                  color: isUser
                      ? Colors.white
                      : isError
                          ? AppColors.danger
                          : AppColors.ink,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
            if (source != null && source!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(
                  top: 4,
                  left: 4,
                  right: 4,
                ),
                child: Text(
                  'Source: $source',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            SizedBox(
              width: 38,
              height: 32,
              child: Center(
                child: SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ),
            SizedBox(width: 8),
            Text(
              'iSport is typing...',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// EVENT CARD
// ============================================================

class _MissingPlayerCard extends StatelessWidget {
  final VoidCallback onCreate;

  const _MissingPlayerCard({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF08A6C7),
            Color(0xFF2857C8),
          ],
        ),
        borderRadius: BorderRadius.circular(21),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withOpacity(0.20),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.people_alt_outlined,
                color: Colors.white,
                size: 21,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Un joueur manquant ?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Organisez votre prochain match et invitez les joueurs de votre quartier.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onCreate,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF086A83),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline, size: 20),
              label: const Text(
                'Créer un match',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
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
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withOpacity(0.035),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 53,
                height: 53,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: look.bg,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  look.icon,
                  style: const TextStyle(fontSize: 26),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            '${formatDate(event.date)} · ${event.heureCourte}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.teal,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            event.lieu,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 9),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusChip(status: event.status),
                  const SizedBox(height: 8),
                  Text(
                    '${event.participantsCount}/${event.maxParticipants}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                  const Text(
                    'joueurs',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.teal,
                    size: 17,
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

  const StatusChip({
    super.key,
    required this.status,
  });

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
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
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
