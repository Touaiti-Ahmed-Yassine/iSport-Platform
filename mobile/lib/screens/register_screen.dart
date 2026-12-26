import 'dart:ui' show PathMetric, Tangent;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/auth_models.dart';
import '../services/auth_service.dart';

// Palette iSport « soir de match ».
const Color _night = Color(0xFF071A29);
const Color _navy = Color(0xFF102C40);
const Color _volt = Color(0xFFD8FF00);
const Color _chalk = Color(0xFFF7FAFC);
const Color _muted = Color(0xFF9DB3C4);
const Color _coral = Color(0xFFFF8F87);

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.authService,
  });

  final AuthService authService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final _formKey = GlobalKey<FormState>();
  final _loginController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _submitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _loginController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final UserModel createdUser = await widget.authService.register(
        login: _loginController.text,
        email: _emailController.text,
        password: _passwordController.text,
        confirmPassword: _confirmPasswordController.text,
      );

      if (!mounted) return;
      Navigator.of(context).pop(createdUser);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Une erreur inattendue est survenue.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _StadiumShell(form: _buildForm());
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SpeedStripes(),
          const SizedBox(height: 14),
          const Text(
            'Créer un compte iSport',
            style: TextStyle(
              color: _chalk,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Rejoignez des événements sportifs près de chez vous.',
            style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 22),
          if (_errorMessage != null) ...[
            _NoticeBanner(
              message: _errorMessage!,
              icon: Icons.error_outline,
              color: _coral,
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: _loginController,
            enabled: !_submitting,
            textInputAction: TextInputAction.next,
            style: const TextStyle(color: _chalk, fontSize: 16),
            cursorColor: _volt,
            keyboardAppearance: Brightness.dark,
            decoration: _fieldDecoration(
              label: 'Login',
              icon: Icons.person_outline,
            ),
            validator: (value) {
              final trimmed = (value ?? '').trim();
              if (trimmed.isEmpty) {
                return 'Le login est obligatoire.';
              }
              if (trimmed.length < 3 || trimmed.length > 50) {
                return 'Le login doit contenir entre 3 et 50 caractères.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            enabled: !_submitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            style: const TextStyle(color: _chalk, fontSize: 16),
            cursorColor: _volt,
            keyboardAppearance: Brightness.dark,
            decoration: _fieldDecoration(
              label: 'Email',
              icon: Icons.alternate_email,
            ),
            validator: (value) {
              final trimmed = (value ?? '').trim();
              if (trimmed.isEmpty) {
                return "L'email est obligatoire.";
              }
              if (!_emailRegex.hasMatch(trimmed)) {
                return 'Email invalide.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passwordController,
            enabled: !_submitting,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            style: const TextStyle(color: _chalk, fontSize: 16),
            cursorColor: _volt,
            keyboardAppearance: Brightness.dark,
            decoration: _fieldDecoration(
              label: 'Mot de passe',
              icon: Icons.lock_outline,
              suffix: _visibilityToggle(
                obscured: _obscurePassword,
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            validator: (value) {
              final raw = value ?? '';
              if (raw.trim().isEmpty) {
                return 'Le mot de passe est obligatoire.';
              }
              if (raw.length < 8) {
                return 'Le mot de passe doit contenir au moins 8 caractères.';
              }
              if (raw.length > 100) {
                return 'Le mot de passe ne doit pas dépasser 100 caractères.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            enabled: !_submitting,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            style: const TextStyle(color: _chalk, fontSize: 16),
            cursorColor: _volt,
            keyboardAppearance: Brightness.dark,
            decoration: _fieldDecoration(
              label: 'Confirmer le mot de passe',
              icon: Icons.lock_outline,
              suffix: _visibilityToggle(
                obscured: _obscureConfirmPassword,
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
              ),
            ),
            validator: (value) {
              final raw = value ?? '';
              if (raw.trim().isEmpty) {
                return 'La confirmation est obligatoire.';
              }
              if (raw != _passwordController.text) {
                return 'Les mots de passe ne correspondent pas.';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          _KickoffButton(
            submitting: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: _volt,
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('Déjà un compte ? Se connecter'),
          ),
        ],
      ),
    );
  }

  Widget _visibilityToggle({
    required bool obscured,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip:
          obscured ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
      color: _muted,
      onPressed: onPressed,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(18),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(4),
        ),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _muted),
      floatingLabelStyle: const TextStyle(
        color: _volt,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icon),
      prefixIconColor: _muted,
      suffixIcon: suffix,
      filled: true,
      fillColor: _navy,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      enabledBorder: border(const Color(0xFF2A4C66)),
      disabledBorder: border(const Color(0xFF1C374C)),
      focusedBorder: border(_volt, 2),
      errorBorder: border(_coral),
      focusedErrorBorder: border(_coral, 2),
      errorStyle: const TextStyle(color: _coral),
      errorMaxLines: 3,
    );
  }
}

/// Mise en page : stade + formulaire, en une ou deux colonnes.
class _StadiumShell extends StatefulWidget {
  const _StadiumShell({required this.form});

  final Widget form;

  @override
  State<_StadiumShell> createState() => _StadiumShellState();
}

class _StadiumShellState extends State<_StadiumShell>
    with SingleTickerProviderStateMixin {
  // Animation jouée une seule fois : les projecteurs s'allument.
  late final AnimationController _controller;
  late final Animation<double> _formOpacity;
  late final Animation<Offset> _formOffset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _formOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.6, curve: Curves.easeOut),
    );
    _formOffset = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.65, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboardOpen = media.viewInsets.bottom > 0;
    final topInset = media.padding.top;
    final canPop = Navigator.of(context).canPop();

    final form = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: FadeTransition(
          opacity: _formOpacity,
          child: SlideTransition(position: _formOffset, child: widget.form),
        ),
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _night,
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 840) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _Hero(
                        progress: _controller,
                        topInset: topInset,
                        compact: false,
                        canPop: canPop,
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(
                            40,
                            topInset + 24,
                            40,
                            24,
                          ),
                          child: form,
                        ),
                      ),
                    ),
                  ],
                );
              }

              final compact = keyboardOpen || constraints.maxHeight < 580;
              final heroHeight = compact
                  ? topInset + 76
                  : (constraints.maxHeight * 0.30).clamp(230.0, 280.0);

              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      height: heroHeight,
                      child: _Hero(
                        progress: _controller,
                        topInset: topInset,
                        compact: compact,
                        canPop: canPop,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                      child: form,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.progress,
    required this.topInset,
    required this.compact,
    required this.canPop,
  });

  final Animation<double> progress;
  final double topInset;
  final bool compact;
  final bool canPop;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: CustomPaint(
        painter: _StadiumPainter(progress),
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, topInset + 16, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 48,
                child: FittedBox(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canPop) const BackButton(color: _chalk),
                      Transform(
                        transform: Matrix4.skewX(-0.18),
                        alignment: Alignment.center,
                        child: Container(
                          width: 40,
                          height: 40,
                          color: _volt,
                          child: const Icon(
                            Icons.sports_soccer,
                            color: _navy,
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'iSport Platform',
                        style: TextStyle(
                          color: _chalk,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: compact
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.bottomLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: SizedBox(
                            width: 340,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  "Rejoignez\nl'équipe.",
                                  style: TextStyle(
                                    color: _chalk,
                                    fontSize: 46,
                                    height: 1.0,
                                    fontWeight: FontWeight.w900,
                                    fontStyle: FontStyle.italic,
                                    letterSpacing: -1.5,
                                    shadows: [
                                      Shadow(color: _night, blurRadius: 18),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stade dessiné en code : ciel, projecteurs, terrain et trajectoire du ballon.
class _StadiumPainter extends CustomPainter {
  _StadiumPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final lights = Curves.easeOut.transform(
      (progress.value / 0.55).clamp(0.0, 1.0),
    );

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A2234), Color(0xFF1B4560), _night],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    _paintPitch(canvas, size);
    _paintFloodlight(canvas, size, Offset(w * 0.62, h * 0.14), lights);
    _paintFloodlight(canvas, size, Offset(w * 0.92, h * 0.10), lights);
    _paintTrajectory(canvas, size);

    // Fondu vers le fond du formulaire.
    final fade = Rect.fromLTRB(0, h * 0.62, w, h);
    canvas.drawRect(
      fade,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00071A29), _night],
        ).createShader(fade),
    );
  }

  void _paintPitch(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final horizon = h * 0.52;
    final depth = h - horizon;

    final pitch = Path()
      ..moveTo(w * 0.14, horizon)
      ..lineTo(w * 0.86, horizon)
      ..lineTo(w * 1.3, h)
      ..lineTo(-w * 0.3, h)
      ..close();

    canvas.save();
    canvas.clipPath(pitch);
    canvas.drawPaint(Paint()..color = const Color(0xFF0D4A42));

    // Bandes de tonte, plus larges vers le premier plan.
    final stripe = Paint()..color = const Color(0xFF12594A);
    for (var i = 0; i < 8; i += 2) {
      final top = horizon + depth * (i * i) / 64;
      final bottom = horizon + depth * ((i + 1) * (i + 1)) / 64;
      canvas.drawRect(Rect.fromLTRB(0, top, w, bottom), stripe);
    }
    canvas.restore();

    final line = Paint()
      ..color = _chalk.withAlpha(90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final middle = horizon + depth * 0.42;

    canvas.drawPath(pitch, line);
    canvas.drawLine(Offset(0, middle), Offset(w, middle), line);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, middle),
        width: w * 0.42,
        height: depth * 0.38,
      ),
      line,
    );
  }

  void _paintFloodlight(Canvas canvas, Size size, Offset lamp, double power) {
    final w = size.width;
    final h = size.height;

    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy)
      ..lineTo(lamp.dx - w * 0.52, h)
      ..lineTo(lamp.dx - w * 0.08, h)
      ..close();

    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _chalk.withAlpha((75 * power).round()),
            _chalk.withAlpha(0),
          ],
        ).createShader(Rect.fromLTRB(0, lamp.dy, w, h))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    canvas.drawCircle(
      lamp,
      26,
      Paint()
        ..color = _chalk.withAlpha((110 * power).round())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    final bulb = Paint()..color = _chalk.withAlpha(60 + (195 * power).round());
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawCircle(
          lamp + Offset((col - 1) * 9.0, row * 9.0 - 4),
          3,
          bulb,
        );
      }
    }
  }

  void _paintTrajectory(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final flight = Curves.easeInOutCubic.transform(
      ((progress.value - 0.25) / 0.75).clamp(0.0, 1.0),
    );
    if (flight == 0) return;

    final path = Path()
      ..moveTo(w * 0.40, h * 0.46)
      ..quadraticBezierTo(w * 0.62, h * 0.10, w * 0.86, h * 0.40);
    final PathMetric metric = path.computeMetrics().first;
    final distance = metric.length * flight;

    canvas.drawPath(
      metric.extractPath(0, distance),
      Paint()
        ..color = _volt
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3,
    );

    final Tangent? tangent = metric.getTangentForOffset(distance);
    if (tangent == null) return;

    canvas.drawCircle(
      tangent.position,
      16,
      Paint()
        ..color = _volt.withAlpha(120)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawCircle(tangent.position, 8, Paint()..color = _volt);
  }

  @override
  bool shouldRepaint(_StadiumPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SpeedStripes extends StatelessWidget {
  const _SpeedStripes();

  @override
  Widget build(BuildContext context) {
    return Transform(
      transform: Matrix4.skewX(-0.5),
      child: Row(
        children: [
          Container(width: 44, height: 5, color: _volt),
          const SizedBox(width: 5),
          Container(width: 14, height: 5, color: _volt.withAlpha(160)),
          const SizedBox(width: 5),
          Container(width: 6, height: 5, color: _volt.withAlpha(90)),
        ],
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.message,
    required this.icon,
    required this.color,
  });

  final String message;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withAlpha(28),
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: color, height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KickoffButton extends StatelessWidget {
  const _KickoffButton({required this.submitting, required this.onPressed});

  final bool submitting;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _volt,
        foregroundColor: _night,
        disabledBackgroundColor: _volt.withAlpha(170),
        disabledForegroundColor: _night,
        minimumSize: const Size.fromHeight(58),
        elevation: 8,
        shadowColor: _volt.withAlpha(120),
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
        ),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: submitting
            ? const SizedBox(
                key: ValueKey('loading'),
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _night,
                ),
              )
            : Row(
                key: const ValueKey('label'),
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Flexible(
                    child: Text(
                      "S'inscrire",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.sports_score, size: 22),
                ],
              ),
      ),
    );
  }
}
