import 'monto_centavos.dart';
import '../../movimientos/domain/movimiento.dart';
import '../../cuotas/domain/cuota.dart';
import '../../recurrentes/domain/recurrente.dart';
import '../../hogar/domain/household.dart';

bool _esMismoMes(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month;
}

/// Meses entre dos fechas (meses de diferencia)
int mesesEntre(DateTime inicio, DateTime fin) {
  return (fin.year - inicio.year) * 12 + (fin.month - inicio.month);
}

DateTime mesUltimaCuota(Cuota cuota) {
  return cuota.lastInstallmentMonth;
}

bool esCuotaActivaEnMes(Cuota cuota, DateTime mes) {
  return cuota.isActiveInMonth(mes);
}

bool esRecurrenteActivoEnMes(Recurrente recurrente, DateTime mes) {
  return recurrente.isActiveInMonth(mes);
}

/// Regla 1: Cuotas activas en el mes [mes]
List<Cuota> cuotasActivas(List<Cuota> cuotas, DateTime mes) {
  return cuotas.where((c) {
    if (c.anulado) return false;
    final dif = mesesEntre(c.mesPrimeraCuota, mes);
    return dif >= 0 && dif < c.totalCuotas;
  }).toList();
}

/// Número de cuota en el mes [mes] (1-based)
int numeroDeCuota(Cuota cuota, DateTime mes) {
  return mesesEntre(cuota.mesPrimeraCuota, mes) + 1;
}

/// Recurrentes activos en el mes [mes]
List<Recurrente> recurrentesActivos(List<Recurrente> recurrentes, DateTime mes) {
  return recurrentes.where((r) {
    if (r.anulado) return false;
    final difDesde = mesesEntre(r.desde, mes);
    if (difDesde < 0) return false;

    if (r.hasta != null) {
      final difHasta = mesesEntre(mes, r.hasta!);
      if (difHasta < 0) return false;
    }

    return true;
  }).toList();
}

/// Proyección por tarjeta para el mes [mes]
Map<String, MontoParCentavos> proyeccionPorTarjeta({
  required List<Cuota> cuotas,
  required List<Recurrente> recurrentes,
  required DateTime mes,
  List<String>? tarjetas,
}) {
  final Map<String, MontoParCentavos> resultado = {};

  final activeCuotas = cuotasActivas(cuotas, mes);
  final activeRecurrentes = recurrentesActivos(recurrentes, mes);

  final Set<String> effectiveCards = {};
  if (tarjetas != null && tarjetas.isNotEmpty) {
    effectiveCards.addAll(tarjetas);
  }
  for (final c in activeCuotas) {
    if (c.tarjeta.isNotEmpty) effectiveCards.add(c.tarjeta);
  }
  for (final r in activeRecurrentes) {
    if (r.tarjeta.isNotEmpty) effectiveCards.add(r.tarjeta);
  }

  for (final tarjeta in effectiveCards) {
    final cardUpper = tarjeta.toUpperCase();
    int uyu = 0;
    int usd = 0;

    for (final c in activeCuotas) {
      if (c.tarjeta.toUpperCase() == cardUpper) {
        uyu += c.montoUyuCentavos;
        usd += c.montoUsdCentavos;
      }
    }

    for (final r in activeRecurrentes) {
      if (r.tarjeta.toUpperCase() == cardUpper) {
        uyu += r.montoUyuCentavos;
        usd += r.montoUsdCentavos;
      }
    }

    resultado[tarjeta] = MontoParCentavos(uyuCentavos: uyu, usdCentavos: usd);
  }

  return resultado;
}

/// Regla 2: Gasto del mes por concepto / tarjeta
MontoParCentavos gastosDelMes({
  required List<Movimiento> movimientos,
  required List<Cuota> cuotas,
  required List<Recurrente> recurrentes,
  required DateTime mes,
  List<String> tarjetas = const [],
}) {
  final mesMovements = movimientos.where((m) => !m.anulado && _esMismoMes(m.mes, mes)).toList();
  final realExpenses = mesMovements.where((m) => m.tipo == TipoMovimiento.gasto).toList();

  int totalUyu = 0;
  int totalUsd = 0;

  final Set<String> cardsWithRealMovements = {};

  for (final m in realExpenses) {
    final cardName = m.medio ?? (tarjetas.contains(m.concepto) ? m.concepto : null);
    if (cardName != null && cardName.isNotEmpty) {
      cardsWithRealMovements.add(cardName.toUpperCase());
    }
    totalUyu += m.montoUyuCentavos;
    totalUsd += m.montoUsdCentavos;
  }

  final projections = proyeccionPorTarjeta(
    cuotas: cuotas,
    recurrentes: recurrentes,
    mes: mes,
    tarjetas: tarjetas,
  );

  for (final entry in projections.entries) {
    final cardUpper = entry.key.toUpperCase();
    if (!cardsWithRealMovements.contains(cardUpper)) {
      totalUyu += entry.value.uyuCentavos;
      totalUsd += entry.value.usdCentavos;
    }
  }

  return MontoParCentavos(uyuCentavos: totalUyu, usdCentavos: totalUsd);
}

/// Suma de movimientos reales de tipo ingreso no anulados del mes
MontoParCentavos ingresosDelMes({
  required List<Movimiento> movimientos,
  required DateTime mes,
}) {
  int totalUyu = 0;
  int totalUsd = 0;

  for (final m in movimientos) {
    if (!m.anulado && m.tipo == TipoMovimiento.ingreso && _esMismoMes(m.mes, mes)) {
      totalUyu += m.montoUyuCentavos;
      totalUsd += m.montoUsdCentavos;
    }
  }

  return MontoParCentavos(uyuCentavos: totalUyu, usdCentavos: totalUsd);
}

/// Regla 3: Saldo = Ingresos - Gastos
MontoParCentavos saldoDelMes({
  required MontoParCentavos ingresos,
  required MontoParCentavos gastos,
}) {
  return ingresos - gastos;
}

/// Regla 4: Pagado = suma de movimientos de tipo pago
MontoParCentavos pagadoDelMes({
  required List<Movimiento> movimientos,
  required DateTime mes,
}) {
  int totalUyu = 0;
  int totalUsd = 0;

  for (final m in movimientos) {
    if (!m.anulado && m.tipo == TipoMovimiento.pago && _esMismoMes(m.mes, mes)) {
      totalUyu += m.montoUyuCentavos;
      totalUsd += m.montoUsdCentavos;
    }
  }

  return MontoParCentavos(uyuCentavos: totalUyu, usdCentavos: totalUsd);
}

/// Regla 4: Diferencia = Total Gastos - Pagado
MontoParCentavos diferenciaDelMes({
  required MontoParCentavos gastos,
  required MontoParCentavos pagado,
}) {
  return gastos - pagado;
}

/// Agrupa gastos del mes por categoría
Map<String, MontoParCentavos> totalesPorCategoria({
  required List<Movimiento> movimientos,
  required DateTime mes,
}) {
  final Map<String, MontoParCentavos> resultado = {};

  for (final m in movimientos) {
    if (!m.anulado && m.tipo == TipoMovimiento.gasto && _esMismoMes(m.mes, mes)) {
      final actual = resultado[m.categoria] ?? const MontoParCentavos();
      resultado[m.categoria] = actual + MontoParCentavos(uyuCentavos: m.montoUyuCentavos, usdCentavos: m.montoUsdCentavos);
    }
  }

  return resultado;
}
