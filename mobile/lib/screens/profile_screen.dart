import 'package:flutter/material.dart';

import '../models/auth_models.dart';
import '../services/auth_service.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.authService,
    this.onProfileUpdated,
  });

  final UserModel user;
  final AuthService authService;
  final ValueChanged<UserModel>? onProfileUpdated;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _loginController;
  late final TextEditingController _emailController;
  late UserModel _user;

  StatisticsModel? _stats;
  bool _editing = false;
  bool _saving = false;
  bool _loadingStats = true;
  String? _statsError;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loginController = TextEditingController(text: _user.login);
    _emailController = TextEditingController(text: _user.email);
    _loadStats();
  }

  @override
  void dispose() {
    _loginController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    setState(() {
      _loadingStats = true;
      _statsError = null;
    });

    try {
      final stats = await widget.authService.getMyStats();
      if (!mounted) return;

      setState(() {
        _stats = stats;
        _loadingStats = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _statsError = e.message;
        _loadingStats = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statsError = 'Impossible de charger les statistiques.';
        _loadingStats = false;
      });
    }
  }

  void _cancelEditing() {
    setState(() {
      _loginController.text = _user.login;
      _emailController.text = _user.email;
      _editing = false;
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    try {
      final updatedUser = await widget.authService.updateProfile(
        login: _loginController.text.trim(),
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      setState(() {
        _user = updatedUser;
        _editing = false;
        _saving = false;
      });

      widget.onProfileUpdated?.call(updatedUser);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil modifié avec succès.'),
          backgroundColor: AppColors.teal,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.danger,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Une erreur inattendue est survenue.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil'),
        actions: [
          IconButton(
            tooltip: 'Actualiser les statistiques',
            onPressed: _loadingStats ? null : _loadStats,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildIdentityCard(),
            const SizedBox(height: 24),
            _buildProfileSection(),
            const SizedBox(height: 28),
            _buildStatisticsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildIdentityCard() {
    final initial =
        _user.login.isNotEmpty ? _user.login[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.white,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.teal,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _user.login,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _user.email,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Text(
            'Membre #${_user.id}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Informations personnelles',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (!_editing)
              TextButton.icon(
                onPressed: () => setState(() => _editing = true),
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('Modifier'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: _editing ? _buildEditForm() : _buildReadOnlyProfile(),
        ),
      ],
    );
  }

  Widget _buildReadOnlyProfile() {
    return Column(
      children: [
        _infoRow(Icons.person_outline, 'Nom d’utilisateur', _user.login),
        const Divider(height: 24),
        _infoRow(Icons.email_outlined, 'Adresse email', _user.email),
      ],
    );
  }

  Widget _buildEditForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _loginController,
            enabled: !_saving,
            maxLength: 50,
            decoration: const InputDecoration(
              labelText: 'Nom d’utilisateur',
              prefixIcon: Icon(Icons.person_outline),
              counterText: '',
            ),
            validator: (value) {
              final login = value?.trim() ?? '';
              if (login.isEmpty) return 'Le login est obligatoire.';
              if (login.length < 3 || login.length > 50) {
                return 'Entre 3 et 50 caractères.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailController,
            enabled: !_saving,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Adresse email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isEmpty) return 'L’email est obligatoire.';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(email)) {
                return 'Adresse email invalide.';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: 'Enregistrer',
            icon: Icons.save_outlined,
            loading: _saving,
            onPressed: _saving ? null : _saveProfile,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _saving ? null : _cancelEditing,
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.teal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatisticsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mes statistiques',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        if (_loadingStats)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_statsError != null)
          _buildStatsError()
        else if (_stats != null)
          _buildStatsGrid(),
      ],
    );
  }

  Widget _buildStatsError() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined,
              color: AppColors.muted, size: 32),
          const SizedBox(height: 8),
          Text(
            _statsError!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _loadStats,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final stats = _stats!;

    final items = [
      _StatItem('Créés', stats.eventsCreated, Icons.add_circle_outline,
          AppColors.teal, AppColors.cyanSoft),
      _StatItem('Rejoints', stats.eventsJoined, Icons.group_outlined,
          AppColors.blue, AppColors.lav),
      _StatItem('À venir', stats.upcomingEvents,
          Icons.event_available_outlined, AppColors.limeInk,
          AppColors.limeSoft),
      _StatItem('Terminés', stats.completedEvents,
          Icons.check_circle_outline, AppColors.teal, AppColors.cyanSoft),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: item.background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(item.icon, color: item.color, size: 22),
              ),
              const Spacer(),
              Text(
                '${item.value}',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                item.label,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatItem {
  const _StatItem(
    this.label,
    this.value,
    this.icon,
    this.color,
    this.background,
  );

  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;
}
