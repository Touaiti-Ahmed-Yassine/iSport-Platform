import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_models.dart';
import '../services/auth_service.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.authService,
    this.onProfileUpdated,
    this.onLogout,
  });

  final UserModel user;
  final AuthService authService;
  final ValueChanged<UserModel>? onProfileUpdated;
  final Future<void> Function()? onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const int _maxPhotoSize = 2 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _loginController;
  late final TextEditingController _emailController;
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;

  late UserModel _user;

  StatisticsModel? _stats;
  Uint8List? _profilePhotoBytes;

  bool _editing = false;
  bool _saving = false;
  bool _loadingStats = true;
  bool _loggingOut = false;
  bool _changingPassword = false;
  bool _showPasswords = false;
  bool _loadingPhoto = true;

  String? _statsError;
  String? _passwordMessage;

  String get _photoStorageKey => 'isport_profile_photo_${_user.id}';

  @override
  void initState() {
    super.initState();

    _user = widget.user;

    _loginController = TextEditingController(text: _user.login);
    _emailController = TextEditingController(text: _user.email);

    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();

    _loadStats();
    _loadProfilePhoto();
  }

  @override
  void dispose() {
    _loginController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  Future<void> _loadProfilePhoto() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedPhoto = preferences.getString(_photoStorageKey);

      if (!mounted) return;

      Uint8List? decodedPhoto;

      if (savedPhoto != null && savedPhoto.isNotEmpty) {
        try {
          decodedPhoto = base64Decode(savedPhoto);
        } catch (_) {
          await preferences.remove(_photoStorageKey);
        }
      }

      setState(() {
        _profilePhotoBytes = decodedPhoto;
        _loadingPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() => _loadingPhoto = false);
    }
  }

  Future<void> _pickProfilePhoto() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );

      if (image == null || !mounted) return;

      final imageSize = await image.length();

      if (imageSize > _maxPhotoSize) {
        _showPhotoMessage(
          'La photo ne doit pas dépasser 2 Mo.',
          isError: true,
        );
        return;
      }

      final bytes = await image.readAsBytes();

      if (bytes.isEmpty) {
        _showPhotoMessage(
          'Impossible de lire cette image.',
          isError: true,
        );
        return;
      }

      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _photoStorageKey,
        base64Encode(bytes),
      );

      if (!mounted) return;

      if (!saved) {
        _showPhotoMessage(
          'Impossible de sauvegarder la photo.',
          isError: true,
        );
        return;
      }

      setState(() => _profilePhotoBytes = bytes);

      _showPhotoMessage('Photo de profil mise à jour.');
    } catch (_) {
      if (!mounted) return;

      _showPhotoMessage(
        'Impossible de sélectionner cette photo.',
        isError: true,
      );
    }
  }

  Future<void> _removeProfilePhoto() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_photoStorageKey);

      if (!mounted) return;

      setState(() => _profilePhotoBytes = null);

      _showPhotoMessage('Photo de profil supprimée.');
    } catch (_) {
      if (!mounted) return;

      _showPhotoMessage(
        'Impossible de supprimer la photo.',
        isError: true,
      );
    }
  }

  void _showPhotoMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.teal,
      ),
    );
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

  Future<void> _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _changingPassword = true;
      _passwordMessage = null;
    });

    try {
      await widget.authService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmNewPassword: _confirmPasswordController.text,
      );

      if (!mounted) return;

      setState(() {
        _changingPassword = false;
        _passwordMessage = 'Mot de passe modifié avec succès.';
      });

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mot de passe modifié avec succès.'),
          backgroundColor: AppColors.teal,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() => _changingPassword = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.danger,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _changingPassword = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Une erreur est survenue lors du changement de mot de passe.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _resetPasswordForm() {
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    _passwordFormKey.currentState?.reset();

    setState(() {
      _showPasswords = false;
      _passwordMessage = null;
    });
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text(
          'Voulez-vous vraiment vous déconnecter ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted || widget.onLogout == null) {
      return;
    }

    setState(() => _loggingOut = true);

    try {
      await widget.onLogout!();
    } catch (_) {
      if (!mounted) return;

      setState(() => _loggingOut = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de se déconnecter. Réessayez.'),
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
            _buildPasswordSection(),
            const SizedBox(height: 28),
            _buildStatisticsSection(),
            if (widget.onLogout != null) ...[
              const SizedBox(height: 36),
              _buildLogoutButton(),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _loggingOut ? null : _confirmLogout,
        icon: _loggingOut
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.logout),
        label: Text(
          _loggingOut ? 'Déconnexion...' : 'Déconnexion',
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildIdentityCard() {
    final initial = _user.login.isNotEmpty ? _user.login[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 42,
            backgroundColor: Colors.white,
            backgroundImage: _profilePhotoBytes != null
                ? MemoryImage(_profilePhotoBytes!)
                : null,
            child: _loadingPhoto
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.teal,
                    ),
                  )
                : _profilePhotoBytes == null
                    ? Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.teal,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : null,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: _loadingPhoto ? null : _pickProfilePhoto,
                icon: const Icon(
                  Icons.camera_alt_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                label: const Text(
                  'Changer la photo',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              if (_profilePhotoBytes != null)
                TextButton.icon(
                  onPressed: _loadingPhoto ? null : _removeProfilePhoto,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'Supprimer',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
          const Text(
            'Image JPG, PNG ou autre format image — 2 Mo maximum',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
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
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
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

              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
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

  Widget _buildPasswordSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sécurité du compte',
          style: TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Form(
            key: _passwordFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Modifier mon mot de passe',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Choisissez un nouveau mot de passe pour sécuriser votre compte.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _currentPasswordController,
                  enabled: !_changingPassword,
                  obscureText: !_showPasswords,
                  autofillHints: const [AutofillHints.password],
                  decoration: const InputDecoration(
                    labelText: 'Mot de passe actuel',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Saisissez votre mot de passe actuel.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _newPasswordController,
                  enabled: !_changingPassword,
                  obscureText: !_showPasswords,
                  decoration: const InputDecoration(
                    labelText: 'Nouveau mot de passe',
                    prefixIcon: Icon(Icons.lock_reset),
                  ),
                  validator: (value) {
                    final password = value ?? '';

                    if (password.isEmpty) {
                      return 'Saisissez un nouveau mot de passe.';
                    }

                    if (password.length < 8 || password.length > 100) {
                      return 'Entre 8 et 100 caractères.';
                    }

                    if (!RegExp(r'[A-Z]').hasMatch(password)) {
                      return 'Ajoutez au moins une majuscule.';
                    }

                    if (!RegExp(r'[a-z]').hasMatch(password)) {
                      return 'Ajoutez au moins une minuscule.';
                    }

                    if (!RegExp(r'[0-9]').hasMatch(password)) {
                      return 'Ajoutez au moins un chiffre.';
                    }

                    if (password == _currentPasswordController.text) {
                      return 'Choisissez un mot de passe différent.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirmPasswordController,
                  enabled: !_changingPassword,
                  obscureText: !_showPasswords,
                  decoration: const InputDecoration(
                    labelText: 'Confirmer le nouveau mot de passe',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Confirmez votre nouveau mot de passe.';
                    }

                    if (value != _newPasswordController.text) {
                      return 'Les mots de passe ne correspondent pas.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Afficher les mots de passe',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: _showPasswords,
                  onChanged: _changingPassword
                      ? null
                      : (value) {
                          setState(() {
                            _showPasswords = value ?? false;
                          });
                        },
                ),
                if (_passwordMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _passwordMessage!,
                    style: const TextStyle(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                GradientButton(
                  label: 'Modifier le mot de passe',
                  icon: Icons.security,
                  loading: _changingPassword,
                  onPressed: _changingPassword ? null : _changePassword,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _changingPassword ? null : _resetPasswordForm,
                  child: const Text('Réinitialiser les champs'),
                ),
              ],
            ),
          ),
        ),
      ],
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
          const Icon(
            Icons.cloud_off_outlined,
            color: AppColors.muted,
            size: 32,
          ),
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
      _StatItem(
        'Créés',
        stats.eventsCreated,
        Icons.add_circle_outline,
        AppColors.teal,
        AppColors.cyanSoft,
      ),
      _StatItem(
        'Rejoints',
        stats.eventsJoined,
        Icons.group_outlined,
        AppColors.blue,
        AppColors.lav,
      ),
      _StatItem(
        'À venir',
        stats.upcomingEvents,
        Icons.event_available_outlined,
        AppColors.limeInk,
        AppColors.limeSoft,
      ),
      _StatItem(
        'Terminés',
        stats.completedEvents,
        Icons.check_circle_outline,
        AppColors.teal,
        AppColors.cyanSoft,
      ),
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
