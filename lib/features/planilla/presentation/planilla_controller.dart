import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../movimientos/data/transaction_repository.dart';
import '../../movimientos/domain/transaction.dart';
import '../../cuotas/data/installment_repository.dart';
import '../../cuotas/domain/installment.dart';
import '../../recurrentes/data/recurring_repository.dart';
import '../../recurrentes/domain/recurring_expense.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../hogar/domain/household.dart';
import '../domain/budget_calculator.dart';
import '../../../core/utils/date_utils.dart';

// Repository Providers
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository();
});

final installmentRepositoryProvider = Provider<InstallmentRepository>((ref) {
  return InstallmentRepository();
});

final recurringRepositoryProvider = Provider<RecurringRepository>((ref) {
  return RecurringRepository();
});

// Selected Month Notifier
class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => DateTime.now();

  void setMonth(DateTime month) => state = month;
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(SelectedMonthNotifier.new);

// Streams
final transactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamTransactions(householdId);
});

final recentTransactionsStreamProvider = StreamProvider<List<Transaction>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamRecentTransactions(householdId, limit: 10);
});

final pendingSyncStreamProvider = StreamProvider<bool>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(false);
  return repo.streamHasPendingWrites(householdId);
});

final installmentsStreamProvider = StreamProvider<List<Installment>>((ref) {
  final repo = ref.watch(installmentRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamInstallments(householdId);
});

final recurringStreamProvider = StreamProvider<List<RecurringExpense>>((ref) {
  final repo = ref.watch(recurringRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamRecurring(householdId);
});

// Summary Providers
final monthlySummaryProvider = Provider<MonthlySummary>((ref) {
  final transactions = ref.watch(transactionsStreamProvider).value ?? [];
  final installments = ref.watch(installmentsStreamProvider).value ?? [];
  final recurringList = ref.watch(recurringStreamProvider).value ?? [];
  final household = ref.watch(householdStreamProvider).value ?? Household(id: '', name: 'Mi Hogar', creatorId: '', createdAt: DateTime.now());
  final targetMonth = ref.watch(selectedMonthProvider);

  return BudgetCalculator.calculateMonthlySummary(
    transactions: transactions,
    installments: installments,
    recurringList: recurringList,
    targetMonth: targetMonth,
    creditCardsCatalog: household.creditCards,
  );
});

final nextMonthProjectionProvider = Provider<MonthlySummary>((ref) {
  final transactions = ref.watch(transactionsStreamProvider).value ?? [];
  final installments = ref.watch(installmentsStreamProvider).value ?? [];
  final recurringList = ref.watch(recurringStreamProvider).value ?? [];
  final household = ref.watch(householdStreamProvider).value ?? Household(id: '', name: 'Mi Hogar', creatorId: '', createdAt: DateTime.now());
  final selectedMonth = ref.watch(selectedMonthProvider);
  final nextMonth = AppDateUtils.nextMonth(selectedMonth);

  return BudgetCalculator.calculateMonthlySummary(
    transactions: transactions,
    installments: installments,
    recurringList: recurringList,
    targetMonth: nextMonth,
    creditCardsCatalog: household.creditCards,
  );
});
