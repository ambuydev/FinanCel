class MonthlyReportMetrics {
  final DateTime month;
  final int incomeUyuCentavos;
  final int expenseUyuCentavos;
  final int cardExpenseUyuCentavos;
  final Map<String, int> expensesByCategory;
  final Map<String, int> expensesByCard;
  final Map<String, Map<String, int>> incomeByPersonAndOrigin;

  const MonthlyReportMetrics({
    required this.month,
    this.incomeUyuCentavos = 0,
    this.expenseUyuCentavos = 0,
    this.cardExpenseUyuCentavos = 0,
    this.expensesByCategory = const {},
    this.expensesByCard = const {},
    this.incomeByPersonAndOrigin = const {},
  });

  double get incomeUyu => incomeUyuCentavos / 100.0;
  double get expenseUyu => expenseUyuCentavos / 100.0;
  int get balanceUyuCentavos => incomeUyuCentavos - expenseUyuCentavos;
  double get balanceUyu => balanceUyuCentavos / 100.0;

  double get cardExpensePercentage {
    if (expenseUyuCentavos == 0) return 0.0;
    return (cardExpenseUyuCentavos / expenseUyuCentavos) * 100.0;
  }
}

class ReportSummary {
  final MonthlyReportMetrics? lastMonthMetrics;
  final int negativeBalanceMonthCount;
  final List<MonthlyReportMetrics> monthlyHistory;

  const ReportSummary({
    this.lastMonthMetrics,
    this.negativeBalanceMonthCount = 0,
    this.monthlyHistory = const [],
  });
}
