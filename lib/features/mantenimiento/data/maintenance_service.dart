import '../../movimientos/domain/transaction.dart';
import '../../movimientos/data/transaction_repository.dart';
import '../../cuotas/domain/installment.dart';
import '../../cuotas/data/installment_repository.dart';

class MaintenanceService {
  /// Normaliza conceptos limpiando espacios múltiples y caracteres extraños
  static String normalizeText(String text) {
    return text.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Normaliza descripciones de movimientos en el repositorio
  Future<int> normalizeTransactions({
    required List<Transaction> transactions,
    required String householdId,
    required TransactionRepository txRepo,
  }) async {
    int updatedCount = 0;

    for (final tx in transactions) {
      if (tx.isCanceled) continue;

      final cleanConcept = normalizeText(tx.concept);
      final cleanCategory = normalizeText(tx.category);

      if (cleanConcept != tx.concept || cleanCategory != tx.category) {
        final updatedTx = tx.copyWith(
          concept: cleanConcept,
          category: cleanCategory,
          updatedAt: DateTime.now(),
        );
        await txRepo.saveTransaction(householdId, updatedTx);
        updatedCount++;
      }
    }

    return updatedCount;
  }

  /// Encuentra grupos de movimientos duplicados (mismo mes, concepto, tipo y monto)
  List<List<Transaction>> findDuplicateTransactions(List<Transaction> transactions) {
    final Map<String, List<Transaction>> groups = {};

    for (final tx in transactions) {
      if (tx.isCanceled) continue;

      final key = '${tx.month.year}-${tx.month.month}_${tx.type.name}_${normalizeText(tx.concept).toLowerCase()}_${tx.amountUyu.toStringAsFixed(2)}_${tx.amountUsd.toStringAsFixed(2)}';
      groups.putIfAbsent(key, () => []).add(tx);
    }

    return groups.values.where((list) => list.length > 1).toList();
  }

  /// Elimina/anula movimientos duplicados dejando únicamente el primer registro de cada grupo
  Future<int> mergeDuplicates({
    required List<List<Transaction>> duplicateGroups,
    required String householdId,
    required TransactionRepository txRepo,
  }) async {
    int canceledCount = 0;

    for (final group in duplicateGroups) {
      if (group.length <= 1) continue;

      // Ordenar por fecha de creación (mantiene el más antiguo)
      final sorted = List<Transaction>.from(group)..sort((a, b) => a.createdAt.compareTo(b.createdAt));

      // El primero se conserva, los demás se anulan
      for (int i = 1; i < sorted.length; i++) {
        await txRepo.cancelTransaction(householdId, sorted[i].id);
        canceledCount++;
      }
    }

    return canceledCount;
  }

  /// Audita compras en cuotas para verificar consistencia
  int auditInstallmentsConsistency(List<Installment> installments) {
    int issuesFound = 0;

    for (final inst in installments) {
      if (inst.isCanceled) continue;
      if (inst.totalInstallments <= 0 || (inst.amountUyu <= 0 && inst.amountUsd <= 0)) {
        issuesFound++;
      }
    }

    return issuesFound;
  }
}
