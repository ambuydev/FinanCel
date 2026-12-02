import '../domain/report_summary.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/domain/movimiento.dart';
import '../../cuotas/domain/installment.dart';
import '../../cuotas/domain/cuota.dart';
import '../../recurrentes/domain/recurring_expense.dart';
import '../../recurrentes/domain/recurrente.dart';
import '../../planilla/domain/presupuesto_funciones_puras.dart';

class ReportsRepository {
  // In-memory metrics cache mapping "YYYY-MM" -> MonthlyReportMetrics
  final Map<String, MonthlyReportMetrics> _metricsCache = {};

  ReportSummary calculateReportSummary({
    required List<Transaction> transactions,
    required List<Installment> installments,
    required List<RecurringExpense> recurringList,
  }) {
    // Convert to pure domain models for pure calculations
    final movimientos = transactions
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

    final cuotas = installments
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

    // Group valid transactions by month
    final Map<String, List<Movimiento>> movementsByMonth = {};
    for (final m in movimientos) {
      if (!m.anulado) {
        final key = '${m.mes.year}-${m.mes.month.toString().padLeft(2, '0')}';
        movementsByMonth.putIfAbsent(key, () => []).add(m);
      }
    }

    final List<MonthlyReportMetrics> history = [];
    int negativeMonthCount = 0;

    final sortedKeys = movementsByMonth.keys.toList()..sort();

    for (final key in sortedKeys) {
      final monthMovs = movementsByMonth[key]!;
      final sampleDate = monthMovs.first.mes;

      // Check cache first
      if (_metricsCache.containsKey(key)) {
        final cached = _metricsCache[key]!;
        history.add(cached);
        if (cached.balanceUyuCentavos < 0) {
          negativeMonthCount++;
        }
        continue;
      }

      // Pure calculations using integer cents
      final ing = ingresosDelMes(movimientos: monthMovs, mes: sampleDate);
      final gas = gastosDelMes(movimientos: monthMovs, cuotas: cuotas, recurrentes: recurrentes, mes: sampleDate);
      final catExpenses = totalesPorCategoria(movimientos: monthMovs, mes: sampleDate);

      // Card expenses
      int cardExpCents = 0;
      final Map<String, int> cardMap = {};
      for (final m in monthMovs) {
        if (m.tipo == TipoMovimiento.gasto && m.medio != null && m.medio!.isNotEmpty) {
          cardExpCents += m.montoUyuCentavos;
          cardMap[m.medio!] = (cardMap[m.medio!] ?? 0) + m.montoUyuCentavos;
        }
      }

      // Income by person and origin
      final Map<String, Map<String, int>> personIncomeMap = {};
      for (final m in monthMovs) {
        if (m.tipo == TipoMovimiento.ingreso) {
          final p = m.persona.isEmpty ? 'Sin asignar' : m.persona;
          personIncomeMap.putIfAbsent(p, () => {});
          personIncomeMap[p]![m.concepto] = (personIncomeMap[p]![m.concepto] ?? 0) + m.montoUyuCentavos;
        }
      }

      final Map<String, int> catCentsMap = {};
      catExpenses.forEach((cat, amt) => catCentsMap[cat] = amt.uyuCentavos);

      final metrics = MonthlyReportMetrics(
        month: sampleDate,
        incomeUyuCentavos: ing.uyuCentavos,
        expenseUyuCentavos: gas.uyuCentavos,
        cardExpenseUyuCentavos: cardExpCents,
        expensesByCategory: catCentsMap,
        expensesByCard: cardMap,
        incomeByPersonAndOrigin: personIncomeMap,
      );

      // Cache the computed monthly metrics
      _metricsCache[key] = metrics;
      history.add(metrics);

      if (metrics.balanceUyuCentavos < 0) {
        negativeMonthCount++;
      }
    }

    final lastMonth = history.isNotEmpty ? history.last : null;

    return ReportSummary(
      lastMonthMetrics: lastMonth,
      negativeBalanceMonthCount: negativeMonthCount,
      monthlyHistory: history,
    );
  }

  void clearCache() {
    _metricsCache.clear();
  }
}
