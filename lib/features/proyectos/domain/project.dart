import 'package:cloud_firestore/cloud_firestore.dart';

enum ProjectStatus {
  quote,
  inProgress,
  completed;

  String get displayName {
    switch (this) {
      case ProjectStatus.quote:
        return 'En Cotización';
      case ProjectStatus.inProgress:
        return 'En Ejecución';
      case ProjectStatus.completed:
        return 'Finalizado';
    }
  }

  static ProjectStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'en_cotizacion':
      case 'quote':
        return ProjectStatus.quote;
      case 'finalizado':
      case 'completed':
        return ProjectStatus.completed;
      case 'en_ejecucion':
      case 'inprogress':
      default:
        return ProjectStatus.inProgress;
    }
  }
}

class Project {
  final String id;
  final String name;
  final String clientName;
  final double estimatedBudgetUyu;
  final double estimatedBudgetUsd;
  final ProjectStatus status;
  final String? notes;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isCanceled;

  const Project({
    required this.id,
    required this.name,
    this.clientName = '',
    this.estimatedBudgetUyu = 0.0,
    this.estimatedBudgetUsd = 0.0,
    this.status = ProjectStatus.inProgress,
    this.notes,
    this.createdBy = '',
    required this.createdAt,
    required this.updatedAt,
    this.isCanceled = false,
  });

  int get estimatedBudgetUyuCentavos => (estimatedBudgetUyu * 100).round();
  int get estimatedBudgetUsdCentavos => (estimatedBudgetUsd * 100).round();

  factory Project.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseTime(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return Project(
      id: docId,
      name: map['nombre']?.toString() ?? map['name']?.toString() ?? '',
      clientName: map['cliente']?.toString() ?? map['clientName']?.toString() ?? '',
      estimatedBudgetUyu: (map['presupuestoEstimadoUyu'] ?? map['estimatedBudgetUyu'] ?? 0.0).toDouble(),
      estimatedBudgetUsd: (map['presupuestoEstimadoUsd'] ?? map['estimatedBudgetUsd'] ?? 0.0).toDouble(),
      status: ProjectStatus.fromString(map['estado']?.toString() ?? 'en_ejecucion'),
      notes: map['notas']?.toString() ?? map['notes']?.toString(),
      createdBy: map['creadoPor']?.toString() ?? '',
      createdAt: parseTime(map['creadoEn']),
      updatedAt: parseTime(map['actualizadoEn'] ?? map['creadoEn']),
      isCanceled: map['anulado'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nombre': name,
      'cliente': clientName,
      'presupuestoEstimadoUyu': estimatedBudgetUyu,
      'presupuestoEstimadoUsd': estimatedBudgetUsd,
      'estado': status.name,
      'notas': notes,
      'creadoPor': createdBy,
      'creadoEn': Timestamp.fromDate(createdAt),
      'actualizadoEn': Timestamp.fromDate(updatedAt),
      'anulado': isCanceled,
    };
  }

  Project copyWith({
    String? id,
    String? name,
    String? clientName,
    double? estimatedBudgetUyu,
    double? estimatedBudgetUsd,
    ProjectStatus? status,
    String? notes,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isCanceled,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      clientName: clientName ?? this.clientName,
      estimatedBudgetUyu: estimatedBudgetUyu ?? this.estimatedBudgetUyu,
      estimatedBudgetUsd: estimatedBudgetUsd ?? this.estimatedBudgetUsd,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isCanceled: isCanceled ?? this.isCanceled,
    );
  }
}
