import '../../hogar/domain/concept_catalog.dart';

enum TransactionStatus {
  real,
  projected;

  String get displayName {
    switch (this) {
      case TransactionStatus.real:
        return 'Real';
      case TransactionStatus.projected:
        return 'Proyectado';
    }
  }

  static TransactionStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'proyectado':
      case 'projected':
        return TransactionStatus.projected;
      case 'real':
      default:
        return TransactionStatus.real;
    }
  }
}

class Transaction {
  final String id;
  final DateTime month; // First day of accounting month
  final DateTime? date;
  final MovementType type;
  final String concept;
  final String category;
  final String person;
  final String? cardMedia; // Tarjeta / medio (opcional)
  final double amountUyu;
  final double amountUsd;
  final TransactionStatus status;
  final String? note;
  final String? projectId; // ID de Proyecto / Obra (opcional)
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isCanceled; // Soft delete

  const Transaction({
    required this.id,
    required this.month,
    this.date,
    required this.type,
    required this.concept,
    required this.category,
    this.person = 'Sin asignar',
    this.cardMedia,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    this.status = TransactionStatus.real,
    this.note,
    this.projectId,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.isCanceled = false,
  });

  Transaction copyWith({
    String? id,
    DateTime? month,
    DateTime? date,
    MovementType? type,
    String? concept,
    String? category,
    String? person,
    String? cardMedia,
    double? amountUyu,
    double? amountUsd,
    TransactionStatus? status,
    String? note,
    String? projectId,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isCanceled,
  }) {
    return Transaction(
      id: id ?? this.id,
      month: month ?? this.month,
      date: date ?? this.date,
      type: type ?? this.type,
      concept: concept ?? this.concept,
      category: category ?? this.category,
      person: person ?? this.person,
      cardMedia: cardMedia ?? this.cardMedia,
      amountUyu: amountUyu ?? this.amountUyu,
      amountUsd: amountUsd ?? this.amountUsd,
      status: status ?? this.status,
      note: note ?? this.note,
      projectId: projectId ?? this.projectId,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isCanceled: isCanceled ?? this.isCanceled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mes': month.toIso8601String(),
      'fecha': date?.toIso8601String(),
      'tipo': type.name,
      'concepto': concept,
      'categoria': category,
      'persona': person,
      'medio': cardMedia,
      'montoUyu': amountUyu,
      'montoUsd': amountUsd,
      'estado': status.name,
      'nota': note,
      'proyectoId': projectId,
      'creadoPor': createdBy,
      'creadoEn': createdAt.toIso8601String(),
      'modificadoEn': updatedAt.toIso8601String(),
      'anulado': isCanceled,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    return Transaction(
      id: docId,
      month: parseDate(map['mes'], DateTime.now()),
      date: map['fecha'] != null ? parseDate(map['fecha'], DateTime.now()) : null,
      type: MovementType.fromString(map['tipo'] ?? 'gasto'),
      concept: map['concepto'] ?? '',
      category: map['categoria'] ?? ConceptCategory.others,
      person: map['persona'] ?? 'Sin asignar',
      cardMedia: map['medio'],
      amountUyu: (map['montoUyu'] as num?)?.toDouble() ?? 0.0,
      amountUsd: (map['montoUsd'] as num?)?.toDouble() ?? 0.0,
      status: TransactionStatus.fromString(map['estado'] ?? 'real'),
      note: map['nota'],
      projectId: map['proyectoId'],
      createdBy: map['creadoPor'] ?? '',
      createdAt: parseDate(map['creadoEn'], DateTime.now()),
      updatedAt: parseDate(map['modificadoEn'], DateTime.now()),
      isCanceled: map['anulado'] ?? false,
    );
  }
}
