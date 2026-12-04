import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/report_summary.dart';
import 'reports_controller.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider);
    final loc = LocalizationService();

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
              '${loc.text("resumen_ultimo_mes")} (${lastMonth != null ? AppDateUtils.formatMonthFull(lastMonth.month) : "Sin datos"})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildLastMonthSummaryCards(context, lastMonth, summary.negativeBalanceMonthCount),
            const SizedBox(height: 24),

            // 2. Gráfico de Líneas: Ingresos vs Gastos por mes
            Text('${loc.text("ingresos_vs_gastos_mes")} (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildIncomeVsExpenseLineChart(context, history),
            const SizedBox(height: 24),

            // 3. Gráfico de Barras: Saldo Mensual
            Text('${loc.text("saldo_mensual")} (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildMonthlyBalanceBarChart(context, history),
            const SizedBox(height: 24),

            // 4. Gráfico de Torta: Gastos por Categoría
            Text('${loc.text("gastos_categoria")} (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildCategoryExpensePieChart(context, lastMonth?.expensesByCategory),
            const SizedBox(height: 24),

            // 5. Gráfico de Barras Apiladas: Tarjetas por Mes
            Text('${loc.text("tarjetas_por_mes")} (UYU)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildCardMonthlyBarChart(context, history),
            const SizedBox(height: 24),

            // 6. Ingresos por Persona y Origen
            Text(loc.text('ingresos_persona_origen'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildIncomeByPersonCards(context, lastMonth?.incomeByPersonAndOrigin),
          ],
        ),
      ),
    );
  }

  Widget _buildLastMonthSummaryCards(BuildContext context, MonthlyReportMetrics? metrics, int negativeMonths) {
    final loc = LocalizationService();
    if (metrics == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(loc.text('sin_datos_resumen')),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricSummaryCard(
                title: loc.text('gastos'),
                amountUyu: metrics.expenseUyu,
                amountUsd: 0.0,
                color: Colors.red,
                icon: Icons.trending_down,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricSummaryCard(
                title: loc.text('ingresos'),
                amountUyu: metrics.incomeUyu,
                amountUsd: 0.0,
                color: Colors.green,
                icon: Icons.trending_up,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricSummaryCard(
                title: loc.text('saldo'),
                amountUyu: metrics.balanceUyu,
                amountUsd: 0.0,
                color: metrics.balanceUyu >= 0 ? Colors.green : Colors.red,
                icon: Icons.account_balance_wallet,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Meses en Rojo', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Chip(
                        avatar: Icon(Icons.warning, size: 16, color: negativeMonths > 0 ? Colors.red : Colors.green),
                        label: Text('$negativeMonths ${negativeMonths == 1 ? "mes" : "meses"}', style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIncomeVsExpenseLineChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')),
      );
    }

    final recentHistory = history.length > 6 ? history.sublist(history.length - 6) : history;

    return AspectRatio(
      aspectRatio: 1.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < recentHistory.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            AppDateUtils.formatMonthShort(recentHistory[idx].month),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              lineBarsData: [
                // Linea de Ingresos (Verde)
                LineChartBarData(
                  spots: List.generate(recentHistory.length, (i) => FlSpot(i.toDouble(), recentHistory[i].incomeUyu)),
                  isCurved: true,
                  color: Colors.green,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
                // Linea de Gastos (Rojo)
                LineChartBarData(
                  spots: List.generate(recentHistory.length, (i) => FlSpot(i.toDouble(), recentHistory[i].expenseUyu)),
                  isCurved: true,
                  color: Colors.red,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyBalanceBarChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')),
      );
    }

    final recentHistory = history.length > 6 ? history.sublist(history.length - 6) : history;

    return AspectRatio(
      aspectRatio: 1.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: BarChart(
            BarChartData(
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < recentHistory.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            AppDateUtils.formatMonthShort(recentHistory[idx].month),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              barGroups: List.generate(recentHistory.length, (i) {
                final saldo = recentHistory[i].balanceUyu;
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: saldo,
                      color: saldo >= 0 ? Colors.green : Colors.red,
                      width: 14,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryExpensePieChart(BuildContext context, Map<String, int>? expensesByCategory) {
    if (expensesByCategory == null || expensesByCategory.isEmpty) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')),
      );
    }

    final double total = expensesByCategory.values.fold(0.0, (sum, val) => sum + (val / 100.0));
    final colors = [Colors.indigo, Colors.teal, Colors.orange, Colors.purple, Colors.red, Colors.blue];

    int colorIdx = 0;
    final sections = expensesByCategory.entries.map((entry) {
      final amountUyu = entry.value / 100.0;
      final percentage = total > 0 ? (amountUyu / total) * 100 : 0.0;
      final color = colors[colorIdx % colors.length];
      colorIdx++;

      return PieChartSectionData(
        color: color,
        value: amountUyu,
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 50,
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return AspectRatio(
      aspectRatio: 1.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: PieChart(
                  PieChartData(
                    sections: sections,
                    centerSpaceRadius: 30,
                    sectionsSpace: 2,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: expensesByCategory.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.0),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 10, color: Colors.indigo),
                        const SizedBox(width: 4),
                        Text('${entry.key}: ${CurrencyFormatter.formatUyu(entry.value / 100.0)}', style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCardMonthlyBarChart(BuildContext context, List<MonthlyReportMetrics> history) {
    if (history.isEmpty) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')),
      );
    }

    final recentHistory = history.length > 6 ? history.sublist(history.length - 6) : history;

    return AspectRatio(
      aspectRatio: 1.7,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: BarChart(
            BarChartData(
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx >= 0 && idx < recentHistory.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            AppDateUtils.formatMonthShort(recentHistory[idx].month),
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              barGroups: List.generate(recentHistory.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: recentHistory[i].expenseUyu,
                      color: Colors.indigo,
                      width: 14,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIncomeByPersonCards(BuildContext context, Map<String, Map<String, int>>? incomeByPerson) {
    if (incomeByPerson == null || incomeByPerson.isEmpty) {
      return const Card(
        child: Padding(padding: EdgeInsets.all(16.0), child: Text('Sin datos históricos.')),
      );
    }

    return Column(
      children: incomeByPerson.entries.map((entry) {
        final totalPersonCentavos = entry.value.values.fold(0, (sum, val) => sum + val);
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.green,
              child: Icon(Icons.person, color: Colors.white, size: 20),
            ),
            title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: Text(
              CurrencyFormatter.formatUyu(totalPersonCentavos / 100.0),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MetricSummaryCard extends StatelessWidget {
  final String title;
  final double amountUyu;
  final double amountUsd;
  final Color color;
  final IconData icon;

  const _MetricSummaryCard({
    required this.title,
    required this.amountUyu,
    required this.amountUsd,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              CurrencyFormatter.formatPair(amountUyu, amountUsd),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
