import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../widgets/brand_badge_widget.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';
import 'recurring_form_dialog.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final recurringAsync = ref.watch(recurringStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Débitos Recurrentes'),
      ),
      body: recurringAsync.when(
        data: (recurringList) {
          final activeList = recurringList.where((r) => !r.isCanceled).toList();

          if (activeList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No hay débitos recurrentes registrados.'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => RecurringFormDialog.show(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar Recurrente'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeList.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final r = activeList[index];
              final isActiveInSelectedMonth = r.isActiveInMonth(selectedMonth);

              final colorScheme = Theme.of(context).colorScheme;
              return Card(
                elevation: isActiveInSelectedMonth ? 3 : 1,
                color: isActiveInSelectedMonth ? colorScheme.surface : colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: BrandBadgeWidget(
                    brandName: r.card,
                    size: 40,
                  ),
                  title: Text('${r.card} - ${r.description}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${r.nature.displayName}\nDesde: ${AppDateUtils.formatMonthShort(r.startDate)} • Hasta: ${r.endDate != null ? AppDateUtils.formatMonthShort(r.endDate!) : "Sin fin"}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.formatUyu(r.amountUyu),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple),
                          ),
                          if (r.amountUsd > 0)
                            Text(
                              CurrencyFormatter.formatUsd(r.amountUsd),
                              style: const TextStyle(color: Colors.purple, fontSize: 12),
                            ),
                        ],
                      ),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit') {
                            RecurringFormDialog.show(context, recurring: r);
                          } else if (val == 'anular') {
                            final repo = ref.read(recurringRepositoryProvider);
                            final householdId = ref.read(currentHouseholdIdProvider);
                            repo.cancelRecurring(householdId, r.id);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Editar')),
                          PopupMenuItem(value: 'anular', child: Text('Anular (Borrar)')),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error al cargar débitos recurrentes: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(recurringStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => RecurringFormDialog.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo Recurrente'),
      ),
    );
  }
}
