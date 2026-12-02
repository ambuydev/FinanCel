class HouseholdMember {
  final String uid;
  final String name;
  final String role; // 'creador', 'administrador', 'miembro'
  final DateTime addedAt;

  const HouseholdMember({
    required this.uid,
    required this.name,
    this.role = 'miembro',
    required this.addedAt,
  });

  HouseholdMember copyWith({
    String? uid,
    String? name,
    String? role,
    DateTime? addedAt,
  }) {
    return HouseholdMember(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      role: role ?? this.role,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'nombre': name,
      'rol': role,
      'agregadoEn': addedAt.toIso8601String(),
    };
  }

  factory HouseholdMember.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value == null) return fallback;
      if (value is String) return DateTime.parse(value);
      if (value is DateTime) return value;
      return fallback;
    }

    return HouseholdMember(
      uid: docId.isNotEmpty ? docId : (map['uid'] ?? ''),
      name: map['nombre'] ?? '',
      role: map['rol'] ?? 'miembro',
      addedAt: parseDate(map['agregadoEn'], DateTime.now()),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HouseholdMember &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          name == other.name &&
          role == other.role;

  @override
  int get hashCode => uid.hashCode ^ name.hashCode ^ role.hashCode;
}
