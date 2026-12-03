class Household {
  final String id;
  final String name;
  final String creatorId;
  final String inviteCode; // e.g. "FC8X2K"
  final List<String> memberIds; // UIDs of members who can access
  final List<String> members; // Display names
  final List<String> creditCards;
  final List<String> categories;
  final String primaryCurrency;
  final String primaryCurrencySymbol;
  final String? secondaryCurrency;
  final String? secondaryCurrencySymbol;
  final DateTime createdAt;

  static const List<String> defaultCards = [];

  const Household({
    required this.id,
    required this.name,
    required this.creatorId,
    this.inviteCode = '',
    this.memberIds = const [],
    this.members = const [],
    this.creditCards = const [],
    this.categories = const [],
    this.primaryCurrency = 'UYU',
    this.primaryCurrencySymbol = r'$',
    this.secondaryCurrency = 'USD',
    this.secondaryCurrencySymbol = r'U$S',
    required this.createdAt,
  });

  bool get hasCurrenciesConfigured => primaryCurrency.isNotEmpty;
  bool get isDualCurrency => secondaryCurrency != null && secondaryCurrency!.isNotEmpty;

  Household copyWith({
    String? id,
    String? name,
    String? creatorId,
    String? inviteCode,
    List<String>? memberIds,
    List<String>? members,
    List<String>? creditCards,
    List<String>? categories,
    String? primaryCurrency,
    String? primaryCurrencySymbol,
    String? secondaryCurrency,
    String? secondaryCurrencySymbol,
    DateTime? createdAt,
  }) {
    return Household(
      id: id ?? this.id,
      name: name ?? this.name,
      creatorId: creatorId ?? this.creatorId,
      inviteCode: inviteCode ?? this.inviteCode,
      memberIds: memberIds ?? this.memberIds,
      members: members ?? this.members,
      creditCards: creditCards ?? this.creditCards,
      categories: categories ?? this.categories,
      primaryCurrency: primaryCurrency ?? this.primaryCurrency,
      primaryCurrencySymbol: primaryCurrencySymbol ?? this.primaryCurrencySymbol,
      secondaryCurrency: secondaryCurrency ?? this.secondaryCurrency,
      secondaryCurrencySymbol: secondaryCurrencySymbol ?? this.secondaryCurrencySymbol,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': name,
      'creadorId': creatorId,
      'codigoInvitacion': inviteCode,
      'miembrosIds': memberIds,
      'miembros': members,
      'tarjetas': creditCards,
      'categorias': categories,
      'monedaPrincipal': primaryCurrency,
      'simboloMonedaPrincipal': primaryCurrencySymbol,
      'monedaSecundaria': secondaryCurrency,
      'simboloMonedaSecundaria': secondaryCurrencySymbol,
      'creadoEn': createdAt.toIso8601String(),
    };
  }

  factory Household.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    return Household(
      id: docId,
      name: map['nombre'] ?? 'Mi Hogar',
      creatorId: map['creadorId'] ?? '',
      inviteCode: map['codigoInvitacion'] ?? '',
      memberIds: map['miembrosIds'] != null ? List<String>.from(map['miembrosIds']) : [],
      members: map['miembros'] != null ? List<String>.from(map['miembros']) : [],
      creditCards: map['tarjetas'] != null ? List<String>.from(map['tarjetas']) : const [],
      categories: map['categorias'] != null ? List<String>.from(map['categorias']) : const [],
      primaryCurrency: map['monedaPrincipal'] ?? 'UYU',
      primaryCurrencySymbol: map['simboloMonedaPrincipal'] ?? r'$',
      secondaryCurrency: map['monedaSecundaria'] ?? 'USD',
      secondaryCurrencySymbol: map['simboloMonedaSecundaria'] ?? r'U$S',
      createdAt: parseDate(map['creadoEn'], DateTime.now()),
    );
  }
}
