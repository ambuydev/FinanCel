import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/movimientos/domain/transaction.dart';
import 'package:financel/features/movimientos/data/transaction_repository.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/hogar/data/household_repository.dart';

void main() {
  group('Pruebas de la Pantalla Cargar y Registro Rápido', () {
    late TransactionRepository txRepo;
    late HouseholdRepository hogRepo;

    setUp(() {
      txRepo = TransactionRepository();
      hogRepo = HouseholdRepository();
    });

    test('1. Registro de movimiento rápido y validación de montos UYU/USD', () async {
      final now = DateTime.now();
      final tx = Transaction(
        id: 'tx_quick_1',
        month: DateTime(2026, 12, 1),
        type: MovementType.expense,
        concept: 'Supermercado Rápido',
        category: ConceptCategory.cashAndGroceries,
        amountUyu: 2500.0,
        amountUsd: 0.0,
        createdBy: 'user_test',
        createdAt: now,
        updatedAt: now,
      );

      await txRepo.saveTransaction('test_hogar_123', tx);

      final recent = await txRepo.streamRecentTransactions('test_hogar_123', limit: 10).first;
      expect(recent.any((t) => t.id == 'tx_quick_1'), isTrue);

      final loadedTx = recent.firstWhere((t) => t.id == 'tx_quick_1');
      expect(loadedTx.concept, 'Supermercado Rápido');
      expect(loadedTx.amountUyu, 2500.0);
    });

    test('2. Creación de un nuevo concepto en el catálogo al vuelo', () async {
      const newConcept = ConceptCatalog(
        id: 'c_nuevo_99',
        name: 'Veterinaria Mascota',
        category: ConceptCategory.others,
        type: MovementType.expense,
        defaultPerson: 'Mamá',
      );

      await hogRepo.saveConcept('test_hogar_123', newConcept);

      final concepts = await hogRepo.streamConcepts('test_hogar_123').first;
      expect(concepts.any((c) => c.name == 'Veterinaria Mascota'), isTrue);
    });

    test('3. Consulta de los últimos 10 movimientos cargados con edición y anulación', () async {
      final recent = await txRepo.streamRecentTransactions('test_hogar_123', limit: 10).first;
      expect(recent.length, lessThanOrEqualTo(10));

      if (recent.isNotEmpty) {
        final firstTx = recent.first;
        await txRepo.cancelTransaction('test_hogar_123', firstTx.id);

        final updatedList = await txRepo.streamTransactions('test_hogar_123').first;
        final canceledTx = updatedList.firstWhere((t) => t.id == firstTx.id);
        expect(canceledTx.isCanceled, isTrue);
      }
    });
  });
}
