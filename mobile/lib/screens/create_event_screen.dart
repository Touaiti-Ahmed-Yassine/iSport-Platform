import 'package:flutter/material.dart';
import '../models/event.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../utils/format.dart';

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _titre = TextEditingController();
  final _lieu = TextEditingController();

  List<Sport> _sports = [];
  bool _loadingSports = true;
  int? _sportId;
  DateTime? _date;
  TimeOfDay? _time;
  int _duree = 90;
  int _max = 10;

  Map<String, String> _errors = {};
  String _submitError = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadSports();
  }

  @override
  void dispose() {
    _titre.dispose();
    _lieu.dispose();
    super.dispose();
  }

  Future<void> _loadSports() async {
    try {
      final s = await ApiService.getSports();
      if (mounted) setState(() => _sports = s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _submitError = e.message);
    } finally {
      if (mounted) setState(() => _loadingSports = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  // Mêmes validations que le web (CreateEvent.jsx)
  Map<String, String> _validate() {
    final errors = <String, String>{};
    if (_titre.text.trim().isEmpty) errors['titre'] = 'Le titre est obligatoire';
    if (_sportId == null) errors['sport'] = 'Choisis un sport';
    if (_lieu.text.trim().isEmpty) errors['lieu'] = 'Le lieu est obligatoire';
    if (_date == null) errors['date'] = 'La date est obligatoire';
    if (_time == null) errors['heure'] = "L'heure est obligatoire";
    if (_date != null && _time != null) {
      final start = DateTime(
          _date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
      if (!start.isAfter(DateTime.now())) {
        errors['date'] = "La date et l'heure doivent être dans le futur";
      }
    }
    if (_max < 1) errors['max'] = 'Au moins 1 joueur';
    return errors;
  }

  Future<void> _submit() async {
    setState(() => _submitError = '');
    final errors = _validate();
    setState(() => _errors = errors);
    if (errors.isNotEmpty) return;

    setState(() => _submitting = true);
    try {
      await ApiService.createEvent(
        titre: _titre.text.trim(),
        sportId: _sportId!,
        date: toIsoDate(_date!),
        heure: '${two(_time!.hour)}:${two(_time!.minute)}',
        dureeMinutes: _duree,
        lieu: _lieu.text.trim(),
        maxParticipants: _max,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _submitError = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un match')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('1', 'TITRE DU MATCH', [
            TextField(
              controller: _titre,
              decoration: const InputDecoration(hintText: 'Ex : Pickup Game du samedi'),
            ),
            _err('titre'),
          ]),
          _section('2', 'CHOISIR LE SPORT', [
            if (_loadingSports) const LinearProgressIndicator(),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _sports.map((s) {
                final selected = _sportId == s.id;
                return ChoiceChip(
                  label: Text('${sportLook(s.name).icon} ${s.name}'),
                  selected: selected,
                  selectedColor: AppColors.cyanSoft,
                  onSelected: (_) => setState(() => _sportId = s.id),
                );
              }).toList(),
            ),
            _err('sport'),
          ]),
          _section('3', 'DATE ET HEURE', [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(_date == null ? 'Date' : formatDate(toIsoDate(_date!))),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule, size: 18),
                  label: Text(_time == null
                      ? 'Heure'
                      : '${two(_time!.hour)}:${two(_time!.minute)}'),
                ),
              ],
            ),
            _err('date'),
            _err('heure'),
          ]),
          _section('4', 'DURÉE', [
            Wrap(
              spacing: 8,
              children: [
                for (final m in [60, 90, 120])
                  ChoiceChip(
                    label: Text(formatDuration(m)),
                    selected: _duree == m,
                    selectedColor: AppColors.cyanSoft,
                    onSelected: (_) => setState(() => _duree = m),
                  ),
              ],
            ),
          ]),
          _section('5', 'LIEU', [
            TextField(
              controller: _lieu,
              decoration: const InputDecoration(hintText: 'Ex : Stade municipal, Sousse'),
            ),
            _err('lieu'),
          ]),
          _section('6', 'NOMBRE DE JOUEURS', [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _max > 1 ? () => setState(() => _max--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text('$_max',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _max++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            _err('max'),
          ]),
          if (_submitError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_submitError, style: const TextStyle(color: AppColors.danger)),
            ),
          GradientButton(
            label: 'Publier le match',
            icon: Icons.check,
            loading: _submitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _err(String key) => _errors[key] == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_errors[key]!,
              style: const TextStyle(color: AppColors.danger, fontSize: 13)),
        );

  Widget _section(String step, String title, List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: Color(0xFFDBE4FF), shape: BoxShape.circle),
                  child: Text(step,
                      style: const TextStyle(
                          color: Color(0xFF2563EB),
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 10),
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6)),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );
}
