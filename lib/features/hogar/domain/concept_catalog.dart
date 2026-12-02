enum MovementType {
  expense,
  income,
  payment;

  String get displayName {
    switch (this) {
      case MovementType.expense:
        return 'Gasto';
      case MovementType.income:
        return 'Ingreso';
      case MovementType.payment:
        return 'Pago';
    }
  }

  static MovementType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'ingreso':
      case 'income':
        return MovementType.income;
      case 'pago':
      case 'payment':
        return MovementType.payment;
      case 'gasto':
      case 'expense':
      default:
        return MovementType.expense;
    }
  }
}

class ConceptCategory {
  static const String creditCards = 'Tarjetas';
  static const String housingAndServices = 'Vivienda y servicios';
  static const String cashAndGroceries = 'Efectivo y super';
  static const String others = 'Otros';
  static const String income = 'Ingresos';

  static List<String> get values => [
        creditCards,
        housingAndServices,
        cashAndGroceries,
        others,
        income,
      ];
}

class ConceptCatalog {
  final String id;
  final String name;
  final String category;
  final MovementType type;
  final String defaultPerson;

  const ConceptCatalog({
    required this.id,
    required this.name,
    required this.category,
    required this.type,
    this.defaultPerson = 'Sin asignar',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': name,
      'categoria': category,
      'tipo': type.name,
      'personaPorDefecto': defaultPerson,
    };
  }

  factory ConceptCatalog.fromMap(Map<String, dynamic> map, String docId) {
    return ConceptCatalog(
      id: docId,
      name: map['nombre'] ?? '',
      category: map['categoria'] ?? ConceptCategory.others,
      type: MovementType.fromString(map['tipo'] ?? 'gasto'),
      defaultPerson: map['personaPorDefecto'] ?? 'Sin asignar',
    );
  }
}
