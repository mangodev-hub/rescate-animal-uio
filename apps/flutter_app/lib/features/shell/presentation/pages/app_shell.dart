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

/// Navegación principal: barra inferior en móvil, barra superior en escritorio.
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

    if (isWide) {
      return Scaffold(
        body: Column(
          children: [
            _DesktopHeader(
              currentIndex: navigationShell.currentIndex,
              onSelect: _go,
              accountLabel: user == null ? 'Ingresar' : user.firstName,
              casesLabel: user?.role.canRescue == true
                  ? 'Panel de rescate'
                  : 'Mis casos',
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: navigationShell),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.07),
              blurRadius: 24,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _go,
          destinations: [
            for (final d in _destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: d.label,
              ),
          ],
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
    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvas.withValues(alpha: 0.96),
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  InkWell(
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
                  const Spacer(),
                  for (var i = 0; i < AppShell._destinations.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _HeaderButton(
                        label: labels[i],
                        icon: currentIndex == i
                            ? AppShell._destinations[i].selectedIcon
                            : AppShell._destinations[i].icon,
                        selected: currentIndex == i,
                        highlight: i == 0,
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

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.highlight,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool highlight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradient = selected
        ? (highlight ? AppColors.urgentGradient : AppColors.brandGradient)
        : null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        gradient: gradient,
        color: selected ? null : AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? Colors.transparent : AppColors.line,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : AppColors.forestDeep,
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
    );
  }
}
