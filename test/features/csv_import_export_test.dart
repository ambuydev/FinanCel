import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/importacion/domain/csv_service.dart';
import 'package:financel/features/movimientos/domain/transaction.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/movimientos/data/transaction_repository.dart';
import 'package:financel/features/cuotas/data/installment_repository.dart';
import 'package:financel/features/recurrentes/data/recurring_repository.dart';

void main() {
  group('Pruebas de Exportación e Importación CSV Idempotente con Validación', () {
    test('1. Exportación de Movimientos a CSV (UTF-8, separador ;)', () {
      final now = DateTime.now();
      final txs = [
        Transaction(
          id: 'tx_exp_101',
          month: DateTime(2026, 12, 1),
          date: DateTime(2026, 12, 15),
          type: MovementType.expense,
          concept: 'Supermercado Disco',
          category: ConceptCategory.cashAndGroceries,
          person: 'Papá',
          cardMedia: 'VISA',
          amountUyu: 1524.50,
          amountUsd: 0.0,
          status: TransactionStatus.real,
          note: 'Compra semanal',
          createdBy: 'user_test',
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final csv = CsvService.exportTransactionsToCsv(txs);

      expect(csv, contains('id;mes;fecha;tipo;concepto;categoria;persona;medio;montoUyu;montoUsd;estado;nota;anulado'));
      expect(csv, contains('tx_exp_101;2026-12-01;2026-12-15;expense;Supermercado Disco;Efectivo y super;Papá;VISA;1524.50;0.00;real;Compra semanal;false'));
    });

    test('2. Validación por fila y reporte de errores al importar CSV', () {
      const csvContentWithErrors = '''id;mes;fecha;tipo;concepto;categoria;persona;medio;montoUyu;montoUsd;estado;nota;anulado
tx_valid_1;2026-12-01;2026-12-10;gasto;Farmacia;Otros;Mamá;OCA;850.00;0.00;real;;false
tx_bad_concept;2026-12-01;2026-12-10;gasto;;Otros;Mamá;OCA;850.00;0.00;real;;false
tx_bad_amount;2026-12-01;2026-12-10;gasto;Supermercado;Otros;Mamá;OCA;0.00;0.00;real;;false
''';

      final preview = CsvService.parseAndValidateTransactionsCsv(csvContentWithErrors, []);

      expect(preview.totalValidCount, 1);
      expect(preview.validTransactions.first.concept, 'Farmacia');
      expect(preview.hasErrors, isTrue);
      expect(preview.rowErrors.length, 2);

      // Verify row error line numbers and messages
      expect(preview.rowErrors[0].rowNumber, 3);
      expect(preview.rowErrors[0].errorMessage, contains('concepto no puede estar vacío'));

      expect(preview.rowErrors[1].rowNumber, 4);
      expect(preview.rowErrors[1].errorMessage, contains('monto UYU o USD debe ser mayor a cero'));
    });

    test('3. Importación idempotente: Si el ID ya existe, actualiza en lugar de duplicar', () async {
      final txRepo = TransactionRepository();
      final instRepo = InstallmentRepository();
      final recRepo = RecurringRepository();

      final existingTx = Transaction(
        id: 'tx_existing_1',
        month: DateTime(2026, 12, 1),
        type: MovementType.expense,
        concept: 'Concepto Antiguo',
        category: ConceptCategory.others,
        amountUyu: 100.0,
        createdBy: 'test',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      );

      await txRepo.saveTransaction('test_hogar_123', existingTx);

      const csvContentUpdate = '''id;mes;fecha;tipo;concepto;categoria;persona;medio;montoUyu;montoUsd;estado;nota;anulado
tx_existing_1;2026-12-01;2026-12-15;gasto;Concepto Actualizado Idempotente;Otros;Papá;VISA;500.00;0.00;real;;false
tx_brand_new_2;2026-12-01;2026-12-16;gasto;Concepto Nuevo 2;Otros;Papá;VISA;300.00;0.00;real;;false
''';

      final existingList = await txRepo.streamTransactions('test_hogar_123').first;
      final preview = CsvService.parseAndValidateTransactionsCsv(csvContentUpdate, existingList);

      expect(preview.totalValidCount, 2);
      expect(preview.existingIdsCount, 1);
      expect(preview.newIdsCount, 1);

      // Commit import idempotently
      await CsvService.commitImport(
        householdId: 'test_hogar_123',
        previewData: preview,
        txRepo: txRepo,
        instRepo: instRepo,
        recRepo: recRepo,
      );

      final updatedList = await txRepo.streamTransactions('test_hogar_123').first;
      final updatedTx = updatedList.firstWhere((t) => t.id == 'tx_existing_1');

      // Verify original record updated in place without duplicate
      expect(updatedTx.concept, 'Concepto Actualizado Idempotente');
      expect(updatedTx.amountUyu, 500.0);
      expect(updatedList.where((t) => t.id == 'tx_existing_1').length, 1);
    });
  });
}
