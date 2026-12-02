import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/hogar/domain/household.dart';
import '../features/hogar/presentation/household_controller.dart';
import '../features/auth/presentation/auth_controller.dart';

class HouseholdSelectorWidget extends ConsumerWidget {
  const HouseholdSelectorWidget({super.key});

  void _showCreateHouseholdDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.home_work, color: Colors.indigo),
              SizedBox(width: 8),
              Text('Nuevo Hogar Compartido'),
            ],
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nombre del Hogar (Ej: Casa de Verano, Proyecto) *',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;

                Navigator.of(ctx).pop();
                final user = ref.read(authStateProvider).value;
                if (user != null) {
                  final repo = ref.read(householdRepositoryProvider);
                  final newHogar = await repo.createHouseholdForUser(user, householdName: name);
                  ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(newHogar.id);
                }
              },
              child: const Text('Crear Hogar'),
            ),
          ],
        );
      },
    );
  }

  void _showJoinHouseholdDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.group_add, color: Colors.indigo),
              SizedBox(width: 8),
              Text('Unirse a un Hogar con Código'),
            ],
          ),
          content: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Código de Invitación (Ej: DE86Y9) *',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final code = controller.text.trim();
                if (code.isEmpty) return;

                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(ctx).pop();

                try {
                  await ref.read(authControllerProvider.notifier).joinHousehold(code);
                  messenger.showSnackBar(
                    const SnackBar(content: Text('¡Te has unido al hogar con éxito!')),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error al unirse: $e'), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text('Unirse'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeHousehold = ref.watch(householdStreamProvider).value;
    final userHouseholds = ref.watch(userHouseholdsStreamProvider).value ?? [];
    final currentId = ref.watch(currentHouseholdIdProvider);

    final colorScheme = Theme.of(context).colorScheme;

    final rawName = activeHousehold?.name ?? 'Mi Hogar';
    final isPersonal = rawName == 'Personal' || rawName.contains('Personal') || rawName.contains('Personales') || rawName.contains('👤');
    final displayName = isPersonal ? 'Personal' : rawName;

    final containerBg = isPersonal ? colorScheme.secondaryContainer : colorScheme.primaryContainer;
    final containerFg = isPersonal ? colorScheme.onSecondaryContainer : colorScheme.onPrimaryContainer;
    final containerBorder = (isPersonal ? colorScheme.secondary : colorScheme.primary).withOpacity(0.3);

    return PopupMenuButton<String>(
      tooltip: 'Cambiar Entorno / Espacio de Trabajo',
      offset: const Offset(0, 40),
      onSelected: (selectedId) async {
        if (selectedId == 'create_shared') {
          _showCreateHouseholdDialog(context, ref);
        } else if (selectedId == 'join_code') {
          _showJoinHouseholdDialog(context, ref);
        } else {
          ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(selectedId);
        }
      },
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[];

        if (userHouseholds.isNotEmpty) {
          items.add(
            PopupMenuItem<String>(
              enabled: false,
              child: Text(
                'MIS ESPACIOS DE TRABAJO',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );

          for (final h in userHouseholds) {
            final isCurrent = h.id == currentId;
            final isHPersonal = h.name == 'Personal' || h.name.contains('Personal') || h.name.contains('Personales') || h.name.contains('👤');
            final nameToShow = isHPersonal ? 'Personal' : h.name;
            final icon = isHPersonal ? Icons.person : Icons.home;

            final itemColor = isCurrent ? colorScheme.primary : colorScheme.onSurface;
            final iconColor = isCurrent ? colorScheme.primary : colorScheme.onSurfaceVariant;

            items.add(
              PopupMenuItem<String>(
                value: h.id,
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: iconColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nameToShow,
                        style: TextStyle(
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: itemColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrent) Icon(Icons.check, size: 16, color: colorScheme.primary),
                  ],
                ),
              ),
            );
          }

          items.add(const PopupMenuDivider());
        }

        items.add(
          PopupMenuItem<String>(
            value: 'create_shared',
            child: Row(
              children: [
                Icon(Icons.add_home_work, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text('Crear Nuevo Hogar Compartido', style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );

        items.add(
          PopupMenuItem<String>(
            value: 'join_code',
            child: Row(
              children: [
                Icon(Icons.group_add, size: 18, color: colorScheme.secondary),
                const SizedBox(width: 8),
                Text('Unirse a Hogar con Código', style: TextStyle(color: colorScheme.secondary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );

        return items;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: containerBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: containerBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isPersonal ? Icons.person : Icons.home,
              size: 16,
              color: containerFg,
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                displayName,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: containerFg,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              size: 18,
              color: containerFg,
            ),
          ],
        ),
      ),
    );
  }
}
