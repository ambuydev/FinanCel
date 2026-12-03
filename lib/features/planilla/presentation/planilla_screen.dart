import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/brand_badge_widget.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import 'planilla_controller.dart';
import '../domain/monto_centavos.dart';
import '../domain/presupuesto_funciones_puras.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../movimientos/domain/movimiento.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/presentation/transaction_form_dialog.dart';
import '../../cuotas/domain/cuota.dart';
import '../../cuotas/presentation/installment_form_dialog.dart';
import '../../recurrentes/domain/recurrente.dart';
import '../../recurrentes/domain/recurring_expense.dart';
import '../../recurrentes/presentation/recurring_form_dialog.dart';
import '../../auth/presentation/auth_controller.dart';

class PlanillaScreen extends ConsumerWidget {
  const PlanillaScreen({super.key});

  void _confirmDeleteTransaction(BuildContext context, WidgetRef ref, Transaction t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Anular Movimiento'),
        content: Text('¿Desea anular el movimiento "${t.concept}" de ${CurrencyFormatter.formatPair(t.amountUyu, t.amountUsd)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(LocalizationService().text('cancelar')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final householdId = ref.read(currentHouseholdIdProvider);
              await ref.read(transactionRepositoryProvider).cancelTransaction(householdId, t.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Movimiento "${t.concept}" anulado.')),
                );
              }
            },
            child: const Text('Anular'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider); // Watch language changes
    final loc = LocalizationService();

    final selectedMonth = ref.watch(selectedMonthProvider);
    final nextMonth = AppDateUtils.nextMonth(selectedMonth);

    final transactionsList = ref.watch(transactionsStreamProvider).value ?? [];
    final installmentsList = ref.watch(installmentsStreamProvider).value ?? [];
    final recurringList = ref.watch(recurringStreamProvider).value ?? [];
    final household = ref.watch(householdStreamProvider).value ?? Household(id: '', name: 'Mi Hogar', creatorId: '', createdAt: DateTime.now());
    final hasPendingWrites = ref.watch(pendingSyncStreamProvider).value ?? false;
    final user = ref.watch(authStateProvider).value;

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Active transactions for current month
    final activeMonthTransactions = transactionsList.where((t) {
      return !t.isCanceled && AppDateUtils.isSameMonth(t.month, selectedMonth);
    }).toList();

    // Convert to pure domain models
    final movimientos = transactionsList
        .map((t) => Movimiento.desdeValores(
              id: t.id,
              mes: t.month,
              fecha: t.date,
              tipo: t.type == MovementType.income
                  ? TipoMovimiento.ingreso
                  : (t.type == MovementType.payment ? TipoMovimiento.pago : TipoMovimiento.gasto),
              concepto: t.concept,
              categoria: t.category,
              persona: t.person,
              medio: t.cardMedia,
              montoUyu: t.amountUyu,
              montoUsd: t.amountUsd,
              estado: t.status == TransactionStatus.real ? EstadoMovimiento.real : EstadoMovimiento.proyectado,
              creadoPor: t.createdBy,
              creadoEn: t.createdAt,
              modificadoEn: t.updatedAt,
              anulado: t.isCanceled,
            ))
        .toList();

    final cuotas = installmentsList
        .map((i) => Cuota.desdeValores(
              id: i.id,
              tarjeta: i.card,
              descripcion: i.description,
              montoUyu: i.amountUyu,
              montoUsd: i.amountUsd,
              mesPrimeraCuota: i.firstInstallmentMonth,
              totalCuotas: i.totalInstallments,
              creadoPor: i.createdBy,
              creadoEn: i.createdAt,
              anulado: i.isCanceled,
            ))
        .toList();

    final recurrentes = recurringList
        .map((r) => Recurrente.desdeValores(
              id: r.id,
              tarjeta: r.card,
              descripcion: r.description,
              montoUyu: r.amountUyu,
              montoUsd: r.amountUsd,
              desde: r.startDate,
              hasta: r.endDate,
              naturaleza: r.nature == RecurringNature.variableConsumption
                  ? NaturalezaRecurrente.consumoVariable
                  : NaturalezaRecurrente.contratoSuscripcion,
              creadoPor: r.createdBy,
              creadoEn: r.createdAt,
              anulado: r.isCanceled,
            ))
        .toList();

    // Pure domain calculations
    final gastosElegido = gastosDelMes(
      movimientos: movimientos,
      cuotas: cuotas,
      recurrentes: recurrentes,
      mes: selectedMonth,
      tarjetas: household.creditCards,
    );

    final ingresosElegido = ingresosDelMes(
      movimientos: movimientos,
      mes: selectedMonth,
    );

    final pagadoElegido = pagadoDelMes(
      movimientos: movimientos,
      mes: selectedMonth,
    );

    final diferenciaElegido = diferenciaDelMes(gastos: gastosElegido, pagado: pagadoElegido);
    final saldoElegido = saldoDelMes(ingresos: ingresosElegido, gastos: gastosElegido);
    final gastosPorCategoria = totalesPorCategoria(movimientos: movimientos, mes: selectedMonth);

    final projectionsNextMonth = proyeccionPorTarjeta(
      cuotas: cuotas,
      recurrentes: recurrentes,
      mes: nextMonth,
      tarjetas: household.creditCards,
    );

    final activeCuotasNextMonth = cuotasActivas(cuotas, nextMonth);
    final activeRecurrentesNextMonth = recurrentesActivos(recurrentes, nextMonth);

    // Group income by person
    final Map<String, Map<String, MontoParCentavos>> incomeByPersonMap = {};
    for (final m in movimientos) {
      if (!m.anulado && m.tipo == TipoMovimiento.ingreso && AppDateUtils.isSameMonth(m.mes, selectedMonth)) {
        final p = m.persona.isEmpty ? 'Sin asignar' : m.persona;
        incomeByPersonMap.putIfAbsent(p, () => {});
        final current = incomeByPersonMap[p]![m.concepto] ?? const MontoParCentavos();
        incomeByPersonMap[p]![m.concepto] = current + MontoParCentavos(uyuCentavos: m.montoUyuCentavos, usdCentavos: m.montoUsdCentavos);
      }
    }

    final isPositiveBalance = saldoElegido.uyuCentavos >= 0 && saldoElegido.usdCentavos >= 0;
    final healthColor = isPositiveBalance ? Colors.green : Colors.red;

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
      floatingActionButton: FloatingActionButton(
        onPressed: () => TransactionFormDialog.show(context),
        tooltip: 'Nuevo Movimiento',
        child: const Icon(Icons.add),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Cloud Sync Banner
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: hasPendingWrites
                    ? (isDark ? Colors.amber.withOpacity(0.2) : Colors.amber.shade50)
                    : (isDark ? Colors.green.withOpacity(0.15) : Colors.green.shade50),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: hasPendingWrites ? Colors.amber.shade300 : Colors.green.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    hasPendingWrites ? Icons.sync_problem : Icons.cloud_done,
                    size: 18,
                    color: hasPendingWrites ? Colors.amber.shade800 : Colors.green.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasPendingWrites
                          ? 'Sincronización pendiente (Cambios guardados localmente)'
                          : 'Nube Sincronizada (${user?.email ?? "Modo Local"})',
                      style: TextStyle(
                        color: hasPendingWrites ? Colors.amber.shade900 : Colors.green.shade900,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            // 2. Mes Elegido Card
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () {
                            ref.read(selectedMonthProvider.notifier).setMonth(AppDateUtils.previousMonth(selectedMonth));
                          },
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.calendar_month, color: Colors.indigo, size: 20),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${loc.text("mes_elegido")}: ${AppDateUtils.formatMonthFull(selectedMonth)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () {
                            ref.read(selectedMonthProvider.notifier).setMonth(AppDateUtils.nextMonth(selectedMonth));
                          },
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.spaceAround,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _MetricItem(label: loc.text('gastos'), value: gastosElegido, color: Colors.red),
                        _MetricItem(label: loc.text('ingresos'), value: ingresosElegido, color: Colors.green),
                        _MetricItem(label: loc.text('pagado'), value: pagadoElegido, color: Colors.blue),
                        _MetricItem(label: loc.text('diferencia'), value: diferenciaElegido, color: Colors.orange),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: healthColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: healthColor.withOpacity(0.4)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.account_balance_wallet, color: healthColor, size: 20),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${loc.text("saldo")}:',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatPair(saldoElegido.uyu, saldoElegido.usd),
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: healthColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 3. Movimientos del Mes Registrados (Con Editar y Eliminar)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${loc.text("ultimos_movimientos")} (${activeMonthTransactions.length})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle, color: Colors.indigo),
                          tooltip: 'Nuevo Movimiento',
                          onPressed: () => TransactionFormDialog.show(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (activeMonthTransactions.isEmpty)
                      Text(loc.text('sin_movimientos'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...activeMonthTransactions.map((t) {
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(t.concept, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${t.category} • ${t.person}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                CurrencyFormatter.formatPair(t.amountUyu, t.amountUsd),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: t.type == MovementType.income ? Colors.green : Colors.red,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, size: 18),
                                tooltip: 'Editar',
                                onPressed: () => TransactionFormDialog.show(context, transaction: t),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                tooltip: 'Anular / Eliminar',
                                onPressed: () => _confirmDeleteTransaction(context, ref, t),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 4. Gastos por Categoría
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.text('gastos_categoria'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (gastosPorCategoria.isEmpty)
                      Text(loc.text('sin_gastos_categoria'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...gastosPorCategoria.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 14,
                                    backgroundColor: colorScheme.primaryContainer,
                                    child: Icon(Icons.category, size: 14, color: colorScheme.onPrimaryContainer),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Text(
                                CurrencyFormatter.formatPair(entry.value.uyu, entry.value.usd),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 5. Ingresos por Persona
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loc.text('ingresos_persona'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (incomeByPersonMap.isEmpty)
                      Text(loc.text('sin_ingresos_persona'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...incomeByPersonMap.entries.map((personEntry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('👤 ${personEntry.key}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              const SizedBox(height: 4),
                              ...personEntry.value.entries.map((cEntry) {
                                return Padding(
                                  padding: const EdgeInsets.only(left: 16.0, bottom: 4.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(cEntry.key),
                                      Text(
                                        CurrencyFormatter.formatPair(cEntry.value.uyu, cEntry.value.usd),
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 6. Mes Siguiente Card (Proyecciones de Tarjetas + Cuotas + Recurrentes)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${loc.text("mes_siguiente_proyeccion")} (${AppDateUtils.formatMonthShort(nextMonth)})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: Colors.indigo),
                          tooltip: 'Nueva Cuota',
                          onPressed: () => InstallmentFormDialog.show(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(loc.text('tarjetas_proyectadas'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    if (projectionsNextMonth.isEmpty)
                      Text(loc.text('sin_tarjetas_proyectadas'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: projectionsNextMonth.entries.map<Widget>((entry) {
                          final card = entry.key;
                          final proj = entry.value;
                          final isNonZero = proj.uyuCentavos > 0 || proj.usdCentavos > 0;
                          final bg = isNonZero ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest;
                          final fg = isNonZero ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant;

                          return Chip(
                            avatar: BrandBadgeWidget(
                              brandName: card,
                              size: 24,
                            ),
                            label: Text(
                              '$card: ${CurrencyFormatter.formatPair(proj.uyu, proj.usd)}',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: fg),
                            ),
                            backgroundColor: bg,
                          );
                        }).toList(),
                      ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            loc.text('cuotas_activas'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (activeCuotasNextMonth.isEmpty)
                      Text(loc.text('sin_cuotas_activas'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...activeCuotasNextMonth.map((c) {
                        final tag = '${numeroDeCuota(c, nextMonth)}/${c.totalCuotas}';
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Chip(
                            label: Text(tag, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            visualDensity: VisualDensity.compact,
                          ),
                          title: Text('${c.tarjeta} - ${c.descripcion}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          trailing: Text(
                            CurrencyFormatter.formatPair(c.montoUyu, c.montoUsd),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      }),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            loc.text('debitos_recurrentes'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add, color: Colors.indigo),
                          tooltip: 'Nuevo Recurrente',
                          onPressed: () => RecurringFormDialog.show(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (activeRecurrentesNextMonth.isEmpty)
                      Text(loc.text('sin_debitos_recurrentes'), style: const TextStyle(color: Colors.grey, fontSize: 13))
                    else
                      ...activeRecurrentesNextMonth.map((r) {
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 14,
                            backgroundColor: colorScheme.secondaryContainer,
                            child: Icon(Icons.autorenew, color: colorScheme.onSecondaryContainer, size: 14),
                          ),
                          title: Text('${r.tarjeta} - ${r.descripcion}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(r.naturaleza.nombreMostrar),
                          trailing: Text(
                            CurrencyFormatter.formatPair(r.montoUyu, r.montoUsd),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 80), // Bottom padding for FAB
          ],
        ),
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final MontoParCentavos value;
  final Color color;

  const _MetricItem({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        FittedBox(
          child: Text(
            CurrencyFormatter.formatPair(value.uyu, value.usd),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: color),
          ),
        ),
      ],
    );
  }
}
