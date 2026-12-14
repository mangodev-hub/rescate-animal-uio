import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/domain/validators.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/pwa/pwa_install.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/huellas_mascot.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/register_user.dart';
import '../../domain/usecases/social_login.dart';
import '../controllers/session_controller.dart';
import '../user_role_ui.dart';
import '../widgets/account_options_sheet.dart';
import '../widgets/google_sign_in_button.dart';

enum _AuthMode { login, register, forgot }

/// RF01 (HU01): inicio de sesión / registro con rol, y vista «Mi cuenta».
class AuthPage extends StatelessWidget {
  const AuthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return PageBackground(
      child: SingleChildScrollView(
        padding: pageScrollPadding(context),
        child: ResponsiveCenter(
          maxWidth: 520,
          child: session.isLoggedIn
              ? _AccountView(user: session.user!)
              : const _AuthForm(),
        ),
      ),
    );
  }
}

class _AuthForm extends StatefulWidget {
  const _AuthForm();

  @override
  State<_AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<_AuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _zone = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  _AuthMode _mode = _AuthMode.login;
  UserRole _role = UserRole.ciudadano;
  bool _rememberMe = true;
  bool _obscure = true;
  bool _loading = false;
  String? _feedback;
  bool _feedbackIsError = false;

  /// RF01: la cuenta existe pero falta confirmar el correo → «Reenviar correo».
  bool _offerResend = false;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(_onMascotInputChange);
    _passwordFocus.addListener(_onMascotInputChange);
    _email.addListener(_onMascotInputChange);
  }

  void _onMascotInputChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _emailFocus
      ..removeListener(_onMascotInputChange)
      ..dispose();
    _passwordFocus
      ..removeListener(_onMascotInputChange)
      ..dispose();
    _email.removeListener(_onMascotInputChange);
    for (final c in [_name, _email, _password, _phone, _zone]) {
      c.dispose();
    }
    super.dispose();
  }

  void _setMode(_AuthMode mode) => setState(() {
    _mode = mode;
    _feedback = null;
    _offerResend = false;
  });

  /// Ejecuta una acción de cuenta. Mientras corre, los botones quedan
  /// deshabilitados (`_loading`), así que no se envía dos veces.
  Future<Result<String?>?> _run(
    Future<Result<String?>> Function() action,
  ) async {
    if (_loading) return null;
    setState(() {
      _loading = true;
      _feedback = null;
      _offerResend = false;
    });
    final result = await action();
    if (!mounted) return result;
    setState(() {
      _loading = false;
      _feedbackIsError = !result.isOk;
      _offerResend = result.failureOrNull is EmailNotConfirmedFailure;
      _feedback = result.fold((failure) => failure.message, (m) => m);
    });
    return result;
  }

  Future<void> _resendConfirmation() async {
    final session = context.read<SessionController>();
    final result = await _run(
      () => session.resendConfirmation(_email.text.trim()),
    );
    if (mounted && result != null && result.isOk) {
      setState(() => _offerResend = true);
    }
  }

  /// RF01: Google / Facebook. En «Crear cuenta» se usa el rol elegido; un
  /// rescatista o fundación debe completar antes teléfono y zona de atención.
  Future<void> _socialLogin(SocialProvider provider) async {
    if (_loading) return;
    final registering = _mode == _AuthMode.register;
    final role = registering ? _role : UserRole.ciudadano;
    if (role.requiresVerification &&
        !hasValidContactDetails(_phone.text, _zone.text)) {
      setState(() {
        _feedbackIsError = true;
        _feedback = contactDetailsRequiredMessage;
      });
      return;
    }
    final session = context.read<SessionController>();
    await _run(
      () => session.socialLogin(
        SocialLoginParams(
          provider: provider,
          role: role,
          phone: _phone.text,
          coverageZone: _zone.text,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final session = context.read<SessionController>();
    final email = _email.text.trim();
    switch (_mode) {
      case _AuthMode.login:
        await _run(
          () => session.login(email, _password.text, rememberMe: _rememberMe),
        );
      case _AuthMode.register:
        final result = await _run(
          () => session.register(
            RegisterParams(
              name: _name.text,
              email: email,
              password: _password.text,
              role: _role,
              phone: _phone.text,
              coverageZone: _zone.text,
            ),
          ),
        );
        // RF01: falta confirmar el correo → se vuelve a «Ingresar» con el aviso.
        if (mounted && result != null && result.isOk && !session.isLoggedIn) {
          setState(() {
            _mode = _AuthMode.login;
            _password.clear();
            _offerResend = true;
          });
        }
      case _AuthMode.forgot:
        await _run(() => session.forgotPassword(email));
    }
  }

  void _fillDemo(String email) => setState(() {
    _mode = _AuthMode.login;
    _email.text = email;
    // Solo existe si se compiló con --dart-define=DEMO_PASSWORD (demo local).
    _password.text = AppConfig.demoPassword;
    _feedback = null;
    _offerResend = false;
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sessionError = context.select<SessionController, String?>(
      (s) => s.authError,
    );
    final bannerMessage = _feedback ?? sessionError;
    final bannerIsError = _feedback != null ? _feedbackIsError : true;
    final (title, subtitle) = switch (_mode) {
      _AuthMode.login => (
        'Hola de nuevo',
        'Inicia sesión para seguir tus casos y alertas.',
      ),
      _AuthMode.register => (
        'Crea tu cuenta',
        'Elige cómo quieres ayudar a los animales de Quito.',
      ),
      _AuthMode.forgot => (
        'Recupera tu acceso',
        'Te enviaremos instrucciones a tu correo.',
      ),
    };

    final MascotMood mascotMood;
    if (_passwordFocus.hasFocus && _mode != _AuthMode.forgot) {
      mascotMood = _obscure ? MascotMood.coveringEyes : MascotMood.peeking;
    } else if (bannerMessage != null && bannerIsError) {
      mascotMood = MascotMood.sad;
    } else if (bannerMessage != null && !bannerIsError) {
      mascotMood = MascotMood.happy;
    } else if (_mode == _AuthMode.forgot) {
      mascotMood = MascotMood.curious;
    } else {
      mascotMood = MascotMood.idle;
    }

    final lookOffset = _emailFocus.hasFocus
        ? ((_email.text.length / 24.0).clamp(0.0, 1.0) * 1.5 - 0.75)
        : 0.0;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandWordmark(size: 24)),
          const SizedBox(height: 10),
          const Center(
            child: StatusTag(
              label: 'Rescatistas verificados en Quito',
              icon: Icons.verified_user_outlined,
              color: AppColors.leaf,
              background: AppColors.leafSoft,
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: HuellasMascot(
              mood: mascotMood,
              lookOffset: lookOffset,
              size: 88,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineLarge,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.atkinsonHyperlegibleNext(
              color: AppColors.muted,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 24),

          if (_mode == _AuthMode.register) ...[
            const SectionLabel('¿Cómo participarás?'),
            const SizedBox(height: 10),
            _RoleSelector(
              value: _role,
              onChanged: (r) => setState(() => _role = r),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: _role == UserRole.fundacion
                    ? 'Nombre de la fundación'
                    : 'Nombre completo',
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? 'Ingresa tu nombre.'
                  : null,
            ),
            const SizedBox(height: 14),
          ],

          TextFormField(
            controller: _email,
            focusNode: _emailFocus,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              hintText: 'Correo electrónico',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
            validator: (v) {
              final value = v?.trim() ?? '';
              return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
                  ? null
                  : 'Ingresa un correo válido.';
            },
          ),

          if (_mode != _AuthMode.forgot) ...[
            const SizedBox(height: 14),
            TextFormField(
              controller: _password,
              focusNode: _passwordFocus,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'Contraseña',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? 'Mostrar contraseña'
                      : 'Ocultar contraseña',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Ingresa tu contraseña.';
                if (_mode == _AuthMode.register &&
                    v.length < passwordMinLength) {
                  return 'Usa al menos $passwordMinLength caracteres.';
                }
                return null;
              },
            ),
          ],

          if (_mode == _AuthMode.register && _role.requiresVerification) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.warm,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppColors.warmLine),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.terracottaDeep,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tu cuenta quedará pendiente de verificación hasta que validemos tus datos.',
                          style: GoogleFonts.atkinsonHyperlegibleNext(
                            color: AppColors.terracottaDeep,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'Teléfono de contacto',
                      prefixIcon: Icon(Icons.phone_outlined),
                      fillColor: AppColors.surface,
                    ),
                    validator: (v) => (v == null || v.trim().length < 7)
                        ? 'El teléfono es obligatorio para tu rol.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _zone,
                    decoration: const InputDecoration(
                      hintText: 'Zona de atención (ej. Norte - La Carolina)',
                      prefixIcon: Icon(Icons.map_outlined),
                      fillColor: AppColors.surface,
                    ),
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'La zona de atención es obligatoria.'
                        : null,
                  ),
                ],
              ),
            ),
          ],

          if (_mode == _AuthMode.login) ...[
            const SizedBox(height: 10),
            // Wrap: en pantallas estrechas el enlace baja a otra línea.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 28,
                      child: Checkbox(
                        value: _rememberMe,
                        onChanged: (v) =>
                            setState(() => _rememberMe = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => setState(() => _rememberMe = !_rememberMe),
                      child: Text(
                        'Recordarme',
                        style: GoogleFonts.atkinsonHyperlegibleNext(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => _setMode(_AuthMode.forgot),
                  style: TextButton.styleFrom(foregroundColor: AppColors.anil),
                  child: Text(
                    '¿Olvidaste tu contraseña?',
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (bannerMessage != null) ...[
            const SizedBox(height: 12),
            NoticeBanner(
              message: bannerMessage,
              type: bannerIsError ? NoticeType.error : NoticeType.success,
            ),
          ],

          if (_offerResend && _mode == _AuthMode.login) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loading ? null : _resendConfirmation,
              icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
              style: TextButton.styleFrom(foregroundColor: AppColors.anil),
              label: const Text(
                '¿No te llegó? Reenviar correo de confirmación',
              ),
            ),
          ],

          const SizedBox(height: 20),
          PrimaryButton(
            label: switch (_mode) {
              _AuthMode.login => 'Ingresar',
              _AuthMode.register => 'Crear cuenta',
              _AuthMode.forgot => 'Enviar instrucciones',
            },
            loading: _loading,
            onPressed: _submit,
          ),

          if (_mode == _AuthMode.forgot) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => _setMode(_AuthMode.login),
              child: const Text('Volver a iniciar sesión'),
            ),
          ] else ...[
            const SizedBox(height: 26),
            const OrDivider(text: 'O continúa con'),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GoogleSignInButton(
                    onPressed: _loading
                        ? null
                        : () => _socialLogin(SocialProvider.google),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FacebookSignInButton(
                    onPressed: _loading
                        ? null
                        : () => _socialLogin(SocialProvider.facebook),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _mode == _AuthMode.login
                      ? '¿No tienes cuenta?'
                      : '¿Ya tienes cuenta?',
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    color: AppColors.muted,
                    fontSize: 14,
                  ),
                ),
                TextButton(
                  onPressed: () => _setMode(
                    _mode == _AuthMode.login
                        ? _AuthMode.register
                        : _AuthMode.login,
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppColors.anil),
                  child: Text(
                    _mode == _AuthMode.login ? 'Regístrate' : 'Inicia sesión',
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (_mode == _AuthMode.login && AppConfig.showDemoAccounts) ...[
            const SizedBox(height: 12),
            _DemoAccounts(onPick: _fillDemo),
          ],
        ],
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({required this.value, required this.onChanged});

  final UserRole value;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    const options = [
      (UserRole.ciudadano, Icons.person_rounded),
      (UserRole.rescatista, Icons.health_and_safety_rounded),
      (UserRole.fundacion, Icons.home_work_rounded),
    ];
    return Row(
      children: [
        for (final (role, icon) in options) ...[
          Expanded(
            child: _SelectableTile(
              selected: value == role,
              onTap: () => onChanged(role),
              icon: icon,
              title: role.label,
              subtitle: role.hint,
            ),
          ),
          if (role != options.last.$1) const SizedBox(width: 10),
        ],
      ],
    );
  }
}

class _SelectableTile extends StatelessWidget {
  const _SelectableTile({
    required this.selected,
    required this.onTap,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final bool selected;
  final VoidCallback onTap;
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? AppColors.anil : AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.line,
          ),
          boxShadow: selected ? AppColors.buttonShadow : AppColors.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: Column(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.16)
                          : AppColors.forestSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: selected ? Colors.white : AppColors.forestDeep,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.overpass(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: selected ? Colors.white : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontSize: 11,
                      height: 1.25,
                      color: selected
                          ? Colors.white.withValues(alpha: 0.85)
                          : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DemoAccounts extends StatelessWidget {
  const _DemoAccounts({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    const demos = [
      ('Ciudadano', 'ciudadano@quito.ec'),
      ('Rescatista verificado', 'rescatista@quito.ec'),
      ('Rescatista pendiente', 'pendiente@quito.ec'),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Accesos de prueba (seed)',
            style: GoogleFonts.atkinsonHyperlegibleNext(
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              color: AppColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, email) in demos)
                ActionChip(
                  label: Text(label),
                  onPressed: () => onPick(email),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.forestSoft),
                  shape: const StadiumBorder(),
                  labelStyle: GoogleFonts.atkinsonHyperlegibleNext(
                    color: AppColors.forestDeep,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountView extends StatelessWidget {
  const _AccountView({required this.user});

  final AppUser user;

  Future<void> _refresh(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await context.read<SessionController>().refresh();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.fold((f) => f.message, (m) => m ?? 'Cuenta actualizada.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TapBounce(
          child: Tooltip(
            message: 'Opciones de cuenta',
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.anil,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  onTap: () => showAccountOptionsSheet(context, user),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 32,
                              backgroundColor: AppColors.anilSoft,
                              child: Text(
                                user.initials,
                                style: GoogleFonts.overpass(
                                  color: AppColors.forestDeep,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.ink,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.settings_rounded,
                                  size: 13,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hola, ${user.firstName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: GoogleFonts.atkinsonHyperlegibleNext(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.tune_rounded,
                                    size: 13,
                                    color: Colors.white.withValues(alpha: 0.72),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Opciones de cuenta',
                                    style: GoogleFonts.atkinsonHyperlegibleNext(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (user.isPendingVerification) ...[
          const NoticeBanner(
            type: NoticeType.warning,
            title: 'Cuenta pendiente de verificación',
            message: 'Puedes reportar y consultar tu cuenta, pero el panel de rescate se habilitará cuando un administrador verifique tus datos.',
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Ya me verificaron, actualizar',
            icon: Icons.refresh_rounded,
            height: 48,
            foreground: AppColors.terracottaDeep,
            background: AppColors.warm,
            borderColor: AppColors.warmLine,
            onPressed: () => _refresh(context),
          ),
          const SizedBox(height: 16),
        ],
        AppCard(
          child: Column(
            children: [
              _InfoRow(label: 'Nombre', value: Text(user.name)),
              _InfoRow(
                label: 'Correo',
                value: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: SelectableText(
                    user.email,
                    maxLines: 1,
                    style: GoogleFonts.atkinsonHyperlegibleNext(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              _InfoRow(
                label: 'Rol',
                value: StatusTag(
                  label: user.role.label,
                  color: AppColors.forestDeep,
                  background: AppColors.forestSoft,
                ),
              ),
              _InfoRow(
                label: 'Estado de cuenta',
                last: user.coverageZone == null || user.coverageZone!.isEmpty,
                value: user.isActive
                    ? const StatusTag(
                        label: 'Activa',
                        icon: Icons.verified_rounded,
                        color: AppColors.forestDeep,
                        background: AppColors.forestSoft,
                      )
                    : const StatusTag(
                        label: 'Pendiente',
                        icon: Icons.hourglass_top_rounded,
                        color: AppColors.terracottaDeep,
                        background: AppColors.warm,
                      ),
              ),
              if (user.coverageZone != null && user.coverageZone!.isNotEmpty)
                _InfoRow(
                  label: 'Zona de atención',
                  value: Text(user.coverageZone!),
                  last: true,
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: user.isVerifiedRescuer
              ? 'Ir al panel de rescate'
              : 'Ver mis casos',
          icon: Icons.pets_rounded,
          onPressed: () => context.go('/casos'),
        ),
        const SizedBox(height: 12),
        // Acceso privado: solo el administrador ve este botón y la ruta /admin.
        if (user.role == UserRole.admin && user.isActive) ...[
          SecondaryButton(
            label: 'Panel de administración',
            icon: Icons.admin_panel_settings_rounded,
            foreground: AppColors.terracottaDeep,
            background: AppColors.warm,
            borderColor: AppColors.warmLine,
            onPressed: () => context.go('/admin'),
          ),
          const SizedBox(height: 12),
        ],
        if (PwaInstaller.isSupported && !PwaInstaller.isStandalone) ...[
          SecondaryButton(
            label: 'Instalar la app',
            icon: Icons.install_mobile_rounded,
            foreground: AppColors.forestDeep,
            background: AppColors.forestTint,
            borderColor: AppColors.forestSoft,
            onPressed: () => _install(context),
          ),
          const SizedBox(height: 12),
        ],
        SecondaryButton(
          label: 'Cerrar sesión',
          icon: Icons.logout_rounded,
          foreground: AppColors.brick,
          background: AppColors.brickSoft,
          borderColor: AppColors.brickLine,
          onPressed: () => context.read<SessionController>().logout(),
        ),
      ],
    );
  }

  Future<void> _install(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await PwaInstaller.prompt();
    final message = switch (result) {
      PwaInstallResult.accepted => '¡Listo! Huellas UIO quedó instalada.',
      PwaInstallResult.dismissed => 'Instalación cancelada.',
      PwaInstallResult.alreadyInstalled => 'La aplicación ya está instalada.',
      PwaInstallResult.unavailable => 'Usa «Agregar a pantalla de inicio» desde el menú de tu navegador para instalarla.',
    };
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.last = false});

  final String label;
  final Widget value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.atkinsonHyperlegibleNext(
              color: AppColors.muted,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: DefaultTextStyle.merge(
                style: GoogleFonts.atkinsonHyperlegibleNext(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
                textAlign: TextAlign.right,
                child: value,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
