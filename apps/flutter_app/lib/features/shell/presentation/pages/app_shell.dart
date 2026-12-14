import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../auth/presentation/controllers/session_controller.dart';

class _Destination {
  const _Destination(this.icon, this.selectedIcon);
  final IconData icon;
  final IconData selectedIcon;
}

/// Navegación principal: barra inferior fija con etiquetas en móvil y
/// pestañas de texto en el encabezado en escritorio.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    _Destination(Icons.add_a_photo_outlined, Icons.add_a_photo_rounded),
    _Destination(Icons.track_changes_outlined, Icons.track_changes_rounded),
    _Destination(Icons.pets_outlined, Icons.pets_rounded),
    _Destination(Icons.person_outline_rounded, Icons.person_rounded),
  ];

  void _go(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final user = context.watch<SessionController>().user;
    final canRescue = user?.role.canRescue == true;

    if (isWide) {
      return Scaffold(
        body: Column(
          children: [
            _DesktopHeader(
              currentIndex: navigationShell.currentIndex,
              onSelect: _go,
              labels: [
                'Reportar',
                'Seguimiento',
                canRescue ? 'Panel de rescate' : 'Mis casos',
                user == null ? 'Ingresar' : user.firstName,
              ],
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: SafeArea(bottom: false, child: navigationShell),
      bottomNavigationBar: _BottomBar(
        currentIndex: navigationShell.currentIndex,
        labels: [
          'Reportar',
          'Seguimiento',
          canRescue ? 'Rescate' : 'Casos',
          user == null ? 'Ingresar' : 'Cuenta',
        ],
        onSelect: _go,
      ),
    );
  }
}

/// Barra inferior fija. Cada destino muestra icono y nombre; el elegido se
/// marca en añil con una línea superior.
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.currentIndex,
    required this.labels,
    required this.onSelect,
  });

  final int currentIndex;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Semantics(
          container: true,
          label: 'Navegación principal',
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < AppShell._destinations.length; i++)
                  Expanded(
                    child: _BottomItem(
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
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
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
    final color = selected ? AppColors.anil : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 18,
              right: 18,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 3,
                decoration: BoxDecoration(
                  color: selected ? AppColors.anil : Colors.transparent,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(3),
                  ),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    size: 24,
                    color: color,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      size: 12.5,
                      weight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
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
    required this.labels,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 68,
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Huellas UIO, ir a Reportar',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          AppTheme.buttonRadius,
                        ),
                        onTap: () => onSelect(0),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: BrandWordmark(size: 21),
                        ),
                      ),
                    ),
                    const Spacer(),
                    for (var i = 0; i < AppShell._destinations.length; i++)
                      _HeaderTab(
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
            ),
          ),
        ),
      ),
    );
  }
}

/// Pestaña del encabezado: texto con icono; la activa va en añil y subrayada.
class _HeaderTab extends StatelessWidget {
  const _HeaderTab({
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
    final color = selected ? AppColors.anil : AppColors.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? AppColors.anil : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 7),
              Text(
                label,
                style: AppTheme.body(
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                  size: 15,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
