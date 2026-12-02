# App de presupuesto del hogar - Especificación

Objetivo: registrar gastos e ingresos mensuales de un hogar, proyectar el mes
siguiente (cuotas de tarjetas y débitos recurrentes) y mostrar reportes.
País: Uruguay. Monedas: UYU ($) y USD (U$S), siempre por separado. UI en español.
Stack: Flutter (Android, iOS, web), Firebase Auth, Cloud Firestore con
persistencia offline, Riverpod, go_router, fl_chart, intl.
Multi-hogar: todo se guarda bajo hogares/{hogarId}. Un hogar tiene miembros.

## Entidades
- Movimiento: id, mes (primer día del mes contable = mes de vencimiento), fecha
  (opcional), tipo {gasto, ingreso, pago}, concepto, categoria {Tarjetas,
  Vivienda y servicios, Efectivo y super, Otros, Ingresos}, persona (miembro o
  "Sin asignar"), medio (tarjeta, opcional), montoUyu, montoUsd, estado {real,
  proyectado}, nota, creadoPor, creadoEn, modificadoEn, anulado (bool).
- Cuota (compra en cuotas): id, tarjeta, descripcion, montoUyu, montoUsd,
  mesPrimeraCuota, totalCuotas. mesUltimaCuota = mesPrimeraCuota + (totalCuotas-1)
  meses. Número de cuota en el mes m = (meses entre mesPrimeraCuota y m) + 1.
- Recurrente: id, tarjeta, descripcion, montoUyu, montoUsd, desde, hasta (null =
  sin fin), naturaleza {contrato_suscripcion, consumo_variable}.
- Catálogos por hogar: conceptos (nombre, categoría, tipo, persona por defecto),
  tarjetas, miembros. Tarjetas iniciales: VISA, OCA, CABAL, BBVA, Santander, Itaú.

## Reglas
1. El mes contable es el mes de vencimiento. Lo que se compra con tarjeta se paga
   el mes siguiente.
2. Gasto del mes por concepto = suma de movimientos reales de tipo gasto, no
   anulados. Para una tarjeta, si en ese mes NO existe movimiento real (ni en UYU
   ni en USD), se proyecta: suma de cuotas activas (mesPrimeraCuota <= m <=
   mesUltimaCuota) + recurrentes activos (desde <= m <= hasta).
3. Saldo = ingresos - gastos, en UYU y en USD por separado.
4. Pagado = suma de movimientos de tipo pago. Diferencia = total - pagado.
5. Los ingresos se agrupan por persona y por concepto (origen).
6. Nunca se borra: se marca anulado = true.
7. Vista Planilla: mes elegido (gastos, pagado, diferencia, ingresos por persona,
   saldo) y mes siguiente (tarjetas proyectadas, lista de cuotas con "n/total" y
   lista de recurrentes).

## Pruebas de aceptación (datos reales del autor)
- Cuota con mesPrimeraCuota oct-2026 y 3 cuotas: activa oct, nov y dic-2026; en
  dic-2026 es la 3/3 y no aparece en ene-2027.
- Cuota con mesPrimeraCuota ago-2026 y 10 cuotas: en dic-2026 es 5/10, en
  ene-2027 es 6/10 y termina en may-2027.
- Recurrente con desde dic-2026 y hasta null: aparece en todos los meses desde
  dic-2026.
- Proyección ene-2027 con el dataset de migración, por tarjeta (UYU): VISA
  6.530,78; OCA 32.314,76; CABAL 7.151,74; Itaú 10.878,00; Santander 1.524,00.
  Total 58.399,28.
- Mes nov-2026 (real): ingresos 157.180; gastos 181.620; saldo -24.440.
- Acumulado may-2023 a nov-2026 (32 meses con datos, solo reales): ingresos
  5.385.180; gastos 4.977.596.
