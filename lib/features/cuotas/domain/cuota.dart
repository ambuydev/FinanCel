class Cuota {
  final String id;
  final String tarjeta;
  final String descripcion;
  final int montoUyuCentavos;
  final int montoUsdCentavos;
  final DateTime mesPrimeraCuota; // Primer día del mes de la 1ª cuota
  final int totalCuotas;
  final String creadoPor;
  final DateTime creadoEn;
  final bool anulado;

  const Cuota({
    required this.id,
    required this.tarjeta,
    required this.descripcion,
    this.montoUyuCentavos = 0,
    this.montoUsdCentavos = 0,
    required this.mesPrimeraCuota,
    required this.totalCuotas,
    this.creadoPor = '',
    required this.creadoEn,
    this.anulado = false,
  });

  double get montoUyu => montoUyuCentavos / 100.0;
  double get montoUsd => montoUsdCentavos / 100.0;

  DateTime get lastInstallmentMonth => DateTime(mesPrimeraCuota.year, mesPrimeraCuota.month + totalCuotas - 1, 1);
  DateTime get mesUltimaCuota => lastInstallmentMonth;

  bool isActiveInMonth(DateTime month) {
    final diff = (month.year - mesPrimeraCuota.year) * 12 + (month.month - mesPrimeraCuota.month);
    return diff >= 0 && diff < totalCuotas;
  }
  bool esActivaEnMes(DateTime month) => isActiveInMonth(month);

  factory Cuota.desdeValores({
    required String id,
    required String tarjeta,
    required String descripcion,
    double montoUyu = 0.0,
    double montoUsd = 0.0,
    required DateTime mesPrimeraCuota,
    required int totalCuotas,
    String creadoPor = '',
    required DateTime creadoEn,
    bool anulado = false,
  }) {
    return Cuota(
      id: id,
      tarjeta: tarjeta,
      descripcion: descripcion,
      montoUyuCentavos: (montoUyu * 100).round(),
      montoUsdCentavos: (montoUsd * 100).round(),
      mesPrimeraCuota: mesPrimeraCuota,
      totalCuotas: totalCuotas,
      creadoPor: creadoPor,
      creadoEn: creadoEn,
      anulado: anulado,
    );
  }

  Cuota copyWith({
    String? id,
    String? tarjeta,
    String? descripcion,
    int? montoUyuCentavos,
    int? montoUsdCentavos,
    DateTime? mesPrimeraCuota,
    int? totalCuotas,
    String? creadoPor,
    DateTime? creadoEn,
    bool? anulado,
  }) {
    return Cuota(
      id: id ?? this.id,
      tarjeta: tarjeta ?? this.tarjeta,
      descripcion: descripcion ?? this.descripcion,
      montoUyuCentavos: montoUyuCentavos ?? this.montoUyuCentavos,
      montoUsdCentavos: montoUsdCentavos ?? this.montoUsdCentavos,
      mesPrimeraCuota: mesPrimeraCuota ?? this.mesPrimeraCuota,
      totalCuotas: totalCuotas ?? this.totalCuotas,
      creadoPor: creadoPor ?? this.creadoPor,
      creadoEn: creadoEn ?? this.creadoEn,
      anulado: anulado ?? this.anulado,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tarjeta': tarjeta,
      'descripcion': descripcion,
      'montoUyuCentavos': montoUyuCentavos,
      'montoUsdCentavos': montoUsdCentavos,
      'montoUyu': montoUyu,
      'montoUsd': montoUsd,
      'mesPrimeraCuota': mesPrimeraCuota.toIso8601String(),
      'totalCuotas': totalCuotas,
      'creadoPor': creadoPor,
      'creadoEn': creadoEn.toIso8601String(),
      'anulado': anulado,
    };
  }

  factory Cuota.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    int getCents(dynamic centsVal, dynamic doubleVal) {
      if (centsVal is int) return centsVal;
      if (doubleVal is num) return (doubleVal * 100).round();
      return 0;
    }

    return Cuota(
      id: docId,
      tarjeta: map['tarjeta'] ?? '',
      descripcion: map['descripcion'] ?? '',
      montoUyuCentavos: getCents(map['montoUyuCentavos'], map['montoUyu']),
      montoUsdCentavos: getCents(map['montoUsdCentavos'], map['montoUsd']),
      mesPrimeraCuota: parseDate(map['mesPrimeraCuota'], DateTime.now()),
      totalCuotas: map['totalCuotas'] ?? 1,
      creadoPor: map['creadoPor'] ?? '',
      creadoEn: parseDate(map['creadoEn'], DateTime.now()),
      anulado: map['anulado'] ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Cuota &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          tarjeta == other.tarjeta &&
          descripcion == other.descripcion &&
          montoUyuCentavos == other.montoUyuCentavos &&
          montoUsdCentavos == other.montoUsdCentavos &&
          mesPrimeraCuota == other.mesPrimeraCuota &&
          totalCuotas == other.totalCuotas &&
          anulado == other.anulado;

  @override
  int get hashCode =>
      id.hashCode ^
      tarjeta.hashCode ^
      descripcion.hashCode ^
      montoUyuCentavos.hashCode ^
      mesPrimeraCuota.hashCode ^
      totalCuotas.hashCode ^
      anulado.hashCode;
}
