import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/household.dart';
import 'household_controller.dart';
import 'initial_currency_dialog.dart';
import '../../auth/presentation/auth_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _memberController = TextEditingController();
  final _cardController = TextEditingController();
  final _categoryController = TextEditingController();
  final _joinCodeController = TextEditingController();

  @override
  void dispose() {
    _memberController.dispose();
    _cardController.dispose();
    _categoryController.dispose();
    _joinCodeController.dispose();
    super.dispose();
  }

  void _addMember(Household household) {
    final name = _memberController.text.trim();
    if (name.isEmpty) return;

    if (!household.members.contains(name)) {
      final updated = household.copyWith(members: [...household.members, name]);
      ref.read(householdRepositoryProvider).saveHousehold(updated);
    }
    _memberController.clear();
  }

  void _removeMember(Household household, String name) {
    final updated = household.copyWith(members: household.members.where((m) => m != name).toList());
    ref.read(householdRepositoryProvider).saveHousehold(updated);
  }

  void _addCard(Household household) {
    final card = _cardController.text.trim().toUpperCase();
    if (card.isEmpty) return;

    if (!household.creditCards.contains(card)) {
      final updated = household.copyWith(creditCards: [...household.creditCards, card]);
      ref.read(householdRepositoryProvider).saveHousehold(updated);
    }
    _cardController.clear();
  }

  void _removeCard(Household household, String card) {
    final updated = household.copyWith(creditCards: household.creditCards.where((c) => c != card).toList());
    ref.read(householdRepositoryProvider).saveHousehold(updated);
  }

  void _addCategory(Household household) {
    final cat = _categoryController.text.trim();
    if (cat.isEmpty) return;

    if (!household.categories.contains(cat)) {
      final updated = household.copyWith(categories: [...household.categories, cat]);
      ref.read(householdRepositoryProvider).saveHousehold(updated);
    }
    _categoryController.clear();
  }

  void _removeCategory(Household household, String cat) {
    final updated = household.copyWith(categories: household.categories.where((c) => c != cat).toList());
    ref.read(householdRepositoryProvider).saveHousehold(updated);
  }

  void _showJoinDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Unirse a un Hogar con Código'),
          content: TextField(
            controller: _joinCodeController,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Código de Invitación (Ej: FC8X2K) *',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final code = _joinCodeController.text.trim();
                if (code.isEmpty) return;

                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();

                await ref.read(authControllerProvider.notifier).joinHousehold(code);

                final authState = ref.read(authControllerProvider);
                if (authState.hasError) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error al unirse: ${authState.error}')),
                  );
                } else {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('¡Unido al hogar con éxito!')),
                  );
                }
                _joinCodeController.clear();
              },
              child: const Text('Unirse'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final householdAsync = ref.watch(householdStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const HouseholdSelectorWidget(),
        centerTitle: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: LanguagePickerWidget(),
          ),
        ],
      ),
      body: householdAsync.when(
        data: (household) {
          final isPersonal = household.name == 'Personal' || household.name.contains('Personal') || household.name.contains('Personales') || household.name.contains('👤');
          final displayHouseholdName = isPersonal ? 'Personal' : household.name;
          final colorScheme = Theme.of(context).colorScheme;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Household Info Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: isPersonal ? colorScheme.secondaryContainer : colorScheme.primaryContainer,
                            child: Icon(
                              isPersonal ? Icons.person : Icons.home,
                              color: isPersonal ? colorScheme.onSecondaryContainer : colorScheme.onPrimaryContainer,
                            ),
                          ),
                          title: Text(displayHouseholdName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Text(
                            isPersonal
                                ? 'Espacio Personal Privado • ID: ${household.id}'
                                : 'ID del Hogar: ${household.id}\nMiembros: ${household.members.length} • Tarjetas: ${household.creditCards.length} • Categorías: ${household.categories.length}',
                          ),
                        ),
                        if (isPersonal) ...[
                          const Divider(),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colorScheme.secondary.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.lock, color: colorScheme.onSecondaryContainer, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Espacio Personal Privado (Exclusivo para ti. Ningún otro usuario tiene acceso a este espacio).',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.onSecondaryContainer),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Código de Invitación:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                  Text(
                                    household.inviteCode.isEmpty ? 'FC8X2K' : household.inviteCode,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.indigo),
                                  ),
                                ],
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('Copiar Código'),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: household.inviteCode.isEmpty ? 'FC8X2K' : household.inviteCode));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Código de invitación copiado al portapapeles.')),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.group_add),
                            label: const Text('Unirse a otro Hogar con Código'),
                            onPressed: _showJoinDialog,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Currency Configuration Section
                Text('Monedas del Espacio de Trabajo', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.currency_exchange, color: Colors.indigo),
                    title: Text(
                      'Moneda Principal: ${household.primaryCurrency} (${household.primaryCurrencySymbol})'
                      '${household.isDualCurrency ? " • Secundaria: ${household.secondaryCurrency} (${household.secondaryCurrencySymbol})" : ""}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    subtitle: const Text('Configura o cambia las divisas utilizadas en este espacio.'),
                    trailing: const Icon(Icons.edit, size: 18),
                    onTap: () => InitialCurrencyDialog.show(context, household),
                  ),
                ),
                const SizedBox(height: 20),

                // Members Section (Only shown in shared households)
                if (!isPersonal) ...[
                  Text('Miembros del Hogar', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _memberController,
                                  decoration: const InputDecoration(
                                    hintText: 'Nuevo miembro (Ej: Ana, Carlos)',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                onPressed: () => _addMember(household),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            children: household.members.map((m) {
                              return Chip(
                                avatar: const Icon(Icons.person, size: 16),
                                label: Text(m),
                                onDeleted: () => _removeMember(household, m),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Categories Section
                Text('Categorías de Gastos e Ingresos', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _categoryController,
                                decoration: const InputDecoration(
                                  hintText: 'Nueva categoría (Ej: Supermercado, Salud, Alquiler)',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: () => _addCategory(household),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (household.categories.isEmpty)
                          const Text('No hay categorías configuradas.', style: TextStyle(color: Colors.grey, fontSize: 13))
                        else
                          Wrap(
                            spacing: 8,
                            children: household.categories.map((cat) {
                              return Chip(
                                avatar: const Icon(Icons.category, size: 16),
                                label: Text(cat),
                                onDeleted: () => _removeCategory(household, cat),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Credit Cards Section
                Text('Tarjetas de Crédito', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cardController,
                                decoration: const InputDecoration(
                                  hintText: 'Nueva tarjeta (Ej: BROU, MASTERCARD)',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: () => _addCard(household),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (household.creditCards.isEmpty)
                          const Text('No hay tarjetas configuradas.', style: TextStyle(color: Colors.grey, fontSize: 13))
                        else
                          Wrap(
                            spacing: 8,
                            children: household.creditCards.map((c) {
                              return Chip(
                                avatar: const Icon(Icons.credit_card, size: 16),
                                label: Text(c),
                                onDeleted: () => _removeCard(household, c),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Theme Mode Section
                Text('Tema Visual de la Aplicación', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Consumer(
                      builder: (context, ref, child) {
                        final themeModeAsync = ref.watch(themeModeProvider);
                        final currentMode = themeModeAsync.value ?? ThemeMode.system;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SegmentedButton<ThemeMode>(
                              segments: const [
                                ButtonSegment(value: ThemeMode.light, label: Text('Claro'), icon: Icon(Icons.light_mode, size: 16)),
                                ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro'), icon: Icon(Icons.dark_mode, size: 16)),
                                ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto, size: 16)),
                              ],
                              selected: {currentMode},
                              onSelectionChanged: (val) {
                                ref.read(themeModeProvider.notifier).setThemeMode(val.first);
                              },
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Security Section
                Text('Seguridad y Privacidad', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: Consumer(
                    builder: (context, ref, child) {
                      final bioAsync = ref.watch(biometricEnabledProvider);
                      final isEnabled = bioAsync.value ?? false;

                      return SwitchListTile(
                        secondary: const Icon(Icons.fingerprint, color: Colors.indigo),
                        title: const Text('Bloqueo por Biometría / PIN', style: TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: const Text('Solicitar huella dactilar o Face ID al abrir FinanCel.'),
                        value: isEnabled,
                        onChanged: (val) async {
                          final success = await ref.read(biometricEnabledProvider.notifier).toggleBiometric(val);
                          if (mounted && !success && val) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('No se pudo verificar la biometría en este dispositivo.')),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                // Maintenance Section
                Text('Mantenimiento y Sanidad de la BD', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.build, color: Colors.indigo),
                    title: const Text('Mantenimiento de Datos del Hogar', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Normalizar textos, unificar duplicados y auditar cuotas.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/mantenimiento'),
                  ),
                ),

                const SizedBox(height: 24),

                // Sign Out Button
                Center(
                  child: TextButton.icon(
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text('Cerrar Sesión', style: TextStyle(color: Colors.red, fontSize: 16)),
                    onPressed: () async {
                      await ref.read(authControllerProvider.notifier).signOut();
                    },
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error al cargar ajustes del hogar: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(householdStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
