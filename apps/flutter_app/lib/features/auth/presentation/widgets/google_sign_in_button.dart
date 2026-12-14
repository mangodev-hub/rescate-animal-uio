import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/brand_widgets.dart';

/// RF01: botón «Continuar con Google» (Supabase Auth abre el proveedor).
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.isGoogleSignInConfigured) {
      return const _UnavailableSocialButton(
        label: 'Google',
        leading: _GoogleMark(),
        hint: 'Habilita Google en Supabase y agrega google a SOCIAL_PROVIDERS.',
      );
    }
    return SecondaryButton(
      label: 'Google',
      leading: const _GoogleMark(),
      onPressed: onPressed,
    );
  }
}

/// RF01: botón «Continuar con Facebook».
class FacebookSignInButton extends StatelessWidget {
  const FacebookSignInButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(
      Icons.facebook_rounded,
      color: Color(0xFF1877F2),
      size: 22,
    );
    if (!AppConfig.isFacebookLoginConfigured) {
      return const _UnavailableSocialButton(
        label: 'Facebook',
        leading: icon,
        hint: 'Habilita Facebook en Supabase y agrega facebook a SOCIAL_PROVIDERS.',
      );
    }
    return SecondaryButton(
      label: 'Facebook',
      leading: icon,
      onPressed: onPressed,
    );
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => Text(
    'G',
    style: GoogleFonts.overpass(
      color: const Color(0xFF4285F4),
      fontSize: 19,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _UnavailableSocialButton extends StatelessWidget {
  const _UnavailableSocialButton({
    required this.label,
    required this.leading,
    required this.hint,
  });

  final String label;
  final Widget leading;
  final String hint;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: hint,
    child: SecondaryButton(label: label, leading: leading, onPressed: null),
  );
}
