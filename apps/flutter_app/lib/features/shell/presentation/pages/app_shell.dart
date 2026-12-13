import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/presentation/controllers/session_controller.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Navegación principal: barra flotante de vidrio oscuro en móvil y
/// encabezado de vidrio claro en escritorio.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    _Destination(
      'Reportar',
      Icons.add_a_photo_outlined,
      Icons.add_a_photo_rounded,
    ),
    _Destination(
      'Seguimiento',
      Icons.track_changes_outlined,
      Icons.track_changes_rounded,
    ),
    _Destination('Casos', Icons.pets_outlined, Icons.pets_rounded),
    _Destination('Cuenta', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  void _go(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final user = context.watch<SessionController>().user;
    final casesLabel = user?.role.canRescue == true
        ? 'Panel de rescate'
        : 'Mis casos';

    if (isWide) {
      return Scaffold(
        body: Column(
          children: [
            _DesktopHeader(
              currentIndex: navigationShell.currentIndex,
              onSelect: _go,
              accountLabel: user == null ? 'Ingresar' : user.firstName,
              casesLabel: casesLabel,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    final mobileCasesLabel = user?.role.canRescue == true ? 'Rescate' : 'Casos';
    final labels = ['Reportar', 'Seguir', mobileCasesLabel, 'Cuenta'];
    return Scaffold(
      // El contenido pasa por detrás de la barra para que el vidrio lo desenfoque;
      // cada pantalla suma ese alto con `pageScrollPadding`.
      extendBody: true,
      body: SafeArea(bottom: false, child: navigationShell),
      bottomNavigationBar: _FloatingNavBar(
        currentIndex: navigationShell.currentIndex,
        labels: labels,
        onSelect: _go,
      ),
    );
  }
}

class _FloatingNavBar extends StatelessWidget {
  const _FloatingNavBar({
    required this.currentIndex,
    required this.labels,
    required this.onSelect,
  });

  final int currentIndex;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: GlassSurface(
            dark: true,
            borderRadius: BorderRadius.circular(34),
            padding: const EdgeInsets.all(7),
            child: Semantics(
              container: true,
              label: 'Navegación principal',
              child: Row(
                children: [
                  for (var i = 0; i < AppShell._destinations.length; i++)
                    Expanded(
                      flex: i == currentIndex ? 6 : 2,
                      child: _NavItem(
                        destination: AppShell._destinations[i],
                        label: labels[i],
                        selected: i == currentIndex,
                        onTap: () => onSelect(i),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final _Destination destination;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          height: 52,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutBack,
                        scale: selected ? 1.06 : 0.95,
                        child: Icon(
                          selected ? destination.selectedIcon : destination.icon,
                          size: 22,
                          color: selected
                              ? AppColors.ink
                              : Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: selected
                            ? Padding(
                                key: ValueKey('label-$label'),
                                padding: const EdgeInsets.only(left: 7),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('empty')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopHeader extends StatelessWidget {
  const _DesktopHeader({
    required this.currentIndex,
    required this.onSelect,
    required this.accountLabel,
    required this.casesLabel,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final String accountLabel;
  final String casesLabel;

  @override
  Widget build(BuildContext context) {
    final labels = ['Reportar', 'Seguimiento', casesLabel, accountLabel];
    return GlassSurface(
      borderRadius: BorderRadius.zero,
      shadow: false,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Huellas UIO, ir a Reportar',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => onSelect(0),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: AppColors.heroGradient,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.pets_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const BrandWordmark(size: 18),
                                Text(
                                  'Rescate y reporte animal en Quito',
                                  style: GoogleFonts.geist(
                                    fontSize: 11.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    GlassSurface(
                      borderRadius: BorderRadius.circular(999),
                      padding: const EdgeInsets.all(5),
                      shadow: false,
                      child: Row(
                        children: [
                          for (var i = 0;
                              i < AppShell._destinations.length;
                              i++)
                            _HeaderButton(
                              label: labels[i],
                              icon: currentIndex == i
                                  ? AppShell._destinations[i].selectedIcon
                                  : AppShell._destinations[i].icon,
                              selected: currentIndex == i,
                              onTap: () => onSelect(i),
                            ),
                        ],
                      ),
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

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.brandGradient : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? Colors.white : AppColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.geist(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: selected ? Colors.white : AppColors.ink,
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
