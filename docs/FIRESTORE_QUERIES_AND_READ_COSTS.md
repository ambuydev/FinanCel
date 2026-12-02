# Cloud Firestore - Estructura de Rutas, Consultas y Costo de Lecturas

Esta documentación detalla la arquitectura de almacenamiento en Cloud Firestore para **FinanCel**, la optimización mediante la clave de mes (`claveMes`), las reglas de seguridad y el análisis detallado del costo de lecturas.

---

## 1. Estructura de Rutas y Subcolecciones

Toda la información del presupuesto se almacena en Cloud Firestore organizada jerárquicamente bajo el hogar:

- **Hogar Documento Raíz**: `hogares/{hogarId}`
  - Campos: `id`, `nombre`, `creadorId`, `miembrosIds` (array de UIDs), `tarjetas` (array de nombres), `creadoEn`.
- **Subcolección Movimientos**: `hogares/{hogarId}/movimientos/{movimientoId}`
  - Campos: `claveMes` ("YYYY-MM", ej. `"2026-12"`), `mes`, `fecha`, `tipo` (`gasto`, `ingreso`, `pago`), `concepto`, `categoria`, `persona`, `medio`, `montoUyuCentavos`, `montoUsdCentavos`, `estado`, `nota`, `creadoPor`, `creadoEn`, `modificadoEn`, `anulado`.
- **Subcolección Cuotas**: `hogares/{hogarId}/cuotas/{cuotaId}`
  - Campos: `tarjeta`, `descripcion`, `montoUyuCentavos`, `montoUsdCentavos`, `mesPrimeraCuota`, `totalCuotas`, `creadoPor`, `creadoEn`, `anulado`.
- **Subcolección Recurrentes**: `hogares/{hogarId}/recurrentes/{recurrenteId}`
  - Campos: `tarjeta`, `descripcion`, `montoUyuCentavos`, `montoUsdCentavos`, `desde`, `hasta`, `naturaleza`, `creadoPor`, `creadoEn`, `anulado`.
- **Subcolección Catálogos**: `hogares/{hogarId}/catalogos/{conceptoId}`
  - Campos: `nombre`, `categoria`, `tipo`, `personaPorDefecto`.
- **Subcolección Miembros**: `hogares/{hogarId}/miembros/{miembroId}`
  - Campos: `uid`, `nombre`, `rol`, `agregadoEn`.

---

## 2. Explicación Detallada de Cada Consulta y su Costo en Lecturas

### Consulta 1: Movimientos del Mes Seleccionado (Planilla y Lista)
```dart
_firestore
    .collection('hogares/$hogarId/movimientos')
    .where('claveMes', isEqualTo: '2026-12')
    .snapshots();
```
- **Propósito**: Obtener exclusivamente los movimientos correspondientes al mes contable elegido (ej. `"2026-12"`).
- **Optimización de Lecturas mediante `claveMes`**:
  Sin la clave de mes, la consulta debería leer **todos los movimientos históricos** acumulados a lo largo de los años (miles de documentos). Al incluir `claveMes: "2026-12"`, Firestore filtra en el índice compuesto y retorna **únicamente los documentos del mes especificado**.
- **Costo en Lecturas**:
  - **Primera carga en red**: Exactamente $N$ lecturas, donde $N$ es la cantidad de movimientos registrados en el mes `"2026-12"` (típicamente 20 a 50 documentos).
  - **Escucha en tiempo real (Snapshots)**: 0 lecturas adicionales salvo que un movimiento de dicho mes se agregue, modifique o anule (1 lectura por documento afectado).
  - **Persistencia Offline**: Con `persistenceEnabled = true`, si los datos están cacheados, el costo en red es **0 lecturas**.

---

### Consulta 2: Cuotas en Compras Activas (Planilla y Proyecciones)
```dart
_firestore
    .collection('hogares/$hogarId/cuotas')
    .where('anulado', isEqualTo: false)
    .snapshots();
```
- **Propósito**: Recuperar todas las compras en cuotas no anuladas para evaluar la condición pura `mesPrimeraCuota <= mes <= mesUltimaCuota`.
- **Costo en Lecturas**:
  - **Primera carga**: $M$ lecturas, donde $M$ es la cantidad de cuotas históricas activas registradas en el hogar (típicamente 10 a 30 documentos).
  - **Escucha en tiempo real**: 0 lecturas adicionales mientras no se agregue o modifique una cuota.

---

### Consulta 3: Débitos Recurrentes Activos (Planilla y Proyecciones)
```dart
_firestore
    .collection('hogares/$hogarId/recurrentes')
    .where('anulado', isEqualTo: false)
    .snapshots();
```
- **Propósito**: Recuperar todos los débitos y suscripciones recurrentes no anuladas para evaluar `desde <= mes <= hasta`.
- **Costo en Lecturas**:
  - **Primera carga**: $R$ lecturas, donde $R$ es la cantidad de recurrentes activos (típicamente 5 a 15 documentos).

---

### Consulta 4: Configuración del Hogar, Miembros y Catálogos
```dart
_firestore.collection('hogares').doc(hogarId).snapshots();
_firestore.collection('hogares/$hogarId/catalogos').snapshots();
_firestore.collection('hogares/$hogarId/miembros').snapshots();
```
- **Propósito**: Cargar los metadatos del hogar, la lista de tarjetas iniciales y los conceptos del catálogo.
- **Costo en Lecturas**: $1 + C + U$ lecturas (1 documento de hogar + $C$ conceptos + $U$ miembros, típicamente < 10 lecturas en total).

---

## 3. Cuadro Resumen de Costos de Lectura en Firestore

| Pantalla / Uso | Consulta Ejecutada | Costo Estimado en Lecturas |
|---|---|---|
| **Vista Planilla (Mes `2026-12`)** | `movimientos` (`claveMes = '2026-12'`), `cuotas`, `recurrentes` | $N_{\text{mes}} + M + R \approx 20 + 15 + 5 = 40$ lecturas |
| **Lista de Movimientos (Filtro Mes)** | `movimientos` (`claveMes = '2026-12'`) | $N_{\text{mes}} \approx 20$ lecturas |
| **Cuotas y Recurrentes** | `cuotas` + `recurrentes` | $M + R \approx 20$ lecturas |
| **Ajustes y Configuración** | `hogar` + `catalogos` + `miembros` | $1 + C + U \approx 8$ lecturas |

---

## 4. Archivos de Configuración Generados

- **Reglas de Seguridad**: [firestore.rules](file:///C:/Users/aleja/StudioProjects/FinanCel/firestore.rules)
- **Índices Compuestos**: [firestore.indexes.json](file:///C:/Users/aleja/StudioProjects/FinanCel/firestore.indexes.json)
- **Pruebas de Conversores**: [test/data/firestore_converters_test.dart](file:///C:/Users/aleja/StudioProjects/FinanCel/test/data/firestore_converters_test.dart)
