enum RecurringNature {
  subscriptionContract,
  variableConsumption;

  String get displayName {
    switch (this) {
      case RecurringNature.subscriptionContract:
        return 'Contrato / Suscripción';
      case RecurringNature.variableConsumption:
        return 'Consumo Variable';
    }
  }

  static RecurringNature fromString(String value) {
    if (value.contains('variable') || value == 'consumo_variable') {
      return RecurringNature.variableConsumption;
    }
    return RecurringNature.subscriptionContract;
  }
}

class RecurringExpense {
  final String id;
  final String card;
  final String description;
  final double amountUyu;
  final double amountUsd;
  final DateTime startDate; // First day of start month
  final DateTime? endDate; // null = open-ended (sin fin)
  final RecurringNature nature;
  final String createdBy;
  final DateTime createdAt;
  final bool isCanceled;

  const RecurringExpense({
    required this.id,
    required this.card,
    required this.description,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    required this.startDate,
    this.endDate,
    this.nature = RecurringNature.subscriptionContract,
    this.createdBy = '',
    required this.createdAt,
    this.isCanceled = false,
  });

  bool isActiveInMonth(DateTime m) {
    if (isCanceled) return false;
    final targetVal = m.year * 12 + m.month;
    final startVal = startDate.year * 12 + startDate.month;
    if (targetVal < startVal) return false;

    if (endDate != null) {
      final endVal = endDate!.year * 12 + endDate!.month;
      if (targetVal > endVal) return false;
    }

    return true;
  }

  RecurringExpense copyWith({
    String? id,
    String? card,
    String? description,
    double? amountUyu,
    double? amountUsd,
    DateTime? startDate,
    DateTime? endDate,
    RecurringNature? nature,
    String? createdBy,
    DateTime? createdAt,
    bool? isCanceled,
  }) {
    return RecurringExpense(
      id: id ?? this.id,
      card: card ?? this.card,
      description: description ?? this.description,
      amountUyu: amountUyu ?? this.amountUyu,
      amountUsd: amountUsd ?? this.amountUsd,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      nature: nature ?? this.nature,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      isCanceled: isCanceled ?? this.isCanceled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tarjeta': card,
      'descripcion': description,
      'montoUyu': amountUyu,
      'montoUsd': amountUsd,
      'desde': startDate.toIso8601String(),
      'hasta': endDate?.toIso8601String(),
      'naturaleza': nature.name,
      'creadoPor': createdBy,
      'creadoEn': createdAt.toIso8601String(),
      'anulado': isCanceled,
    };
  }

  factory RecurringExpense.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    return RecurringExpense(
      id: docId,
      card: map['tarjeta'] ?? '',
      description: map['descripcion'] ?? '',
      amountUyu: (map['montoUyu'] as num?)?.toDouble() ?? 0.0,
      amountUsd: (map['montoUsd'] as num?)?.toDouble() ?? 0.0,
      startDate: parseDate(map['desde'], DateTime.now()),
      endDate: map['hasta'] != null ? parseDate(map['hasta'], DateTime.now()) : null,
      nature: RecurringNature.fromString(map['naturaleza'] ?? 'contrato_suscripcion'),
      createdBy: map['creadoPor'] ?? '',
      createdAt: parseDate(map['creadoEn'], DateTime.now()),
      isCanceled: map['anulado'] ?? false,
    );
  }
}
