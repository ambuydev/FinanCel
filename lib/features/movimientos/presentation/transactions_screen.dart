import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../widgets/brand_badge_widget.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';
import 'transaction_form_dialog.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _filterType = 'Todos';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final transactionsAsync = ref.watch(transactionsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Movimientos - ${AppDateUtils.formatMonthFull(selectedMonth)}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selectedMonth,
                firstDate: DateTime(2020),
                lastDate: DateTime(2035),
              );
              if (picked != null) {
                ref.read(selectedMonthProvider.notifier).setMonth(AppDateUtils.firstDayOfMonth(picked));
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Buscar concepto, categoría, persona...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _filterType,
                  items: const [
                    DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                    DropdownMenuItem(value: 'Gasto', child: Text('Gastos')),
                    DropdownMenuItem(value: 'Ingreso', child: Text('Ingresos')),
                    DropdownMenuItem(value: 'Pago', child: Text('Pagos')),
                  ],
                  onChanged: (val) => setState(() => _filterType = val!),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                final filtered = transactions.where((t) {
                  if (t.isCanceled) return false;
                  if (!AppDateUtils.isSameMonth(t.month, selectedMonth)) return false;

                  if (_filterType == 'Gasto' && t.type != MovementType.expense) return false;
                  if (_filterType == 'Ingreso' && t.type != MovementType.income) return false;
                  if (_filterType == 'Pago' && t.type != MovementType.payment) return false;

                  if (_searchQuery.isNotEmpty) {
                    final q = _searchQuery.toLowerCase();
                    final c = t.concept.toLowerCase();
                    final cat = t.category.toLowerCase();
                    final p = t.person.toLowerCase();
                    if (!c.contains(q) && !cat.contains(q) && !p.contains(q)) return false;
                  }

                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No hay movimientos registrados en este mes.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final t = filtered[index];
                    final color = t.type == MovementType.income
                        ? Colors.green
                        : t.type == MovementType.payment
                            ? Colors.blue
                            : Colors.red;

                    return Card(
                      child: ListTile(
                        leading: (t.cardMedia != null && t.cardMedia!.isNotEmpty)
                            ? BrandBadgeWidget(brandName: t.cardMedia, size: 40)
                            : CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.12),
                                child: Icon(
                                  t.type == MovementType.income
                                      ? Icons.add
                                      : t.type == MovementType.payment
                                          ? Icons.payment
                                          : Icons.remove,
                                  color: color,
                                ),
                              ),
                        title: Text(t.concept, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            '${t.category} • ${t.person}${t.cardMedia != null ? " (${t.cardMedia})" : ""}\nFecha: ${t.date != null ? AppDateUtils.formatDateShort(t.date!) : "Sin fecha"}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  CurrencyFormatter.formatUyu(t.amountUyu),
                                  style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14),
                                ),
                                if (t.amountUsd > 0)
                                  Text(
                                    CurrencyFormatter.formatUsd(t.amountUsd),
                                    style: TextStyle(color: color, fontSize: 12),
                                  ),
                              ],
                            ),
                            PopupMenuButton<String>(
                              onSelected: (val) {
                                if (val == 'edit') {
                                  TransactionFormDialog.show(context, transaction: t);
                                } else if (val == 'anular') {
                                  final repo = ref.read(transactionRepositoryProvider);
                                  final householdId = ref.read(currentHouseholdIdProvider);
                                  repo.cancelTransaction(householdId, t.id);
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
                    Text('Error al cargar movimientos: $err', style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(transactionsStreamProvider),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => TransactionFormDialog.show(context),
        icon: const Icon(Icons.add),
        label: const Text('Agregar Movimiento'),
      ),
    );
  }
}
