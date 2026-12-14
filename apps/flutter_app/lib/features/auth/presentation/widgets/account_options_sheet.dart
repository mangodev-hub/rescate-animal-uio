import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/domain/validators.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/motion_widgets.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/usecases/reset_password.dart';
import '../controllers/session_controller.dart';

/// Modal con las opciones de la cuenta al tocar el avatar o encabezado del perfil.
Future<void> showAccountOptionsSheet(BuildContext context, AppUser user) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AccountOptionsSheet(user: user),
  );
}

enum _SheetSection { menu, email, password, delete }

class _AccountOptionsSheet extends StatefulWidget {
  const _AccountOptionsSheet({required this.user});

  final AppUser user;

  @override
  State<_AccountOptionsSheet> createState() => _AccountOptionsSheetState();
}

class _AccountOptionsSheetState extends State<_AccountOptionsSheet> {
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _deleteConfirmController = TextEditingController();

  _SheetSection _section = _SheetSection.menu;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _deleteWordMatched = false;

  @override
  void initState() {
    super.initState();
    _deleteConfirmController.addListener(_onDeleteInputChanged);
  }

  void _onDeleteInputChanged() {
    final matched =
        _deleteConfirmController.text.trim().toUpperCase() == 'ELIMINAR';
    if (matched != _deleteWordMatched) {
      setState(() => _deleteWordMatched = matched);
    }
  }

  @override
  void dispose() {
    _deleteConfirmController.removeListener(_onDeleteInputChanged);
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _deleteConfirmController.dispose();
    super.dispose();
  }

  void _goTo(_SheetSection section) {
    setState(() {
      _section = section;
      _errorMessage = null;
    });
  }

  Future<void> _submitEmail() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await context.read<SessionController>().updateEmail(
      _emailController.text,
    );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              value ??
                  'Revisa tu nuevo correo y abre el enlace de confirmación.',
            ),
          ),
        );
      case Err(:final failure):
        setState(() => _errorMessage = failure.message);
    }
  }

  Future<void> _submitPassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await context.read<SessionController>().resetPassword(
      ResetPasswordParams(
        password: _passwordController.text,
        confirmation: _confirmPasswordController.text,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(value ?? 'Tu contraseña se actualizó correctamente.'),
          ),
        );
      case Err(:final failure):
        setState(() => _errorMessage = failure.message);
    }
  }

  Future<void> _submitDelete() async {
    if (!_deleteWordMatched) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final result = await context.read<SessionController>().deleteAccount();
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        navigator.pop();
        messenger.showSnackBar(
          SnackBar(content: Text(value ?? 'Tu cuenta fue eliminada.')),
        );
      case Err(:final failure):
        setState(() => _errorMessage = failure.message);
    }
  }

  String get _title => switch (_section) {
    _SheetSection.menu => 'Opciones de cuenta',
    _SheetSection.email => 'Editar correo',
    _SheetSection.password => 'Cambiar contraseña',
    _SheetSection.delete => 'Dar de baja la cuenta',
  };

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<SessionController>().busy;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.cardRadius),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (_section != _SheetSection.menu)
                    IconButton(
                      onPressed: busy ? null : () => _goTo(_SheetSection.menu),
                      tooltip: 'Volver',
                      icon: const Icon(Icons.arrow_back_rounded),
                    )
                  else
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFFDDE9D3),
                      child: Text(
                        widget.user.initials,
                        style: GoogleFonts.overpass(
                          color: AppColors.forestDeep,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _title,
                          style: GoogleFonts.overpass(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        if (_section == _SheetSection.menu)
                          SelectableText(
                            widget.user.email,
                            maxLines: 1,
                            style: GoogleFonts.atkinsonHyperlegibleNext(
                              fontSize: 13,
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: busy ? null : () => Navigator.of(context).pop(),
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                NoticeBanner(type: NoticeType.error, message: _errorMessage!),
              ],
              const SizedBox(height: 16),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: switch (_section) {
                  _SheetSection.menu => _buildMenu(context),
                  _SheetSection.email => _buildEmailForm(busy),
                  _SheetSection.password => _buildPasswordForm(busy),
                  _SheetSection.delete => _buildDeleteConfirm(busy),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return Column(
      key: const ValueKey('menu'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionTile(
          icon: Icons.alternate_email_rounded,
          title: 'Editar correo electrónico',
          subtitle: widget.user.email,
          onTap: () => _goTo(_SheetSection.email),
        ),
        const SizedBox(height: 10),
        _OptionTile(
          icon: Icons.lock_outline_rounded,
          title: 'Cambiar contraseña',
          subtitle: 'Actualiza tu clave de acceso (mínimo 8 caracteres)',
          onTap: () => _goTo(_SheetSection.password),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: AppColors.line),
        ),
        _OptionTile(
          icon: Icons.delete_forever_rounded,
          title: 'Dar de baja la cuenta',
          subtitle: 'Elimina tu perfil y datos personales de forma permanente',
          destructive: true,
          onTap: () => _goTo(_SheetSection.delete),
        ),
      ],
    );
  }

  Widget _buildEmailForm(bool busy) {
    return Form(
      key: _emailFormKey,
      child: Column(
        key: const ValueKey('email'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.field,
              borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Correo actual',
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                SelectableText(
                  widget.user.email,
                  style: GoogleFonts.atkinsonHyperlegibleNext(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _emailController,
            enabled: !busy,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Nuevo correo electrónico',
              hintText: 'nuevo@correo.com',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
            validator: (value) {
              final normalized = (value ?? '').trim().toLowerCase();
              if (!emailPattern.hasMatch(normalized)) {
                return 'Ingresa un correo válido.';
              }
              if (normalized == widget.user.email.trim().toLowerCase()) {
                return 'El nuevo correo debe ser distinto al actual.';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          const NoticeBanner(
            type: NoticeType.info,
            message: 'Por seguridad, enviaremos un enlace al nuevo correo. El cambio se aplicará cuando lo confirmes.',
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Enviar enlace de confirmación',
            icon: Icons.mark_email_read_rounded,
            loading: busy,
            onPressed: busy ? null : _submitEmail,
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordForm(bool busy) {
    return Form(
      key: _passwordFormKey,
      child: Column(
        key: const ValueKey('password'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _passwordController,
            enabled: !busy,
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Nueva contraseña',
              hintText: 'Mínimo $passwordMinLength caracteres',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) => passwordPolicyError(value ?? ''),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPasswordController,
            enabled: !busy,
            obscureText: _obscureConfirm,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Confirmar nueva contraseña',
              prefixIcon: const Icon(Icons.lock_reset_rounded),
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if ((value ?? '') != _passwordController.text) {
                return 'Las contraseñas no coinciden.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Guardar contraseña',
            icon: Icons.check_rounded,
            loading: busy,
            onPressed: busy ? null : _submitPassword,
          ),
        ],
      ),
    );
  }

  Widget _buildDeleteConfirm(bool busy) {
    return Column(
      key: const ValueKey('delete'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NoticeBanner(
          type: NoticeType.warning,
          title: 'Esta acción es permanente',
          message: 'Se eliminará tu perfil y tu acceso a Huellas UIO de inmediato. Si enviaste reportes de rescate, seguirán visibles de forma anónima para no afectar casos activos.',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _deleteConfirmController,
          enabled: !busy,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Escribe ELIMINAR para confirmar',
            hintText: 'ELIMINAR',
            prefixIcon: Icon(Icons.warning_amber_rounded),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Eliminar mi cuenta definitivamente',
          icon: Icons.delete_forever_rounded,
          color: AppColors.brick,
          loading: busy,
          onPressed: (busy || !_deleteWordMatched) ? null : _submitDelete,
        ),
        const SizedBox(height: 10),
        SecondaryButton(
          label: 'Cancelar',
          onPressed: busy ? null : () => _goTo(_SheetSection.menu),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final bg = destructive ? AppColors.brickSoft : AppColors.field;
    final border = destructive ? AppColors.brickLine : AppColors.line;
    final fg = destructive ? AppColors.brick : AppColors.ink;
    final subColor = destructive ? AppColors.brickDeep : AppColors.muted;

    return TapBounce(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.fieldRadius),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: destructive
                        ? Colors.white.withValues(alpha: 0.7)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: fg, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.overpass(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.atkinsonHyperlegibleNext(
                          fontSize: 12.5,
                          color: subColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: subColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
