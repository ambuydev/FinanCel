import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/mantenimiento/data/maintenance_service.dart';
import 'package:financel/features/movimientos/domain/transaction.dart';
import 'package:financel/features/movimientos/data/transaction_repository.dart';
import 'package:financel/features/cuotas/domain/installment.dart';

void main() {
  group('MaintenanceService Tests', () {
    late MaintenanceService service;
    late TransactionRepository txRepo;

    setUp(() {
      service = MaintenanceService();
      txRepo = TransactionRepository();
    });

    test('normalizes text and concepts correctly', () {
      expect(MaintenanceService.normalizeText('  Supermercado   Disco   '), equals('Supermercado Disco'));
    });

    test('finds duplicate transactions', () {
      final now = DateTime(2026, 12, 1);

      final tx1 = Transaction(
        id: 't1',
        month: now,
        type: MovementType.expense,
        concept: 'Supermercado',
        category: ConceptCategory.cashAndGroceries,
        amountUyu: 1500.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1, 10, 0),
        updatedAt: DateTime(2026, 12, 1, 10, 0),
      );

      final tx2 = Transaction(
        id: 't2',
        month: now,
        type: MovementType.expense,
        concept: ' Supermercado ',
        category: ConceptCategory.cashAndGroceries,
        amountUyu: 1500.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1, 10, 5),
        updatedAt: DateTime(2026, 12, 1, 10, 5),
      );

      final tx3 = Transaction(
        id: 't3',
        month: now,
        type: MovementType.expense,
        concept: 'Farmacia',
        category: ConceptCategory.others,
        amountUyu: 500.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1, 11, 0),
        updatedAt: DateTime(2026, 12, 1, 11, 0),
      );

      final duplicates = service.findDuplicateTransactions([tx1, tx2, tx3]);

      expect(duplicates.length, equals(1));
      expect(duplicates.first.length, equals(2));
    });

    test('merges duplicate transactions by keeping oldest', () async {
      final now = DateTime(2026, 12, 1);

      final tx1 = Transaction(
        id: 't1',
        month: now,
        type: MovementType.expense,
        concept: 'Supermercado',
        category: ConceptCategory.cashAndGroceries,
        amountUyu: 1500.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1, 10, 0),
        updatedAt: DateTime(2026, 12, 1, 10, 0),
      );

      final tx2 = Transaction(
        id: 't2',
        month: now,
        type: MovementType.expense,
        concept: 'Supermercado',
        category: ConceptCategory.cashAndGroceries,
        amountUyu: 1500.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1, 10, 5),
        updatedAt: DateTime(2026, 12, 1, 10, 5),
      );

      await txRepo.saveTransaction('hogar_123', tx1);
      await txRepo.saveTransaction('hogar_123', tx2);

      final duplicates = service.findDuplicateTransactions([tx1, tx2]);
      final mergedCount = await service.mergeDuplicates(
        duplicateGroups: duplicates,
        householdId: 'hogar_123',
        txRepo: txRepo,
      );

      expect(mergedCount, equals(1));

      final list = await txRepo.streamTransactions('hogar_123').first;
      final t1 = list.firstWhere((t) => t.id == 't1');
      final t2 = list.firstWhere((t) => t.id == 't2');

      expect(t1.isCanceled, isFalse);
      expect(t2.isCanceled, isTrue);
    });

    test('audits installment consistency', () {
      final i1 = Installment(
        id: 'i1',
        card: 'VISA',
        description: 'Televisor',
        amountUyu: 2500.0,
        firstInstallmentMonth: DateTime.now(),
        totalInstallments: 10,
        createdAt: DateTime.now(),
      );

      final i2 = Installment(
        id: 'i2',
        card: 'OCA',
        description: 'Error Cuotas',
        amountUyu: 0.0,
        firstInstallmentMonth: DateTime.now(),
        totalInstallments: 0,
        createdAt: DateTime.now(),
      );

      final issues = service.auditInstallmentsConsistency([i1, i2]);
      expect(issues, equals(1));
    });
  });
}
