import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/report_summary.dart';
import 'reports_controller.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(reportSummaryProvider);
    final lastMonth = summary.lastMonthMetrics;
    final history = summary.monthlyHistory;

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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Resumen del último mes con datos
            Text(
              'Resumen del Último Mes con Datos (${lastMonth != null ? AppDateUtils.formatMonthFull(lastMonth.month) : "Sin datos"})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildLastMonthSummaryCards(context, lastMonth, summary.negativeBalanceMonthCount),
            const SizedBox(height: 24),

            // 2. Gráfico de Líneas: Ingresos vs Gastos por mes
            Text('Ingresos vs Gastos por Mes (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildIncomeVsExpenseLineChart(context, history),
            const SizedBox(height: 24),

            // 3. Columnas del Saldo Mensual
            Text('Saldo Mensual (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildMonthlyBalanceBarChart(context, history),
            const SizedBox(height: 24),

            // 4. Columnas Apiladas: Gastos por Categoría por Mes
            Text('Gastos por Categoría por Mes (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildStackedCategoryExpensesChart(context, history),
            const SizedBox(height: 24),

            // 5. Columnas Apiladas: Tarjetas por Mes
            Text('Tarjetas por Mes (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildStackedCardsChart(context, history),
            const SizedBox(height: 24),

            // 6. Ingresos por Persona y por Origen
            Text('Ingresos por Persona y Origen', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildIncomeByPersonTable(context, lastMonth),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLastMonthSummaryCards(BuildContext context, MonthlyReportMetrics? metrics, int negativeMonths) {
    if (metrics == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('No hay datos suficientes para generar el resumen del mes.'),
        ),
      );
    }

    final saldoColor = metrics.balanceUyu >= 0 ? Colors.green[700] : Colors.red[700];

    return Semantics(
      label: 'Tarjetas de resumen del último mes con datos',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'Ingresos',
                  value: CurrencyFormatter.formatUyu(metrics.incomeUyu),
                  icon: Icons.arrow_upward,
                  color: Colors.green[800]!,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: 'Gastos',
                  value: CurrencyFormatter.formatUyu(metrics.expenseUyu),
                  icon: Icons.arrow_downward,
                  color: Colors.red[800]!,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  label: 'Saldo',
                  value: CurrencyFormatter.formatUyu(metrics.balanceUyu),
                  icon: Icons.account_balance,
                  color: saldoColor!,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricCard(
                  label: '% Gasto en Tarjetas',
                  value: '${metrics.cardExpensePercentage.toStringAsFixed(1)}%',
                  icon: Icons.credit_card,
                  color: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.red[50],
            child: ListTile(
              leading: const Icon(Icons.warning_amber, color: Colors.red),
              title: const Text('Meses Históricos con Saldo Negativo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              trailing: Chip(
                label: Text('$negativeMonths ${negativeMonths == 1 ? "mes" : "meses"}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                backgroundColor: Colors.red[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({required String label, required String value, required IconData icon, required Color color}) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey), overflow: TextOverflow.ellipsis),
                  Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomeVsExpenseLineChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')));

    final spotsIng = <FlSpot>[];
    final spotsGas = <FlSpot>[];

    for (int i = 0; i < history.length; i++) {
      spotsIng.add(FlSpot(i.toDouble(), history[i].incomeUyu));
      spotsGas.add(FlSpot(i.toDouble(), history[i].expenseUyu));
    }

    final maxVal = history.fold<double>(100.0, (max, m) => m.incomeUyu > max || m.expenseUyu > max ? (m.incomeUyu > m.expenseUyu ? m.incomeUyu : m.expenseUyu) * 1.15 : max);

    return Semantics(
      label: 'Gráfico de líneas de ingresos contra gastos por mes',
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.circle, color: Colors.green, size: 10),
                  SizedBox(width: 4),
                  Text('Ingresos', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  SizedBox(width: 16),
                  Icon(Icons.circle, color: Colors.red, size: 10),
                  SizedBox(width: 4),
                  Text('Gastos', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    maxY: maxVal,
                    minY: 0,
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (val, meta) {
                            final idx = val.toInt();
                            if (idx >= 0 && idx < history.length && idx % (history.length > 6 ? 2 : 1) == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(AppDateUtils.formatMonthShort(history[idx].month), style: const TextStyle(fontSize: 10)),
                              );
                            }
                            return const SizedBox();
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (val, meta) {
                            if (val == 0) return const SizedBox();
                            return Text('${(val / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10, color: Colors.grey));
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(spots: spotsIng, isCurved: true, color: Colors.green, barWidth: 3, dotData: const FlDotData(show: false)),
                      LineChartBarData(spots: spotsGas, isCurved: true, color: Colors.red, barWidth: 3, dotData: const FlDotData(show: false)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyBalanceBarChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')));

    return Semantics(
      label: 'Columnas del saldo mensual',
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < history.length && idx % (history.length > 6 ? 2 : 1) == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(AppDateUtils.formatMonthShort(history[idx].month), style: const TextStyle(fontSize: 10)),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (val, meta) {
                        return Text('${(val / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10, color: Colors.grey));
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: history.asMap().entries.map((e) {
                  final idx = e.key;
                  final m = e.value;
                  final isPos = m.balanceUyu >= 0;
                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: m.balanceUyu,
                        color: isPos ? Colors.green : Colors.red,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStackedCategoryExpensesChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')));

    final colors = [Colors.red, Colors.blue, Colors.orange, Colors.purple, Colors.teal];

    return Semantics(
      label: 'Columnas apiladas de gastos por categoría',
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < history.length && idx % (history.length > 6 ? 2 : 1) == 0) {
                          return Text(AppDateUtils.formatMonthShort(history[idx].month), style: const TextStyle(fontSize: 10));
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (val, meta) => Text('${(val / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: history.asMap().entries.map((e) {
                  final idx = e.key;
                  final m = e.value;
                  double runningY = 0.0;
                  final stackItems = <BarChartRodStackItem>[];
                  int cIdx = 0;

                  m.expensesByCategory.forEach((cat, uyuCents) {
                    final val = uyuCents / 100.0;
                    stackItems.add(BarChartRodStackItem(runningY, runningY + val, colors[cIdx % colors.length]));
                    runningY += val;
                    cIdx++;
                  });

                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: m.expenseUyu,
                        rodStackItems: stackItems.isNotEmpty ? stackItems : [BarChartRodStackItem(0, m.expenseUyu, Colors.red)],
                        width: 14,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStackedCardsChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) return const Card(child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')));

    final cardColors = [Colors.indigo, Colors.blue, Colors.teal, Colors.amber, Colors.deepOrange, Colors.purple];

    return Semantics(
      label: 'Columnas apiladas de tarjetas por mes',
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, meta) {
                        final idx = val.toInt();
                        if (idx >= 0 && idx < history.length && idx % (history.length > 6 ? 2 : 1) == 0) {
                          return Text(AppDateUtils.formatMonthShort(history[idx].month), style: const TextStyle(fontSize: 10));
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (val, meta) => Text('${(val / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ),
                  ),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: history.asMap().entries.map((e) {
                  final idx = e.key;
                  final m = e.value;
                  double runningY = 0.0;
                  final stackItems = <BarChartRodStackItem>[];
                  int cardIdx = 0;

                  m.expensesByCard.forEach((card, uyuCents) {
                    final val = uyuCents / 100.0;
                    stackItems.add(BarChartRodStackItem(runningY, runningY + val, cardColors[cardIdx % cardColors.length]));
                    runningY += val;
                    cardIdx++;
                  });

                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: m.cardExpenseUyuCentavos / 100.0,
                        rodStackItems: stackItems.isNotEmpty ? stackItems : [BarChartRodStackItem(0, m.cardExpenseUyuCentavos / 100.0, Colors.indigo)],
                        width: 14,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncomeByPersonTable(BuildContext context, MonthlyReportMetrics? metrics) {
    if (metrics == null || metrics.incomeByPersonAndOrigin.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Text('No hay registros de ingresos para desglose.'),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: metrics.incomeByPersonAndOrigin.entries.map((personEntry) {
            final person = personEntry.key;
            final concepts = personEntry.value;
            final totalCents = concepts.values.fold<int>(0, (sum, val) => sum + val);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(person, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      CurrencyFormatter.formatUyu(totalCents / 100.0),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ...concepts.entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 12.0, top: 2.0, bottom: 2.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('• ${e.key}', style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        Text(
                          CurrencyFormatter.formatUyu(e.value / 100.0),
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}
