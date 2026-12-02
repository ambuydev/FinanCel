class Installment {
  final String id;
  final String card;
  final String description;
  final double amountUyu;
  final double amountUsd;
  final DateTime firstInstallmentMonth;
  final int totalInstallments;
  final String createdBy;
  final DateTime createdAt;
  final bool isCanceled;

  const Installment({
    required this.id,
    required this.card,
    required this.description,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    required this.firstInstallmentMonth,
    required this.totalInstallments,
    this.createdBy = '',
    required this.createdAt,
    this.isCanceled = false,
  });

  /// mesUltimaCuota = mesPrimeraCuota + (totalCuotas - 1) meses
  DateTime get lastInstallmentMonth {
    final year = firstInstallmentMonth.year + (firstInstallmentMonth.month + totalInstallments - 2) ~/ 12;
    final month = (firstInstallmentMonth.month + totalInstallments - 2) % 12 + 1;
    return DateTime(year, month, 1);
  }

  bool isActiveInMonth(DateTime m) {
    if (isCanceled) return false;
    final targetVal = m.year * 12 + m.month;
    final startVal = firstInstallmentMonth.year * 12 + firstInstallmentMonth.month;
    final endVal = lastInstallmentMonth.year * 12 + lastInstallmentMonth.month;

    return targetVal >= startVal && targetVal <= endVal;
  }

  int installmentNumberInMonth(DateTime m) {
    final monthsBetween = (m.year - firstInstallmentMonth.year) * 12 + (m.month - firstInstallmentMonth.month);
    return monthsBetween + 1;
  }

  String installmentTag(DateTime m) {
    final num = installmentNumberInMonth(m);
    return '$num/$totalInstallments';
  }

  Installment copyWith({
    String? id,
    String? card,
    String? description,
    double? amountUyu,
    double? amountUsd,
    DateTime? firstInstallmentMonth,
    int? totalInstallments,
    String? createdBy,
    DateTime? createdAt,
    bool? isCanceled,
  }) {
    return Installment(
      id: id ?? this.id,
      card: card ?? this.card,
      description: description ?? this.description,
      amountUyu: amountUyu ?? this.amountUyu,
      amountUsd: amountUsd ?? this.amountUsd,
      firstInstallmentMonth: firstInstallmentMonth ?? this.firstInstallmentMonth,
      totalInstallments: totalInstallments ?? this.totalInstallments,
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
      'mesPrimeraCuota': firstInstallmentMonth.toIso8601String(),
      'totalCuotas': totalInstallments,
      'creadoPor': createdBy,
      'creadoEn': createdAt.toIso8601String(),
      'anulado': isCanceled,
    };
  }

  factory Installment.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    return Installment(
      id: docId,
      card: map['tarjeta'] ?? '',
      description: map['descripcion'] ?? '',
      amountUyu: (map['montoUyu'] as num?)?.toDouble() ?? 0.0,
      amountUsd: (map['montoUsd'] as num?)?.toDouble() ?? 0.0,
      firstInstallmentMonth: parseDate(map['mesPrimeraCuota'], DateTime.now()),
      totalInstallments: map['totalCuotas'] ?? 1,
      createdBy: map['creadoPor'] ?? '',
      createdAt: parseDate(map['creadoEn'], DateTime.now()),
      isCanceled: map['anulado'] ?? false,
    );
  }
}
