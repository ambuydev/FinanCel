enum NaturalezaRecurrente {
  contratoSuscripcion,
  consumoVariable;

  String get nombreMostrar {
    switch (this) {
      case NaturalezaRecurrente.contratoSuscripcion:
        return 'Contrato / Suscripción';
      case NaturalezaRecurrente.consumoVariable:
        return 'Consumo Variable';
    }
  }

  static NaturalezaRecurrente desdeTexto(String value) {
    if (value.contains('variable') || value == 'consumo_variable') {
      return NaturalezaRecurrente.consumoVariable;
    }
    return NaturalezaRecurrente.contratoSuscripcion;
  }
}

class Recurrente {
  final String id;
  final String tarjeta;
  final String descripcion;
  final int montoUyuCentavos;
  final int montoUsdCentavos;
  final DateTime desde; // Primer día del mes inicio
  final DateTime? hasta; // null = sin fin
  final NaturalezaRecurrente naturaleza;
  final String creadoPor;
  final DateTime creadoEn;
  final bool anulado;

  const Recurrente({
    required this.id,
    required this.tarjeta,
    required this.descripcion,
    this.montoUyuCentavos = 0,
    this.montoUsdCentavos = 0,
    required this.desde,
    this.hasta,
    this.naturaleza = NaturalezaRecurrente.contratoSuscripcion,
    this.creadoPor = '',
    required this.creadoEn,
    this.anulado = false,
  });

  double get montoUyu => montoUyuCentavos / 100.0;
  double get montoUsd => montoUsdCentavos / 100.0;

  bool isActiveInMonth(DateTime month) {
    final diffDesde = (month.year - desde.year) * 12 + (month.month - desde.month);
    if (diffDesde < 0) return false;
    if (hasta != null) {
      final diffHasta = (hasta!.year - month.year) * 12 + (hasta!.month - month.month);
      if (diffHasta < 0) return false;
    }
    return true;
  }
  bool esActivoEnMes(DateTime month) => isActiveInMonth(month);

  factory Recurrente.desdeValores({
    required String id,
    required String tarjeta,
    required String descripcion,
    double montoUyu = 0.0,
    double montoUsd = 0.0,
    required DateTime desde,
    DateTime? hasta,
    NaturalezaRecurrente naturaleza = NaturalezaRecurrente.contratoSuscripcion,
    String creadoPor = '',
    required DateTime creadoEn,
    bool anulado = false,
  }) {
    return Recurrente(
      id: id,
      tarjeta: tarjeta,
      descripcion: descripcion,
      montoUyuCentavos: (montoUyu * 100).round(),
      montoUsdCentavos: (montoUsd * 100).round(),
      desde: desde,
      hasta: hasta,
      naturaleza: naturaleza,
      creadoPor: creadoPor,
      creadoEn: creadoEn,
      anulado: anulado,
    );
  }

  Recurrente copyWith({
    String? id,
    String? tarjeta,
    String? descripcion,
    int? montoUyuCentavos,
    int? montoUsdCentavos,
    DateTime? desde,
    DateTime? hasta,
    NaturalezaRecurrente? naturaleza,
    String? creadoPor,
    DateTime? creadoEn,
    bool? anulado,
  }) {
    return Recurrente(
      id: id ?? this.id,
      tarjeta: tarjeta ?? this.tarjeta,
      descripcion: descripcion ?? this.descripcion,
      montoUyuCentavos: montoUyuCentavos ?? this.montoUyuCentavos,
      montoUsdCentavos: montoUsdCentavos ?? this.montoUsdCentavos,
      desde: desde ?? this.desde,
      hasta: hasta ?? this.hasta,
      naturaleza: naturaleza ?? this.naturaleza,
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
      'desde': desde.toIso8601String(),
      'hasta': hasta?.toIso8601String(),
      'naturaleza': naturaleza.name,
      'creadoPor': creadoPor,
      'creadoEn': creadoEn.toIso8601String(),
      'anulado': anulado,
    };
  }

  factory Recurrente.fromMap(Map<String, dynamic> map, String docId) {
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

    return Recurrente(
      id: docId,
      tarjeta: map['tarjeta'] ?? '',
      descripcion: map['descripcion'] ?? '',
      montoUyuCentavos: getCents(map['montoUyuCentavos'], map['montoUyu']),
      montoUsdCentavos: getCents(map['montoUsdCentavos'], map['montoUsd']),
      desde: parseDate(map['desde'], DateTime.now()),
      hasta: map['hasta'] != null ? parseDate(map['hasta'], DateTime.now()) : null,
      naturaleza: NaturalezaRecurrente.desdeTexto(map['naturaleza'] ?? 'contrato_suscripcion'),
      creadoPor: map['creadoPor'] ?? '',
      creadoEn: parseDate(map['creadoEn'], DateTime.now()),
      anulado: map['anulado'] ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Recurrente &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          tarjeta == other.tarjeta &&
          descripcion == other.descripcion &&
          montoUyuCentavos == other.montoUyuCentavos &&
          montoUsdCentavos == other.montoUsdCentavos &&
          desde == other.desde &&
          hasta == other.hasta &&
          naturaleza == other.naturaleza &&
          anulado == other.anulado;

  @override
  int get hashCode =>
      id.hashCode ^
      tarjeta.hashCode ^
      descripcion.hashCode ^
      montoUyuCentavos.hashCode ^
      desde.hashCode ^
      anulado.hashCode;
}
