import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/project.dart';
import 'projects_controller.dart';
import 'project_form_dialog.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../movimientos/domain/movimiento.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/presentation/transaction_form_dialog.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider); // Watch language changes
    final loc = LocalizationService();
    final projectsAsync = ref.watch(projectsStreamProvider);
    final transactionsList = ref.watch(transactionsStreamProvider).value ?? [];

    final colorScheme = Theme.of(context).colorScheme;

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
      body: projectsAsync.when(
        data: (projects) {
          final activeProjects = projects.where((p) => !p.isCanceled).toList();

          if (activeProjects.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.work_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(loc.text('sin_proyectos'), style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ProjectFormDialog.show(context),
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeProjects.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final p = activeProjects[index];

              // Calculate Project Income & Expense
              final projectTxs = transactionsList.where((t) => t.projectId == p.id && !t.isCanceled).toList();

              double incomeUyu = 0.0;
              double incomeUsd = 0.0;
              double expenseUyu = 0.0;
              double expenseUsd = 0.0;

              for (final t in projectTxs) {
                if (t.type == MovementType.income) {
                  incomeUyu += t.amountUyu;
                  incomeUsd += t.amountUsd;
                } else if (t.type == MovementType.expense) {
                  expenseUyu += t.amountUyu;
                  expenseUsd += t.amountUsd;
                }
              }

              final netProfitUyu = incomeUyu - expenseUyu;
              final netProfitUsd = incomeUsd - expenseUsd;
              final isPositiveProfit = netProfitUyu >= 0 && netProfitUsd >= 0;
              final profitColor = isPositiveProfit ? Colors.green : Colors.red;

              double marginPercent = 0.0;
              if (incomeUyu > 0) {
                marginPercent = (netProfitUyu / incomeUyu) * 100;
              } else if (incomeUsd > 0) {
                marginPercent = (netProfitUsd / incomeUsd) * 100;
              }

              return Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colorScheme.primaryContainer,
                            child: Icon(Icons.work, color: colorScheme.onPrimaryContainer),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                if (p.clientName.isNotEmpty)
                                  Text('Cliente: ${p.clientName}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text(p.status.displayName, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                            backgroundColor: p.status == ProjectStatus.completed ? Colors.green.shade100 : Colors.amber.shade100,
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 18),
                            onPressed: () => ProjectFormDialog.show(context, project: p),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Metrics
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _ProjectMetric(label: loc.text('ingresos_cobrados'), value: CurrencyFormatter.formatPair(incomeUyu, incomeUsd), color: Colors.green),
                          _ProjectMetric(label: loc.text('gastos_incurridos'), value: CurrencyFormatter.formatPair(expenseUyu, expenseUsd), color: Colors.red),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Net Profit Box
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: profitColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: profitColor.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.analytics, color: profitColor, size: 20),
                                const SizedBox(width: 6),
                                Text(
                                  loc.text('ganancia_neta'),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  CurrencyFormatter.formatPair(netProfitUyu, netProfitUsd),
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: profitColor),
                                ),
                                if (marginPercent != 0.0)
                                  Text(
                                    '${loc.text("margen")} ${marginPercent.toStringAsFixed(1)}%',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: profitColor),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.add_circle_outline, color: Colors.green, size: 16),
                              label: Text(loc.text('registrar_cobro'), style: const TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                              onPressed: () => TransactionFormDialog.show(
                                context,
                                initialProjectId: p.id,
                                initialType: MovementType.income,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 16),
                              label: Text(loc.text('registrar_gasto'), style: const TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold)),
                              onPressed: () => TransactionFormDialog.show(
                                context,
                                initialProjectId: p.id,
                                initialType: MovementType.expense,
                              ),
                            ),
                          ),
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
              Text('Error al cargar proyectos: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(projectsStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => ProjectFormDialog.show(context),
        tooltip: 'Nuevo Proyecto',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ProjectMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ProjectMetric({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
      ],
    );
  }
}
