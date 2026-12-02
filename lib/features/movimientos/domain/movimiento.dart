enum TipoMovimiento {
  gasto,
  ingreso,
  pago;

  String get nombreMostrar {
    switch (this) {
      case TipoMovimiento.gasto:
        return 'Gasto';
      case TipoMovimiento.ingreso:
        return 'Ingreso';
      case TipoMovimiento.pago:
        return 'Pago';
    }
  }

  static TipoMovimiento desdeTexto(String value) {
    switch (value.toLowerCase()) {
      case 'ingreso':
      case 'income':
        return TipoMovimiento.ingreso;
      case 'pago':
      case 'payment':
        return TipoMovimiento.pago;
      case 'gasto':
      case 'expense':
      default:
        return TipoMovimiento.gasto;
    }
  }
}

enum EstadoMovimiento {
  real,
  proyectado;

  String get nombreMostrar {
    switch (this) {
      case EstadoMovimiento.real:
        return 'Real';
      case EstadoMovimiento.proyectado:
        return 'Proyectado';
    }
  }

  static EstadoMovimiento desdeTexto(String value) {
    switch (value.toLowerCase()) {
      case 'proyectado':
      case 'projected':
        return EstadoMovimiento.proyectado;
      case 'real':
      default:
        return EstadoMovimiento.real;
    }
  }
}

class CategoriaConcepto {
  static const String tarjetas = 'Tarjetas';
  static const String viviendaYServicios = 'Vivienda y servicios';
  static const String efectivoYSuper = 'Efectivo y super';
  static const String otros = 'Otros';
  static const String ingresos = 'Ingresos';

  static List<String> get valores => [
        tarjetas,
        viviendaYServicios,
        efectivoYSuper,
        otros,
        ingresos,
      ];
}

class Movimiento {
  final String id;
  final DateTime mes; // Primer día del mes contable
  final DateTime? fecha;
  final TipoMovimiento tipo;
  final String concepto;
  final String categoria;
  final String persona;
  final String? medio;
  final int montoUyuCentavos;
  final int montoUsdCentavos;
  final EstadoMovimiento estado;
  final String? nota;
  final String creadoPor;
  final DateTime creadoEn;
  final DateTime modificadoEn;
  final bool anulado;

  const Movimiento({
    required this.id,
    required this.mes,
    this.fecha,
    required this.tipo,
    required this.concepto,
    required this.categoria,
    this.persona = 'Sin asignar',
    this.medio,
    this.montoUyuCentavos = 0,
    this.montoUsdCentavos = 0,
    this.estado = EstadoMovimiento.real,
    this.nota,
    required this.creadoPor,
    required this.creadoEn,
    required this.modificadoEn,
    this.anulado = false,
  });

  double get montoUyu => montoUyuCentavos / 100.0;
  double get montoUsd => montoUsdCentavos / 100.0;

  factory Movimiento.desdeValores({
    required String id,
    required DateTime mes,
    DateTime? fecha,
    required TipoMovimiento tipo,
    required String concepto,
    required String categoria,
    String persona = 'Sin asignar',
    String? medio,
    double montoUyu = 0.0,
    double montoUsd = 0.0,
    EstadoMovimiento estado = EstadoMovimiento.real,
    String? nota,
    required String creadoPor,
    required DateTime creadoEn,
    required DateTime modificadoEn,
    bool anulado = false,
  }) {
    return Movimiento(
      id: id,
      mes: mes,
      fecha: fecha,
      tipo: tipo,
      concepto: concepto,
      categoria: categoria,
      persona: persona,
      medio: medio,
      montoUyuCentavos: (montoUyu * 100).round(),
      montoUsdCentavos: (montoUsd * 100).round(),
      estado: estado,
      nota: nota,
      creadoPor: creadoPor,
      creadoEn: creadoEn,
      modificadoEn: modificadoEn,
      anulado: anulado,
    );
  }

  Movimiento copyWith({
    String? id,
    DateTime? mes,
    DateTime? fecha,
    TipoMovimiento? tipo,
    String? concepto,
    String? categoria,
    String? persona,
    String? medio,
    int? montoUyuCentavos,
    int? montoUsdCentavos,
    EstadoMovimiento? estado,
    String? nota,
    String? creadoPor,
    DateTime? creadoEn,
    DateTime? modificadoEn,
    bool? anulado,
  }) {
    return Movimiento(
      id: id ?? this.id,
      mes: mes ?? this.mes,
      fecha: fecha ?? this.fecha,
      tipo: tipo ?? this.tipo,
      concepto: concepto ?? this.concepto,
      categoria: categoria ?? this.categoria,
      persona: persona ?? this.persona,
      medio: medio ?? this.medio,
      montoUyuCentavos: montoUyuCentavos ?? this.montoUyuCentavos,
      montoUsdCentavos: montoUsdCentavos ?? this.montoUsdCentavos,
      estado: estado ?? this.estado,
      nota: nota ?? this.nota,
      creadoPor: creadoPor ?? this.creadoPor,
      creadoEn: creadoEn ?? this.creadoEn,
      modificadoEn: modificadoEn ?? this.modificadoEn,
      anulado: anulado ?? this.anulado,
    );
  }

  String get claveMes => '${mes.year}-${mes.month.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'claveMes': claveMes,
      'mes': mes.toIso8601String(),
      'fecha': fecha?.toIso8601String(),
      'tipo': tipo.name,
      'concepto': concepto,
      'categoria': categoria,
      'persona': persona,
      'medio': medio,
      'montoUyuCentavos': montoUyuCentavos,
      'montoUsdCentavos': montoUsdCentavos,
      'montoUyu': montoUyu,
      'montoUsd': montoUsd,
      'estado': estado.name,
      'nota': nota,
      'creadoPor': creadoPor,
      'creadoEn': creadoEn.toIso8601String(),
      'modificadoEn': modificadoEn.toIso8601String(),
      'anulado': anulado,
    };
  }

  factory Movimiento.fromMap(Map<String, dynamic> map, String docId) {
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

    return Movimiento(
      id: docId,
      mes: parseDate(map['mes'], DateTime.now()),
      fecha: map['fecha'] != null ? parseDate(map['fecha'], DateTime.now()) : null,
      tipo: TipoMovimiento.desdeTexto(map['tipo'] ?? 'gasto'),
      concepto: map['concepto'] ?? '',
      categoria: map['categoria'] ?? CategoriaConcepto.otros,
      persona: map['persona'] ?? 'Sin asignar',
      medio: map['medio'],
      montoUyuCentavos: getCents(map['montoUyuCentavos'], map['montoUyu']),
      montoUsdCentavos: getCents(map['montoUsdCentavos'], map['montoUsd']),
      estado: EstadoMovimiento.desdeTexto(map['estado'] ?? 'real'),
      nota: map['nota'],
      creadoPor: map['creadoPor'] ?? '',
      creadoEn: parseDate(map['creadoEn'], DateTime.now()),
      modificadoEn: parseDate(map['modificadoEn'], DateTime.now()),
      anulado: map['anulado'] ?? false,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Movimiento &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          mes == other.mes &&
          fecha == other.fecha &&
          tipo == other.tipo &&
          concepto == other.concepto &&
          categoria == other.categoria &&
          persona == other.persona &&
          medio == other.medio &&
          montoUyuCentavos == other.montoUyuCentavos &&
          montoUsdCentavos == other.montoUsdCentavos &&
          estado == other.estado &&
          nota == other.nota &&
          creadoPor == other.creadoPor &&
          anulado == other.anulado;

  @override
  int get hashCode =>
      id.hashCode ^
      mes.hashCode ^
      tipo.hashCode ^
      concepto.hashCode ^
      montoUyuCentavos.hashCode ^
      anulado.hashCode;
}
