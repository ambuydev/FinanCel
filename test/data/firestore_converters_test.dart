import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/movimientos/domain/movimiento.dart';
import 'package:financel/features/cuotas/domain/cuota.dart';
import 'package:financel/features/recurrentes/domain/recurrente.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/hogar/domain/household_member.dart';

void main() {
  group('Pruebas de conversores de Firestore (toMap y fromMap)', () {
    test('Conversor de Movimiento verifica claveMes ("2026-12") e importes en centésimos', () {
      final mov = Movimiento.desdeValores(
        id: 'mov_123',
        mes: DateTime(2026, 12, 1),
        fecha: DateTime(2026, 12, 15),
        tipo: TipoMovimiento.gasto,
        concepto: 'Supermercado',
        categoria: CategoriaConcepto.efectivoYSuper,
        persona: 'Papá',
        medio: 'VISA',
        montoUyu: 1524.50,
        montoUsd: 100.25,
        creadoPor: 'user_test',
        creadoEn: DateTime(2026, 12, 1),
        modificadoEn: DateTime(2026, 12, 1),
      );

      // Verify claveMes
      expect(mov.claveMes, '2026-12');
      expect(mov.montoUyuCentavos, 152450);
      expect(mov.montoUsdCentavos, 10025);

      final map = mov.toMap();
      expect(map['claveMes'], '2026-12');
      expect(map['montoUyuCentavos'], 152450);
      expect(map['montoUsdCentavos'], 10025);

      final deserialized = Movimiento.fromMap(map, 'mov_123');
      expect(deserialized.id, 'mov_123');
      expect(deserialized.claveMes, '2026-12');
      expect(deserialized.montoUyuCentavos, 152450);
      expect(deserialized.montoUsdCentavos, 10025);
      expect(deserialized.montoUyu, 1524.50);
      expect(deserialized.montoUsd, 100.25);
    });

    test('Conversor de Movimiento formato mes con cero inicial ("2026-05")', () {
      final movMay = Movimiento.desdeValores(
        id: 'mov_may',
        mes: DateTime(2026, 5, 1),
        tipo: TipoMovimiento.ingreso,
        concepto: 'Sueldo',
        categoria: CategoriaConcepto.ingresos,
        creadoPor: 'user_test',
        creadoEn: DateTime(2026, 5, 1),
        modificadoEn: DateTime(2026, 5, 1),
      );

      expect(movMay.claveMes, '2026-05');
      final map = movMay.toMap();
      expect(map['claveMes'], '2026-05');
    });

    test('Conversor de Cuota', () {
      final cuota = Cuota.desdeValores(
        id: 'cuota_99',
        tarjeta: 'VISA',
        descripcion: 'Electrodoméstico',
        montoUyu: 2530.78,
        mesPrimeraCuota: DateTime(2026, 8, 1),
        totalCuotas: 10,
        creadoEn: DateTime(2026, 8, 1),
      );

      expect(cuota.montoUyuCentavos, 253078);

      final map = cuota.toMap();
      expect(map['tarjeta'], 'VISA');
      expect(map['montoUyuCentavos'], 253078);
      expect(map['totalCuotas'], 10);

      final deserialized = Cuota.fromMap(map, 'cuota_99');
      expect(deserialized.id, 'cuota_99');
      expect(deserialized.tarjeta, 'VISA');
      expect(deserialized.montoUyuCentavos, 253078);
      expect(deserialized.montoUyu, 2530.78);
    });

    test('Conversor de Recurrente con hasta null', () {
      final rec = Recurrente.desdeValores(
        id: 'rec_44',
        tarjeta: 'OCA',
        descripcion: 'Streaming',
        montoUyu: 4000.0,
        desde: DateTime(2026, 12, 1),
        hasta: null,
        naturaleza: NaturalezaRecurrente.contratoSuscripcion,
        creadoEn: DateTime(2026, 12, 1),
      );

      final map = rec.toMap();
      expect(map['hasta'], isNull);
      expect(map['montoUyuCentavos'], 400000);

      final deserialized = Recurrente.fromMap(map, 'rec_44');
      expect(deserialized.id, 'rec_44');
      expect(deserialized.hasta, isNull);
      expect(deserialized.montoUyuCentavos, 400000);
      expect(deserialized.montoUyu, 4000.0);
    });

    test('Conversor de ConceptCatalog', () {
      const conc = ConceptCatalog(
        id: 'conc_1',
        name: 'Sueldo Papá',
        category: ConceptCategory.income,
        type: MovementType.income,
        defaultPerson: 'Papá',
      );

      final map = conc.toMap();
      expect(map['nombre'], 'Sueldo Papá');

      final deserialized = ConceptCatalog.fromMap(map, 'conc_1');
      expect(deserialized.id, 'conc_1');
      expect(deserialized.name, 'Sueldo Papá');
      expect(deserialized.defaultPerson, 'Papá');
    });

    test('Conversor de HouseholdMember', () {
      final member = HouseholdMember(
        uid: 'user_abc',
        name: 'Mamá',
        role: 'administrador',
        addedAt: DateTime(2026, 1, 1),
      );

      final map = member.toMap();
      expect(map['nombre'], 'Mamá');
      expect(map['rol'], 'administrador');

      final deserialized = HouseholdMember.fromMap(map, 'user_abc');
      expect(deserialized.uid, 'user_abc');
      expect(deserialized.name, 'Mamá');
      expect(deserialized.role, 'administrador');
    });
  });
}
