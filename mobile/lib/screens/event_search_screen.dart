import 'package:flutter/material.dart';

import '../models/event_search_filters.dart';
import '../models/event_summary.dart';
import '../models/sport.dart';
import '../services/event_search_service.dart';
import '../utils/formatters.dart';

/// US-33 — Mobile : recherche d'événements.
/// Filtres sport / dates / lieu identiques au web (US-14 à US-16),
/// pagination par chargement progressif (US-18) : la page suivante
/// est demandée quand on arrive en bas de la liste.
class EventSearchScreen extends StatefulWidget {
  final EventSearchService service;

  /// Ouvre le détail d'un événement (écran géré par l'équipe mobile).
  final void Function(EventSummary event)? onOpenEvent;

  const EventSearchScreen({super.key, required this.service, this.onOpenEvent});

  @override
  State<EventSearchScreen> createState() => _EventSearchScreenState();
}

class _EventSearchScreenState extends State<EventSearchScreen> {
  static const _teal = Color(0xFF006680);
  static const _ink = Color(0xFF131A2E);
  static const _muted = Color(0xFF5D6B82);
  static const _cyanSoft = Color(0xFFC8EEFB);
  static const _bg = Color(0xFFF6F6FF);

  final _scrollController = ScrollController();
  final _lieuController = TextEditingController();

  List<Sport> _sports = [];

  // Brouillon des filtres (formulaire) et filtres appliqués à la recherche.
  int? _draftSportId;
  DateTimeRange? _draftRange;
  EventSearchFilters _applied = EventSearchFilters.empty;

  final List<EventSummary> _events = [];
  int _nextPage = 0;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;
  String? _formError;

  // Empêche une réponse ancienne d'écraser une recherche plus récente.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadSports();
    _search(reset: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _lieuController.dispose();
    super.dispose();
  }

  Future<void> _loadSports() async {
    try {
      final sports = await widget.service.getSports();
      if (mounted) setState(() => _sports = sports);
    } catch (_) {
      // Le filtre sport reste vide ; la recherche fonctionne quand même.
    }
  }

  void _onScroll() {
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      _search();
    }
  }

  Future<void> _search({bool reset = false}) async {
    if (!reset && (_loading || !_hasMore)) return;

    final requestId = ++_requestId;
    final page = reset ? 0 : _nextPage;

    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _events.clear();
        _nextPage = 0;
        _hasMore = true;
      }
    });

    try {
      final result = await widget.service.search(_applied, page: page);
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _events.addAll(result.content);
        _total = result.totalElements;
        _nextPage = result.page + 1;
        _hasMore = !result.last && result.content.isNotEmpty;
      });
    } on ApiException catch (e) {
      if (mounted && requestId == _requestId) setState(() => _error = e.message);
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    final lieu = _lieuController.text.trim();
    if (lieu.length > 100) {
      setState(() => _formError = 'Le lieu recherché ne doit pas dépasser 100 caractères.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _formError = null;
      _applied = EventSearchFilters(
        sportId: _draftSportId,
        dateFrom: _draftRange?.start,
        dateTo: _draftRange?.end,
        lieu: lieu,
      );
    });
    _search(reset: true);
  }

  void _resetFilters() {
    FocusScope.of(context).unfocus();
    _lieuController.clear();
    setState(() {
      _draftSportId = null;
      _draftRange = null;
      _formError = null;
      _applied = EventSearchFilters.empty;
    });
    _search(reset: true);
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Le sélecteur d'intervalle garantit début ≤ fin (US-15) ;
    // un seul jour = même date de début et de fin.
    final range = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDateRange: _draftRange,
      helpText: 'Période recherchée',
      saveText: 'Valider',
    );

    if (range != null) setState(() => _draftRange = range);
  }

  String get _rangeLabel {
    final range = _draftRange;
    if (range == null) return 'Toutes les dates';
    if (DateUtils.isSameDay(range.start, range.end)) return 'Le ${formatShort(range.start)}';
    return 'Du ${formatShort(range.start)} au ${formatShort(range.end)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Rechercher des matchs'),
        backgroundColor: Colors.white,
        foregroundColor: _ink,
        elevation: 0.5,
      ),
      body: RefreshIndicator(
        onRefresh: () => _search(reset: true),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildFilters()),
            SliverToBoxAdapter(child: _buildSummary()),
            ..._buildResults(),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4E7F5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // US-14 : sport
          InputDecorator(
            decoration: _inputDecoration('Sport'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int?>(
                value: _draftSportId,
                isExpanded: true,
                isDense: true,
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('Tous les sports')),
                  ..._sports.map(
                    (sport) => DropdownMenuItem<int?>(
                      value: sport.id,
                      child: Text('${sportIcon(sport.name)}  ${sport.name}'),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _draftSportId = value),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // US-15 : dates
          InkWell(
            onTap: _pickDates,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: _inputDecoration('Dates').copyWith(
                suffixIcon: _draftRange == null
                    ? const Icon(Icons.calendar_month_outlined)
                    : IconButton(
                        tooltip: 'Effacer les dates',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _draftRange = null),
                      ),
              ),
              child: Text(_rangeLabel),
            ),
          ),
          const SizedBox(height: 12),

          // US-16 : lieu
          TextField(
            controller: _lieuController,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyFilters(),
            decoration: _inputDecoration('Lieu').copyWith(
              hintText: 'Ex : Menzah, Parc du Belvédère, Radès…',
              counterText: '',
              prefixIcon: const Icon(Icons.place_outlined),
            ),
          ),

          if (_formError != null) ...[
            const SizedBox(height: 8),
            Text(_formError!, style: const TextStyle(color: Color(0xFFB42318), fontWeight: FontWeight.w600)),
          ],

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _loading ? null : _applyFilters,
                  style: FilledButton.styleFrom(
                    backgroundColor: _teal,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Rechercher'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _resetFilters,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _teal,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Réinitialiser'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF8FAFF),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  Widget _buildSummary() {
    final showCount = _events.isNotEmpty || (!_loading && _error == null);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Text(
        showCount ? '$_total match${_total > 1 ? 's' : ''} trouvé${_total > 1 ? 's' : ''}' : 'Recherche en cours…',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: _ink),
      ),
    );
  }

  List<Widget> _buildResults() {
    // Erreur sans résultats affichés
    if (_error != null && _events.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _stateBox(
            icon: Icons.wifi_off,
            title: _error!,
            action: FilledButton(
              onPressed: () => _search(reset: true),
              style: FilledButton.styleFrom(backgroundColor: _teal),
              child: const Text('Réessayer'),
            ),
          ),
        ),
      ];
    }

    // Premier chargement
    if (_loading && _events.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }

    // Aucun résultat
    if (_events.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _stateBox(
            icon: Icons.search_off,
            title: 'Aucun match ne correspond à votre recherche.',
            subtitle: _applied.isEmpty ? null : 'Essayez un autre sport, d\'autres dates ou un lieu plus général.',
            action: _applied.isEmpty
                ? null
                : OutlinedButton(onPressed: _resetFilters, child: const Text('Réinitialiser les filtres')),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.separated(
          itemCount: _events.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _EventCard(
            event: _events[index],
            onTap: widget.onOpenEvent == null ? null : () => widget.onOpenEvent!(_events[index]),
          ),
        ),
      ),
      SliverToBoxAdapter(child: _buildListFooter()),
    ];
  }

  Widget _buildListFooter() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      // Erreur en chargeant la page suivante : on garde la liste et on propose de réessayer.
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(_error!, style: const TextStyle(color: Color(0xFFB42318))),
            TextButton(onPressed: _search, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    if (!_hasMore) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Fin des résultats', style: TextStyle(color: _muted))),
      );
    }
    // Liste trop courte pour défiler : bouton manuel.
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(child: TextButton(onPressed: _search, child: const Text('Charger plus'))),
    );
  }

  Widget _stateBox({required IconData icon, required String title, String? subtitle, Widget? action}) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFCBD5E4)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: _muted),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted)),
          ],
          if (action != null) ...[const SizedBox(height: 14), action],
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final EventSummary event;
  final VoidCallback? onTap;

  const _EventCard({required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final duration = formatDuration(event.dureeMinutes);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE4E7F5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _EventSearchScreenState._cyanSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(sportIcon(event.sport?.name), style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.titre,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _EventSearchScreenState._ink),
                    ),
                    const SizedBox(height: 4),
                    if (event.sport != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _EventSearchScreenState._cyanSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          event.sport!.name,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF00536A)),
                        ),
                      ),
                    const SizedBox(height: 6),
                    _line(Icons.place_outlined, event.lieu),
                    _line(
                      Icons.event_outlined,
                      '${formatDay(event.date)} à ${formatTime(event.heure)}${duration.isEmpty ? '' : ' · $duration'}',
                    ),
                    _line(Icons.groups_outlined, '${event.maxParticipants} joueurs max'),
                    if (event.creatorLogin != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Organisé par ${event.creatorLogin}',
                          style: const TextStyle(fontSize: 12, color: _EventSearchScreenState._muted),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 15, color: _EventSearchScreenState._muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13.5, color: Color(0xFF3D4A63))),
          ),
        ],
      ),
    );
  }
}
