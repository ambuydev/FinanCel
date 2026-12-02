import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/reports_repository.dart';
import '../domain/report_summary.dart';
import '../../planilla/presentation/planilla_controller.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>((ref) {
  return ReportsRepository();
});

final reportSummaryProvider = Provider<ReportSummary>((ref) {
  final repo = ref.watch(reportsRepositoryProvider);
  final transactions = ref.watch(transactionsStreamProvider).value ?? [];
  final installments = ref.watch(installmentsStreamProvider).value ?? [];
  final recurringList = ref.watch(recurringStreamProvider).value ?? [];

  return repo.calculateReportSummary(
    transactions: transactions,
    installments: installments,
    recurringList: recurringList,
  );
});
