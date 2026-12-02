import 'package:cloud_firestore/cloud_firestore.dart';

class Account {
  final String id;
  final String accountName;
  final double amountUyu;
  final double amountUsd;
  final String currency; // 'UYU', 'USD', 'BIMONETARY'
  final String accountType; // 'BANK', 'CASH', 'WALLET', 'OTHER'
  final String? cardMedia; // 'BROU', 'ITAÚ', 'SANTANDER', 'BBVA', etc.
  final bool includeInTotal;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isCanceled;

  const Account({
    required this.id,
    required this.accountName,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    this.currency = 'UYU',
    this.accountType = 'BANK',
    this.cardMedia,
    this.includeInTotal = true,
    this.createdBy = '',
    required this.createdAt,
    required this.updatedAt,
    this.isCanceled = false,
  });

  int get amountUyuCentavos => (amountUyu * 100).round();
  int get amountUsdCentavos => (amountUsd * 100).round();

  factory Account.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseTime(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Account(
      id: docId,
      accountName: map['nombreCuenta']?.toString() ?? map['accountName']?.toString() ?? '',
      amountUyu: (map['montoUyu'] ?? map['amountUyu'] ?? 0.0).toDouble(),
      amountUsd: (map['montoUsd'] ?? map['amountUsd'] ?? 0.0).toDouble(),
      currency: map['moneda']?.toString() ?? map['currency']?.toString() ?? 'UYU',
      accountType: map['tipoCuenta']?.toString() ?? map['accountType']?.toString() ?? 'BANK',
      cardMedia: map['medioEntidad']?.toString() ?? map['cardMedia']?.toString(),
      includeInTotal: map['incluirEnTotal'] ?? map['includeInTotal'] ?? true,
      createdBy: map['creadoPor']?.toString() ?? '',
      createdAt: parseTime(map['creadoEn']),
      updatedAt: parseTime(map['actualizadoEn'] ?? map['creadoEn']),
      isCanceled: map['anulado'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombreCuenta': accountName,
      'montoUyu': amountUyu,
      'montoUsd': amountUsd,
      'moneda': currency,
      'tipoCuenta': accountType,
      'medioEntidad': cardMedia,
      'incluirEnTotal': includeInTotal,
      'creadoPor': createdBy,
      'creadoEn': Timestamp.fromDate(createdAt),
      'actualizadoEn': Timestamp.fromDate(updatedAt),
      'anulado': isCanceled,
    };
  }

  Account copyWith({
    String? id,
    String? accountName,
    double? amountUyu,
    double? amountUsd,
    String? currency,
    String? accountType,
    String? cardMedia,
    bool? includeInTotal,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isCanceled,
  }) {
    return Account(
      id: id ?? this.id,
      accountName: accountName ?? this.accountName,
      amountUyu: amountUyu ?? this.amountUyu,
      amountUsd: amountUsd ?? this.amountUsd,
      currency: currency ?? this.currency,
      accountType: accountType ?? this.accountType,
      cardMedia: cardMedia ?? this.cardMedia,
      includeInTotal: includeInTotal ?? this.includeInTotal,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isCanceled: isCanceled ?? this.isCanceled,
    );
  }
}
