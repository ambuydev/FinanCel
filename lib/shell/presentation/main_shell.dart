import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/localization_service.dart';

class MainShell extends ConsumerWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  int _calculateSelectedIndex(BuildContext context) {
    final String location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith('/cuentas')) return 1;
    if (location.startsWith('/metas')) return 2;
    if (location.startsWith('/proyectos')) return 3;
    if (location.startsWith('/cargar')) return 4;
    if (location.startsWith('/reportes')) return 5;
    if (location.startsWith('/ajustes') || location.startsWith('/mantenimiento')) return 6;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/cuentas');
        break;
      case 2:
        context.go('/metas');
        break;
      case 3:
        context.go('/proyectos');
        break;
      case 4:
        context.go('/cargar');
        break;
      case 5:
        context.go('/reportes');
        break;
      case 6:
        context.go('/ajustes');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider); // Listen to language changes
    final loc = LocalizationService();

    final selectedIndex = _calculateSelectedIndex(context);
    final colorScheme = Theme.of(context).colorScheme;

    final navItems = [
      {'index': 0, 'label': loc.text('planilla'), 'icon': Icons.table_chart, 'iconOutline': Icons.table_chart_outlined},
      {'index': 1, 'label': loc.text('cuentas'), 'icon': Icons.account_balance, 'iconOutline': Icons.account_balance_outlined},
      {'index': 2, 'label': loc.text('metas'), 'icon': Icons.flag, 'iconOutline': Icons.flag_outlined},
      {'index': 3, 'label': loc.text('proyectos'), 'icon': Icons.work, 'iconOutline': Icons.work_outline},
      {'index': 4, 'label': loc.text('cargar'), 'icon': Icons.add_box, 'iconOutline': Icons.add_box_outlined},
      {'index': 5, 'label': loc.text('reportes'), 'icon': Icons.analytics, 'iconOutline': Icons.analytics_outlined},
      {'index': 6, 'label': loc.text('ajustes'), 'icon': Icons.settings, 'iconOutline': Icons.settings_outlined},
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),

            // Top Folder Tab Bar (SegurCel Exact Style)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: navItems.map((item) {
                    final index = item['index'] as int;
                    final label = item['label'] as String;
                    final isSelected = index == selectedIndex;
                    final iconData = (isSelected ? item['icon'] : item['iconOutline']) as IconData;

                    return GestureDetector(
                      onTap: () => _onItemTapped(index, context),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? colorScheme.surface : colorScheme.surfaceContainerHighest,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                          border: isSelected
                              ? Border(
                                  top: BorderSide(color: colorScheme.primary, width: 2.5),
                                  left: BorderSide(color: colorScheme.primary, width: 1.5),
                                  right: BorderSide(color: colorScheme.primary, width: 1.5),
                                  bottom: BorderSide.none,
                                )
                              : Border.all(color: colorScheme.outlineVariant.withOpacity(0.5), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              iconData,
                              size: 16,
                              color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? colorScheme.onSurface : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            // Main Active Content Container (SegurCel Vault Box)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                  border: Border.all(color: colorScheme.primary, width: 1.5),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(15),
                    bottomRight: Radius.circular(15),
                    topRight: Radius.circular(15),
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
