import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../widgets/brand_badge_widget.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';
import 'installment_form_dialog.dart';

class InstallmentsScreen extends ConsumerWidget {
  const InstallmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final installmentsAsync = ref.watch(installmentsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compras en Cuotas'),
      ),
      body: installmentsAsync.when(
        data: (installments) {
          final activeInstallments = installments.where((c) => !c.isCanceled).toList();

          if (activeInstallments.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('No hay compras en cuotas registradas.'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => InstallmentFormDialog.show(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar Cuota'),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeInstallments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final c = activeInstallments[index];
              final isActiveInSelectedMonth = c.isActiveInMonth(selectedMonth);

              final colorScheme = Theme.of(context).colorScheme;
              return Card(
                elevation: isActiveInSelectedMonth ? 3 : 1,
                color: isActiveInSelectedMonth ? colorScheme.surface : colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: BrandBadgeWidget(
                    brandName: c.card,
                    size: 40,
                  ),
                  title: Text(c.description, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Inicio: ${AppDateUtils.formatMonthShort(c.firstInstallmentMonth)} • Fin: ${AppDateUtils.formatMonthShort(c.lastInstallmentMonth)}\n'
                    'Total: ${c.totalInstallments} cuotas${isActiveInSelectedMonth ? " • Cuota en ${AppDateUtils.formatMonthShort(selectedMonth)}: ${c.installmentTag(selectedMonth)}" : ""}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.formatUyu(c.amountUyu),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                          ),
                          if (c.amountUsd > 0)
                            Text(
                              CurrencyFormatter.formatUsd(c.amountUsd),
                              style: const TextStyle(color: Colors.indigo, fontSize: 12),
                            ),
                        ],
                      ),
                      PopupMenuButton<String>(
                        onSelected: (val) {
                          if (val == 'edit') {
                            InstallmentFormDialog.show(context, installment: c);
                          } else if (val == 'anular') {
                            final repo = ref.read(installmentRepositoryProvider);
                            final householdId = ref.read(currentHouseholdIdProvider);
                            repo.cancelInstallment(householdId, c.id);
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
              Text('Error al cargar cuotas: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(installmentsStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => InstallmentFormDialog.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Nueva Cuota'),
      ),
    );
  }
}
