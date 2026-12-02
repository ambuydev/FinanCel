import 'package:cloud_firestore/cloud_firestore.dart';

class Goal {
  final String id;
  final String title;
  final double targetAmountUyu;
  final double currentAmountUyu;
  final double targetAmountUsd;
  final double currentAmountUsd;
  final String currency; // 'UYU' or 'USD'
  final String icon; // 'flag', 'savings', 'flight', 'directions_car', 'home', 'star', 'shopping_bag'
  final String createdBy;
  final DateTime createdAt;
  final bool isCanceled;

  const Goal({
    required this.id,
    required this.title,
    this.targetAmountUyu = 0.0,
    this.currentAmountUyu = 0.0,
    this.targetAmountUsd = 0.0,
    this.currentAmountUsd = 0.0,
    this.currency = 'UYU',
    this.icon = 'savings',
    this.createdBy = '',
    required this.createdAt,
    this.isCanceled = false,
  });

  int get targetAmountUyuCentavos => (targetAmountUyu * 100).round();
  int get currentAmountUyuCentavos => (currentAmountUyu * 100).round();
  int get targetAmountUsdCentavos => (targetAmountUsd * 100).round();
  int get currentAmountUsdCentavos => (currentAmountUsd * 100).round();

  double get progressPercentage {
    if (currency == 'USD') {
      if (targetAmountUsdCentavos <= 0) return 0.0;
      return (currentAmountUsdCentavos / targetAmountUsdCentavos).clamp(0.0, 1.0);
    } else {
      if (targetAmountUyuCentavos <= 0) return 0.0;
      return (currentAmountUyuCentavos / targetAmountUyuCentavos).clamp(0.0, 1.0);
    }
  }

  bool get isCompleted => progressPercentage >= 1.0;

  factory Goal.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseTime(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Goal(
      id: docId,
      title: map['titulo']?.toString() ?? map['title']?.toString() ?? '',
      targetAmountUyu: (map['montoObjetivoUyu'] ?? map['targetAmountUyu'] ?? 0.0).toDouble(),
      currentAmountUyu: (map['montoActualUyu'] ?? map['currentAmountUyu'] ?? 0.0).toDouble(),
      targetAmountUsd: (map['montoObjetivoUsd'] ?? map['targetAmountUsd'] ?? 0.0).toDouble(),
      currentAmountUsd: (map['montoActualUsd'] ?? map['currentAmountUsd'] ?? 0.0).toDouble(),
      currency: map['moneda']?.toString() ?? map['currency']?.toString() ?? 'UYU',
      icon: map['icono']?.toString() ?? map['icon']?.toString() ?? 'savings',
      createdBy: map['creadoPor']?.toString() ?? '',
      createdAt: parseTime(map['creadoEn']),
      isCanceled: map['anulado'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': title,
      'montoObjetivoUyu': targetAmountUyu,
      'montoActualUyu': currentAmountUyu,
      'montoObjetivoUsd': targetAmountUsd,
      'montoActualUsd': currentAmountUsd,
      'moneda': currency,
      'icono': icon,
      'creadoPor': createdBy,
      'creadoEn': Timestamp.fromDate(createdAt),
      'anulado': isCanceled,
    };
  }

  Goal copyWith({
    String? id,
    String? title,
    double? targetAmountUyu,
    double? currentAmountUyu,
    double? targetAmountUsd,
    double? currentAmountUsd,
    String? currency,
    String? icon,
    String? createdBy,
    DateTime? createdAt,
    bool? isCanceled,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      targetAmountUyu: targetAmountUyu ?? this.targetAmountUyu,
      currentAmountUyu: currentAmountUyu ?? this.currentAmountUyu,
      targetAmountUsd: targetAmountUsd ?? this.targetAmountUsd,
      currentAmountUsd: currentAmountUsd ?? this.currentAmountUsd,
      currency: currency ?? this.currency,
      icon: icon ?? this.icon,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      isCanceled: isCanceled ?? this.isCanceled,
    );
  }
}
