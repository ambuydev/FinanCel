import '../../movimientos/domain/transaction.dart';
import '../../cuotas/domain/installment.dart';
import '../../recurrentes/domain/recurring_expense.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../../core/utils/date_utils.dart';

class AmountPair {
  final double uyu;
  final double usd;

  const AmountPair({this.uyu = 0.0, this.usd = 0.0});

  AmountPair operator +(AmountPair other) {
    return AmountPair(uyu: uyu + other.uyu, usd: usd + other.usd);
  }

  AmountPair operator -(AmountPair other) {
    return AmountPair(uyu: uyu - other.uyu, usd: usd - other.usd);
  }
}

class CardProjection {
  final String card;
  final List<Installment> activeInstallments;
  final List<RecurringExpense> activeRecurring;
  final double totalUyu;
  final double totalUsd;

  const CardProjection({
    required this.card,
    required this.activeInstallments,
    required this.activeRecurring,
    required this.totalUyu,
    required this.totalUsd,
  });
}

class IncomeByPerson {
  final String person;
  final Map<String, AmountPair> byConcept;
  final AmountPair total;

  const IncomeByPerson({
    required this.person,
    required this.byConcept,
    required this.total,
  });
}

class MonthlySummary {
  final DateTime month;
  final AmountPair totalIncome;
  final AmountPair totalExpenses;
  final AmountPair totalPaid;
  final AmountPair difference; // expenses - paid
  final AmountPair balance; // income - expenses
  final Map<String, IncomeByPerson> incomeByPerson;
  final Map<String, CardProjection> cardProjections;
  final List<Transaction> realTransactions;
  final List<Installment> activeInstallments;
  final List<RecurringExpense> activeRecurring;

  const MonthlySummary({
    required this.month,
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalPaid,
    required this.difference,
    required this.balance,
    required this.incomeByPerson,
    required this.cardProjections,
    required this.realTransactions,
    required this.activeInstallments,
    required this.activeRecurring,
  });
}

class BudgetCalculator {
  static Map<String, CardProjection> calculateCardProjections({
    required List<String> creditCards,
    required List<Installment> installments,
    required List<RecurringExpense> recurringList,
    required DateTime targetMonth,
  }) {
    final Map<String, CardProjection> projections = {};

    for (final card in creditCards) {
      final activeInst = installments
          .where((i) => i.card.toUpperCase() == card.toUpperCase() && i.isActiveInMonth(targetMonth))
          .toList();

      final activeRec = recurringList
          .where((r) => r.card.toUpperCase() == card.toUpperCase() && r.isActiveInMonth(targetMonth))
          .toList();

      double totalUyu = 0.0;
      double totalUsd = 0.0;

      for (final i in activeInst) {
        totalUyu += i.amountUyu;
        totalUsd += i.amountUsd;
      }

      for (final r in activeRec) {
        totalUyu += r.amountUyu;
        totalUsd += r.amountUsd;
      }

      projections[card] = CardProjection(
        card: card,
        activeInstallments: activeInst,
        activeRecurring: activeRec,
        totalUyu: totalUyu,
        totalUsd: totalUsd,
      );
    }

    return projections;
  }

  static MonthlySummary calculateMonthlySummary({
    required List<Transaction> transactions,
    required List<Installment> installments,
    required List<RecurringExpense> recurringList,
    required DateTime targetMonth,
    List<String> creditCardsCatalog = Household.defaultCards,
  }) {
    // 1. Filter valid transactions for target month
    final monthTransactions = transactions.where((t) {
      return !t.isCanceled && AppDateUtils.isSameMonth(t.month, targetMonth);
    }).toList();

    final realExpenses = monthTransactions.where((t) => t.type == MovementType.expense).toList();
    final realIncomes = monthTransactions.where((t) => t.type == MovementType.income).toList();
    final realPayments = monthTransactions.where((t) => t.type == MovementType.payment).toList();

    // 2. Card projections
    final cardProjections = calculateCardProjections(
      creditCards: creditCardsCatalog,
      installments: installments,
      recurringList: recurringList,
      targetMonth: targetMonth,
    );

    // 3. Rule 2: Calculate total Gastos for targetMonth
    double totalExpensesUyu = 0.0;
    double totalExpensesUsd = 0.0;

    final Set<String> cardsWithRealMovements = {};

    for (final t in realExpenses) {
      final cardName = t.cardMedia ?? (creditCardsCatalog.contains(t.concept) ? t.concept : null);
      if (cardName != null && cardName.isNotEmpty) {
        cardsWithRealMovements.add(cardName.toUpperCase());
      }
      totalExpensesUyu += t.amountUyu;
      totalExpensesUsd += t.amountUsd;
    }

    // For cards without real movements, project active installments + recurring (Rule 2)
    for (final entry in cardProjections.entries) {
      final cardUpper = entry.key.toUpperCase();
      if (!cardsWithRealMovements.contains(cardUpper)) {
        totalExpensesUyu += entry.value.totalUyu;
        totalExpensesUsd += entry.value.totalUsd;
      }
    }

    // 4. Rule 5: Income grouped by person & concept
    final Map<String, Map<String, AmountPair>> incomeByPersonAndConcept = {};
    double totalIncomeUyu = 0.0;
    double totalIncomeUsd = 0.0;

    for (final inc in realIncomes) {
      final person = inc.person.isEmpty ? 'Sin asignar' : inc.person;
      final concept = inc.concept;

      totalIncomeUyu += inc.amountUyu;
      totalIncomeUsd += inc.amountUsd;

      incomeByPersonAndConcept.putIfAbsent(person, () => {});
      final currentAmount = incomeByPersonAndConcept[person]![concept] ?? const AmountPair();

      incomeByPersonAndConcept[person]![concept] = AmountPair(
        uyu: currentAmount.uyu + inc.amountUyu,
        usd: currentAmount.usd + inc.amountUsd,
      );
    }

    final Map<String, IncomeByPerson> parsedIncomeByPerson = {};
    incomeByPersonAndConcept.forEach((person, conceptsMap) {
      double pUyu = 0.0;
      double pUsd = 0.0;
      for (final amt in conceptsMap.values) {
        pUyu += amt.uyu;
        pUsd += amt.usd;
      }
      parsedIncomeByPerson[person] = IncomeByPerson(
        person: person,
        byConcept: conceptsMap,
        total: AmountPair(uyu: pUyu, usd: pUsd),
      );
    });

    // 5. Rule 4: Pagado & Diferencia
    double totalPaidUyu = 0.0;
    double totalPaidUsd = 0.0;
    for (final p in realPayments) {
      totalPaidUyu += p.amountUyu;
      totalPaidUsd += p.amountUsd;
    }

    final totalExpenses = AmountPair(uyu: totalExpensesUyu, usd: totalExpensesUsd);
    final totalIncome = AmountPair(uyu: totalIncomeUyu, usd: totalIncomeUsd);
    final totalPaid = AmountPair(uyu: totalPaidUyu, usd: totalPaidUsd);
    final difference = totalExpenses - totalPaid;
    final balance = totalIncome - totalExpenses;

    final activeInstallments = installments.where((i) => i.isActiveInMonth(targetMonth)).toList();
    final activeRecurring = recurringList.where((r) => r.isActiveInMonth(targetMonth)).toList();

    return MonthlySummary(
      month: targetMonth,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      totalPaid: totalPaid,
      difference: difference,
      balance: balance,
      incomeByPerson: parsedIncomeByPerson,
      cardProjections: cardProjections,
      realTransactions: monthTransactions,
      activeInstallments: activeInstallments,
      activeRecurring: activeRecurring,
    );
  }

  static AmountPair calculateCumulativeIncome({
    required List<Transaction> transactions,
    required DateTime startMonth,
    required DateTime endMonth,
  }) {
    final startVal = startMonth.year * 12 + startMonth.month;
    final endVal = endMonth.year * 12 + endMonth.month;

    double uyu = 0.0;
    double usd = 0.0;

    for (final t in transactions) {
      if (t.isCanceled || t.type != MovementType.income || t.status != TransactionStatus.real) {
        continue;
      }
      final tVal = t.month.year * 12 + t.month.month;
      if (tVal >= startVal && tVal <= endVal) {
        uyu += t.amountUyu;
        usd += t.amountUsd;
      }
    }

    return AmountPair(uyu: uyu, usd: usd);
  }

  static AmountPair calculateCumulativeExpenses({
    required List<Transaction> transactions,
    required DateTime startMonth,
    required DateTime endMonth,
  }) {
    final startVal = startMonth.year * 12 + startMonth.month;
    final endVal = endMonth.year * 12 + endMonth.month;

    double uyu = 0.0;
    double usd = 0.0;

    for (final t in transactions) {
      if (t.isCanceled || t.type != MovementType.expense || t.status != TransactionStatus.real) {
        continue;
      }
      final tVal = t.month.year * 12 + t.month.month;
      if (tVal >= startVal && tVal <= endVal) {
        uyu += t.amountUyu;
        usd += t.amountUsd;
      }
    }

    return AmountPair(uyu: uyu, usd: usd);
  }
}
