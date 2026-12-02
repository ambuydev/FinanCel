import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/movimientos/domain/transaction.dart';
import 'package:financel/features/cuotas/domain/installment.dart';
import 'package:financel/features/recurrentes/domain/recurring_expense.dart';
import 'package:financel/features/hogar/domain/household.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/planilla/domain/budget_calculator.dart';

void main() {
  group('Pruebas de aceptación de la especificación', () {
    test('1. Cuota oct-2026 3 cuotas: activa oct, nov y dic-2026; en dic-2026 es 3/3 y no aparece en ene-2027', () {
      final cuota3 = Installment(
        id: 'c1',
        card: 'OCA',
        description: 'Electro 3 cuotas',
        amountUyu: 1000,
        firstInstallmentMonth: DateTime(2026, 10, 1),
        totalInstallments: 3,
        createdAt: DateTime(2026, 10, 1),
      );

      expect(cuota3.isActiveInMonth(DateTime(2026, 10, 1)), isTrue);
      expect(cuota3.isActiveInMonth(DateTime(2026, 11, 1)), isTrue);
      expect(cuota3.isActiveInMonth(DateTime(2026, 12, 1)), isTrue);
      expect(cuota3.isActiveInMonth(DateTime(2027, 1, 1)), isFalse);

      expect(cuota3.installmentTag(DateTime(2026, 10, 1)), '1/3');
      expect(cuota3.installmentTag(DateTime(2026, 11, 1)), '2/3');
      expect(cuota3.installmentTag(DateTime(2026, 12, 1)), '3/3');
    });

    test('2. Cuota ago-2026 10 cuotas: en dic-2026 es 5/10, en ene-2027 es 6/10 y termina en may-2027', () {
      final cuota10 = Installment(
        id: 'c2',
        card: 'VISA',
        description: 'Muebles 10 cuotas',
        amountUyu: 2530.78,
        firstInstallmentMonth: DateTime(2026, 8, 1),
        totalInstallments: 10,
        createdAt: DateTime(2026, 8, 1),
      );

      expect(cuota10.installmentTag(DateTime(2026, 12, 1)), '5/10');
      expect(cuota10.installmentTag(DateTime(2027, 1, 1)), '6/10');
      expect(cuota10.installmentTag(DateTime(2027, 5, 1)), '10/10');

      expect(cuota10.lastInstallmentMonth, DateTime(2027, 5, 1));
      expect(cuota10.isActiveInMonth(DateTime(2027, 5, 1)), isTrue);
      expect(cuota10.isActiveInMonth(DateTime(2027, 6, 1)), isFalse);
    });

    test('3. Recurrente desde dic-2026 y hasta null: aparece en todos los meses desde dic-2026', () {
      final recurrente = RecurringExpense(
        id: 'r1',
        card: 'VISA',
        description: 'Suscripción streaming',
        amountUyu: 4000.0,
        startDate: DateTime(2026, 12, 1),
        endDate: null,
        createdAt: DateTime(2026, 12, 1),
      );

      expect(recurrente.isActiveInMonth(DateTime(2026, 11, 1)), isFalse);
      expect(recurrente.isActiveInMonth(DateTime(2026, 12, 1)), isTrue);
      expect(recurrente.isActiveInMonth(DateTime(2027, 1, 1)), isTrue);
      expect(recurrente.isActiveInMonth(DateTime(2030, 6, 1)), isTrue);
    });

    test('4. Proyección ene-2027 por tarjeta (UYU): VISA 6.530,78; OCA 32.314,76; CABAL 7.151,74; Itaú 10.878,00; Santander 1.524,00. Total 58.399,28', () {
      final targetMonth = DateTime(2027, 1, 1);

      final installments = [
        Installment(id: 'c_ago_10', card: 'VISA', description: 'Muebles', amountUyu: 2530.78, firstInstallmentMonth: DateTime(2026, 8, 1), totalInstallments: 10, createdAt: DateTime(2026, 8, 1)),
        Installment(id: 'c_oca', card: 'OCA', description: 'Reforma', amountUyu: 32314.76, firstInstallmentMonth: DateTime(2026, 12, 1), totalInstallments: 6, createdAt: DateTime(2026, 12, 1)),
        Installment(id: 'c_cabal', card: 'CABAL', description: 'Tecnología', amountUyu: 7151.74, firstInstallmentMonth: DateTime(2026, 12, 1), totalInstallments: 12, createdAt: DateTime(2026, 12, 1)),
        Installment(id: 'c_itau', card: 'Itaú', description: 'Pasajes', amountUyu: 10878.00, firstInstallmentMonth: DateTime(2027, 1, 1), totalInstallments: 3, createdAt: DateTime(2027, 1, 1)),
        Installment(id: 'c_sant', card: 'Santander', description: 'Indumentaria', amountUyu: 1524.00, firstInstallmentMonth: DateTime(2026, 12, 1), totalInstallments: 4, createdAt: DateTime(2026, 12, 1)),
      ];

      final recurringList = [
        RecurringExpense(id: 'r_visa', card: 'VISA', description: 'Streaming', amountUyu: 4000.0, startDate: DateTime(2026, 12, 1), createdAt: DateTime(2026, 12, 1)),
      ];

      final projections = BudgetCalculator.calculateCardProjections(
        creditCards: const ['VISA', 'OCA', 'CABAL', 'Itaú', 'Santander'],
        installments: installments,
        recurringList: recurringList,
        targetMonth: targetMonth,
      );

      expect(projections['VISA']!.totalUyu, closeTo(6530.78, 0.01));
      expect(projections['OCA']!.totalUyu, closeTo(32314.76, 0.01));
      expect(projections['CABAL']!.totalUyu, closeTo(7151.74, 0.01));
      expect(projections['Itaú']!.totalUyu, closeTo(10878.00, 0.01));
      expect(projections['Santander']!.totalUyu, closeTo(1524.00, 0.01));

      final totalProyectado = projections.values.fold<double>(0.0, (sum, p) => sum + p.totalUyu);
      expect(totalProyectado, closeTo(58399.28, 0.01));
    });

    test('5. Mes nov-2026 (real): ingresos 157.180; gastos 181.620; saldo -24.440', () {
      final targetMonth = DateTime(2026, 11, 1);
      final now = DateTime(2026, 11, 1);

      final transactions = [
        Transaction(id: 't1', month: targetMonth, date: now, type: MovementType.income, concept: 'Sueldo', category: ConceptCategory.income, amountUyu: 157180.0, createdBy: 'u', createdAt: now, updatedAt: now),
        Transaction(id: 't2', month: targetMonth, date: now, type: MovementType.expense, concept: 'VISA', category: ConceptCategory.creditCards, cardMedia: 'VISA', amountUyu: 181620.0, createdBy: 'u', createdAt: now, updatedAt: now),
      ];

      final summary = BudgetCalculator.calculateMonthlySummary(
        transactions: transactions,
        installments: [],
        recurringList: [],
        targetMonth: targetMonth,
      );

      expect(summary.totalIncome.uyu, closeTo(157180.0, 0.01));
      expect(summary.totalExpenses.uyu, closeTo(181620.0, 0.01));
      expect(summary.balance.uyu, closeTo(-24440.0, 0.01));
    });
  });
}
