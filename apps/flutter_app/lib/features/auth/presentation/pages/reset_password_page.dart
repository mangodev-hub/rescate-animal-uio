import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/domain/validators.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../domain/usecases/reset_password.dart';
import '../controllers/session_controller.dart';

/// RF01: pantalla a la que lleva el enlace del correo de recuperación
/// (`/restablecer`). Supabase abre con ese enlace una sesión temporal que
/// permite elegir la nueva contraseña.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _done = false;
  String? _feedback;
  bool _feedbackIsError = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _feedback = null;
    });
    final result = await context.read<SessionController>().resetPassword(
      ResetPasswordParams(
        password: _password.text,
        confirmation: _confirmation.text,
      ),
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _done = result.isOk;
      _feedbackIsError = !result.isOk;
      _feedback = result.fold((f) => f.message, (m) => m);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: PageBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: pageScrollPadding(context, top: 24),
            child: ResponsiveCenter(
              maxWidth: 480,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BrandHeroBanner(
                      tagline: 'Elige una nueva contraseña\npara tu cuenta.',
                      chipText: 'Recuperación de acceso',
                      icon: Icons.lock_reset_rounded,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Restablecer contraseña',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Usa al menos $passwordMinLength caracteres.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.atkinsonHyperlegibleNext(
                        color: AppColors.muted,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!_done) ...[
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          hintText: 'Nueva contraseña',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        validator: (v) => passwordPolicyError(v ?? ''),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmation,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.newPassword],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          hintText: 'Repite la contraseña',
                          prefixIcon: Icon(Icons.lock_outline_rounded),
                        ),
                        validator: (v) => v == _password.text
                            ? null
                            : 'Las contraseñas no coinciden.',
                      ),
                    ],
                    if (_feedback != null) ...[
                      const SizedBox(height: 14),
                      NoticeBanner(
                        message: _feedback!,
                        type: _feedbackIsError
                            ? NoticeType.error
                            : NoticeType.success,
                      ),
                    ],
                    const SizedBox(height: 20),
                    if (!_done)
                      PrimaryButton(
                        label: 'Guardar contraseña',
                        loading: _loading,
                        onPressed: _submit,
                      )
                    else
                      PrimaryButton(
                        label: 'Ir a mi cuenta',
                        icon: Icons.login_rounded,
                        onPressed: () {
                          context.read<SessionController>().dismissRecovery();
                          context.go('/cuenta');
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
