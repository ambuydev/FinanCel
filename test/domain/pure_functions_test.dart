import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/movimientos/domain/movimiento.dart';
import 'package:financel/features/cuotas/domain/cuota.dart';
import 'package:financel/features/recurrentes/domain/recurrente.dart';
import 'package:financel/features/planilla/domain/presupuesto_funciones_puras.dart';

void main() {
  group('Funciones puras del dominio y pruebas de aceptación', () {
    test('1. mesUltimaCuota y numeroDeCuota para cuota oct-2026 (3 cuotas)', () {
      final cuota = Cuota.desdeValores(
        id: 'c1',
        tarjeta: 'OCA',
        descripcion: 'Electro 3 cuotas',
        montoUyu: 1000.0,
        mesPrimeraCuota: DateTime(2026, 10, 1),
        totalCuotas: 3,
        creadoEn: DateTime(2026, 10, 1),
      );

      final ultima = mesUltimaCuota(cuota);
      expect(ultima, DateTime(2026, 12, 1));

      expect(esCuotaActivaEnMes(cuota, DateTime(2026, 10, 1)), isTrue);
      expect(esCuotaActivaEnMes(cuota, DateTime(2026, 11, 1)), isTrue);
      expect(esCuotaActivaEnMes(cuota, DateTime(2026, 12, 1)), isTrue);
      expect(esCuotaActivaEnMes(cuota, DateTime(2027, 1, 1)), isFalse);

      expect(numeroDeCuota(cuota, DateTime(2026, 10, 1)), 1);
      expect(numeroDeCuota(cuota, DateTime(2026, 11, 1)), 2);
      expect(numeroDeCuota(cuota, DateTime(2026, 12, 1)), 3);
    });

    test('2. numeroDeCuota y mesUltimaCuota para cuota ago-2026 (10 cuotas)', () {
      final cuota10 = Cuota.desdeValores(
        id: 'c2',
        tarjeta: 'VISA',
        descripcion: 'Muebles 10 cuotas',
        montoUyu: 2530.78,
        mesPrimeraCuota: DateTime(2026, 8, 1),
        totalCuotas: 10,
        creadoEn: DateTime(2026, 8, 1),
      );

      expect(numeroDeCuota(cuota10, DateTime(2026, 12, 1)), 5);
      expect(numeroDeCuota(cuota10, DateTime(2027, 1, 1)), 6);
      expect(numeroDeCuota(cuota10, DateTime(2027, 5, 1)), 10);

      expect(mesUltimaCuota(cuota10), DateTime(2027, 5, 1));
      expect(esCuotaActivaEnMes(cuota10, DateTime(2027, 5, 1)), isTrue);
      expect(esCuotaActivaEnMes(cuota10, DateTime(2027, 6, 1)), isFalse);
    });

    test('3. recurrentesActivos desde dic-2026 hasta null', () {
      final rec = Recurrente.desdeValores(
        id: 'r1',
        tarjeta: 'VISA',
        descripcion: 'Streaming',
        montoUyu: 4000.0,
        desde: DateTime(2026, 12, 1),
        hasta: null,
        creadoEn: DateTime(2026, 12, 1),
      );

      expect(esRecurrenteActivoEnMes(rec, DateTime(2026, 11, 1)), isFalse);
      expect(esRecurrenteActivoEnMes(rec, DateTime(2026, 12, 1)), isTrue);
      expect(esRecurrenteActivoEnMes(rec, DateTime(2027, 1, 1)), isTrue);
      expect(esRecurrenteActivoEnMes(rec, DateTime(2030, 6, 1)), isTrue);
    });

    test('4. proyeccionPorTarjeta para ene-2027 en centésimos', () {
      final targetMonth = DateTime(2027, 1, 1);

      final cuotas = [
        Cuota.desdeValores(id: 'c_ago_10', tarjeta: 'VISA', descripcion: 'Muebles', montoUyu: 2530.78, mesPrimeraCuota: DateTime(2026, 8, 1), totalCuotas: 10, creadoEn: DateTime(2026, 8, 1)),
        Cuota.desdeValores(id: 'c_oca', tarjeta: 'OCA', descripcion: 'Reforma', montoUyu: 32314.76, mesPrimeraCuota: DateTime(2026, 12, 1), totalCuotas: 6, creadoEn: DateTime(2026, 12, 1)),
        Cuota.desdeValores(id: 'c_cabal', tarjeta: 'CABAL', descripcion: 'Tecnologia', montoUyu: 7151.74, mesPrimeraCuota: DateTime(2026, 12, 1), totalCuotas: 12, creadoEn: DateTime(2026, 12, 1)),
        Cuota.desdeValores(id: 'c_itau', tarjeta: 'Itaú', descripcion: 'Pasajes', montoUyu: 10878.00, mesPrimeraCuota: DateTime(2027, 1, 1), totalCuotas: 3, creadoEn: DateTime(2027, 1, 1)),
        Cuota.desdeValores(id: 'c_sant', tarjeta: 'Santander', descripcion: 'Indumentaria', montoUyu: 1524.00, mesPrimeraCuota: DateTime(2026, 12, 1), totalCuotas: 4, creadoEn: DateTime(2026, 12, 1)),
      ];

      final recurrentes = [
        Recurrente.desdeValores(id: 'r_visa', tarjeta: 'VISA', descripcion: 'Streaming', montoUyu: 4000.0, desde: DateTime(2026, 12, 1), creadoEn: DateTime(2026, 12, 1)),
      ];

      final proj = proyeccionPorTarjeta(
        cuotas: cuotas,
        recurrentes: recurrentes,
        mes: targetMonth,
      );

      expect(proj['VISA']!.uyuCentavos, 653078);
      expect(proj['OCA']!.uyuCentavos, 3231476);
      expect(proj['CABAL']!.uyuCentavos, 715174);
      expect(proj['Itaú']!.uyuCentavos, 1087800);
      expect(proj['Santander']!.uyuCentavos, 152400);

      final totalCentavos = proj.values.fold<int>(0, (sum, p) => sum + p.uyuCentavos);
      expect(totalCentavos, 5839928);
    });

    test('5. gastosDelMes, ingresosDelMes y saldoDelMes para nov-2026 (mes real)', () {
      final targetMonth = DateTime(2026, 11, 1);

      final movimientos = [
        Movimiento.desdeValores(id: 'm1', mes: targetMonth, tipo: TipoMovimiento.ingreso, concepto: 'Sueldo', categoria: CategoriaConcepto.ingresos, persona: 'Persona 1', montoUyu: 157180.0, creadoPor: 'user', creadoEn: targetMonth, modificadoEn: targetMonth),
        Movimiento.desdeValores(id: 'm2', mes: targetMonth, tipo: TipoMovimiento.gasto, concepto: 'VISA', categoria: CategoriaConcepto.tarjetas, medio: 'VISA', montoUyu: 181620.0, creadoPor: 'user', creadoEn: targetMonth, modificadoEn: targetMonth),
      ];

      final ingresos = ingresosDelMes(movimientos: movimientos, mes: targetMonth);
      final gastos = gastosDelMes(movimientos: movimientos, cuotas: [], recurrentes: [], mes: targetMonth);
      final saldo = saldoDelMes(ingresos: ingresos, gastos: gastos);

      expect(ingresos.uyuCentavos, 15718000);
      expect(gastos.uyuCentavos, 18162000);
      expect(saldo.uyuCentavos, -2444000);
    });

    test('6. totalesPorCategoria para un mes', () {
      final targetMonth = DateTime(2026, 11, 1);
      final movimientos = [
        Movimiento.desdeValores(id: 'm1', mes: targetMonth, tipo: TipoMovimiento.gasto, concepto: 'Resumen VISA', categoria: CategoriaConcepto.tarjetas, montoUyu: 181620.0, creadoPor: 'user', creadoEn: targetMonth, modificadoEn: targetMonth),
      ];

      final porCategoria = totalesPorCategoria(movimientos: movimientos, mes: targetMonth);
      expect(porCategoria[CategoriaConcepto.tarjetas]!.uyuCentavos, 18162000);
    });
  });
}
