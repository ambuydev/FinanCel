import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/cuotas/domain/installment.dart';
import 'package:financel/features/recurrentes/domain/recurring_expense.dart';
import 'package:financel/features/cuotas/data/installment_repository.dart';
import 'package:financel/features/recurrentes/data/recurring_repository.dart';

void main() {
  group('Pruebas de Validación y Gestión de Cuotas y Recurrentes', () {
    late InstallmentRepository instRepo;
    late RecurringRepository recRepo;

    setUp(() {
      instRepo = InstallmentRepository();
      recRepo = RecurringRepository();
    });

    test('1. Validación de totalCuotas > 0 en Cuotas y cálculo de mesUltimaCuota', () {
      final cuotaValida = Installment(
        id: 'c_valida',
        card: 'VISA',
        description: 'Mueble',
        amountUyu: 2530.78,
        firstInstallmentMonth: DateTime(2026, 8, 1),
        totalInstallments: 10,
        createdAt: DateTime(2026, 8, 1),
      );

      expect(cuotaValida.totalInstallments, greaterThan(0));
      expect(cuotaValida.lastInstallmentMonth, DateTime(2027, 5, 1));
      expect(cuotaValida.installmentTag(DateTime(2026, 12, 1)), '5/10');
      expect(cuotaValida.installmentTag(DateTime(2027, 1, 1)), '6/10');
    });

    test('2. Validación de "hasta" no sea anterior a "desde" en Recurrentes', () {
      final desde = DateTime(2026, 12, 1);
      final hastaInvalido = DateTime(2026, 11, 1);
      final hastaValido = DateTime(2027, 5, 1);

      // Verify validation condition
      final esInvalido = hastaInvalido.isBefore(desde);
      expect(esInvalido, isTrue);

      final esValido = !hastaValido.isBefore(desde);
      expect(esValido, isTrue);

      final rec = RecurringExpense(
        id: 'r_suscripcion',
        card: 'VISA',
        description: 'Streaming',
        amountUyu: 4000.0,
        startDate: desde,
        endDate: hastaValido,
        nature: RecurringNature.subscriptionContract,
        createdAt: DateTime(2026, 12, 1),
      );

      expect(rec.startDate, DateTime(2026, 12, 1));
      expect(rec.endDate, DateTime(2027, 5, 1));
      expect(rec.nature, RecurringNature.subscriptionContract);
      expect(rec.isActiveInMonth(DateTime(2027, 1, 1)), isTrue);
      expect(rec.isActiveInMonth(DateTime(2027, 6, 1)), isFalse);
    });

    test('3. Recurrente abierto con "hasta" null (sin fin)', () {
      final recAbierto = RecurringExpense(
        id: 'r_abierto',
        card: 'OCA',
        description: 'Servicio Web',
        amountUyu: 1500.0,
        startDate: DateTime(2026, 12, 1),
        endDate: null,
        nature: RecurringNature.variableConsumption,
        createdAt: DateTime(2026, 12, 1),
      );

      expect(recAbierto.endDate, isNull);
      expect(recAbierto.nature, RecurringNature.variableConsumption);
      expect(recAbierto.isActiveInMonth(DateTime(2035, 12, 1)), isTrue);
    });

    test('4. Creación, edición y anulación de Cuotas y Recurrentes', () async {
      final newInst = Installment(
        id: 'c_test_1',
        card: 'Itaú',
        description: 'Pasajes',
        amountUyu: 10000.0,
        firstInstallmentMonth: DateTime(2027, 1, 1),
        totalInstallments: 3,
        createdAt: DateTime(2027, 1, 1),
      );

      await instRepo.saveInstallment('test_hogar_123', newInst);
      var list = await instRepo.streamInstallments('test_hogar_123').first;
      expect(list.any((i) => i.id == 'c_test_1'), isTrue);

      await instRepo.cancelInstallment('test_hogar_123', 'c_test_1');
      list = await instRepo.streamInstallments('test_hogar_123').first;
      expect(list.firstWhere((i) => i.id == 'c_test_1').isCanceled, isTrue);

      final newRec = RecurringExpense(
        id: 'r_test_1',
        card: 'Santander',
        description: 'Gimnasio',
        amountUyu: 2000.0,
        startDate: DateTime(2027, 1, 1),
        createdAt: DateTime(2027, 1, 1),
      );

      await recRepo.saveRecurring('test_hogar_123', newRec);
      var recList = await recRepo.streamRecurring('test_hogar_123').first;
      expect(recList.any((r) => r.id == 'r_test_1'), isTrue);

      await recRepo.cancelRecurring('test_hogar_123', 'r_test_1');
      recList = await recRepo.streamRecurring('test_hogar_123').first;
      expect(recList.firstWhere((r) => r.id == 'r_test_1').isCanceled, isTrue);
    });
  });
}
