import 'package:uuid/uuid.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/data/transaction_repository.dart';
import '../../cuotas/domain/installment.dart';
import '../../cuotas/data/installment_repository.dart';
import '../../recurrentes/domain/recurring_expense.dart';
import '../../recurrentes/data/recurring_repository.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../../core/utils/date_utils.dart';

class CsvRowError {
  final int rowNumber;
  final String rawLine;
  final String errorMessage;

  const CsvRowError({
    required this.rowNumber,
    required this.rawLine,
    required this.errorMessage,
  });

  @override
  String toString() => 'Fila $rowNumber: $errorMessage';
}

class CsvPreviewData {
  final String entityType; // 'movimientos', 'cuotas', 'recurrentes'
  final List<Transaction> validTransactions;
  final List<Installment> validInstallments;
  final List<RecurringExpense> validRecurring;
  final List<CsvRowError> rowErrors;
  final int existingIdsCount;
  final int newIdsCount;

  const CsvPreviewData({
    required this.entityType,
    this.validTransactions = const [],
    this.validInstallments = const [],
    this.validRecurring = const [],
    this.rowErrors = const [],
    this.existingIdsCount = 0,
    this.newIdsCount = 0,
  });

  bool get hasErrors => rowErrors.isNotEmpty;
  int get totalValidCount => validTransactions.length + validInstallments.length + validRecurring.length;
}

class CsvService {
  // Export Transactions to UTF-8 CSV with semicolon delimiter
  static String exportTransactionsToCsv(List<Transaction> transactions) {
    final buffer = StringBuffer();
    buffer.writeln('id;mes;fecha;tipo;concepto;categoria;persona;medio;montoUyu;montoUsd;estado;nota;anulado');

    for (final t in transactions) {
      final mesStr = '${t.month.year}-${t.month.month.toString().padLeft(2, '0')}-01';
      final fechaStr = t.date != null ? '${t.date!.year}-${t.date!.month.toString().padLeft(2, '0')}-${t.date!.day.toString().padLeft(2, '0')}' : '';
      final noteEscaped = (t.note ?? '').replaceAll(';', ',');

      buffer.writeln(
        '${t.id};$mesStr;$fechaStr;${t.type.name};${t.concept};${t.category};${t.person};${t.cardMedia ?? ""};${t.amountUyu.toStringAsFixed(2)};${t.amountUsd.toStringAsFixed(2)};${t.status.name};$noteEscaped;${t.isCanceled}',
      );
    }

    return buffer.toString();
  }

  // Export Installments to UTF-8 CSV with semicolon delimiter
  static String exportInstallmentsToCsv(List<Installment> installments) {
    final buffer = StringBuffer();
    buffer.writeln('id;tarjeta;descripcion;montoUyu;montoUsd;mesPrimeraCuota;totalCuotas;anulado');

    for (final i in installments) {
      final mesStr = '${i.firstInstallmentMonth.year}-${i.firstInstallmentMonth.month.toString().padLeft(2, '0')}-01';
      final descEscaped = i.description.replaceAll(';', ',');

      buffer.writeln(
        '${i.id};${i.card};$descEscaped;${i.amountUyu.toStringAsFixed(2)};${i.amountUsd.toStringAsFixed(2)};$mesStr;${i.totalInstallments};${i.isCanceled}',
      );
    }

    return buffer.toString();
  }

  // Export Recurring to UTF-8 CSV with semicolon delimiter
  static String exportRecurringToCsv(List<RecurringExpense> recurringList) {
    final buffer = StringBuffer();
    buffer.writeln('id;tarjeta;descripcion;montoUyu;montoUsd;desde;hasta;naturaleza;anulado');

    for (final r in recurringList) {
      final desdeStr = '${r.startDate.year}-${r.startDate.month.toString().padLeft(2, '0')}-01';
      final hastaStr = r.endDate != null ? '${r.endDate!.year}-${r.endDate!.month.toString().padLeft(2, '0')}-01' : '';
      final descEscaped = r.description.replaceAll(';', ',');

      buffer.writeln(
        '${r.id};${r.card};$descEscaped;${r.amountUyu.toStringAsFixed(2)};${r.amountUsd.toStringAsFixed(2)};$desdeStr;$hastaStr;${r.nature.name};${r.isCanceled}',
      );
    }

    return buffer.toString();
  }

  // Parse and Validate Transactions CSV
  static CsvPreviewData parseAndValidateTransactionsCsv(String csvContent, List<Transaction> existingTransactions) {
    final lines = csvContent.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) {
      return const CsvPreviewData(entityType: 'movimientos', rowErrors: [CsvRowError(rowNumber: 0, rawLine: '', errorMessage: 'El archivo CSV está vacío.')]);
    }

    final header = lines.first.trim().toLowerCase();
    if (!header.contains('concepto') || !header.contains('montouyu')) {
      return const CsvPreviewData(entityType: 'movimientos', rowErrors: [CsvRowError(rowNumber: 1, rawLine: '', errorMessage: 'El formato de cabecera CSV es inválido para movimientos.')]);
    }

    final existingIds = existingTransactions.map((t) => t.id).toSet();
    final List<Transaction> validTxs = [];
    final List<CsvRowError> errors = [];
    int existingCount = 0;
    int newCount = 0;

    for (int i = 1; i < lines.length; i++) {
      final rawLine = lines[i].trim();
      final cols = rawLine.split(';');

      if (cols.length < 5) {
        errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'La fila no tiene suficientes columnas (mínimo 5).'));
        continue;
      }

      try {
        final rawId = cols[0].trim();
        final id = rawId.isNotEmpty ? rawId : const Uuid().v4();
        final monthDt = DateTime.parse(cols[1].trim());
        final dateDt = cols.length > 2 && cols[2].trim().isNotEmpty ? DateTime.parse(cols[2].trim()) : null;
        final type = MovementType.fromString(cols.length > 3 ? cols[3].trim() : 'gasto');
        final concept = cols.length > 4 ? cols[4].trim() : '';
        final category = cols.length > 5 ? cols[5].trim() : ConceptCategory.cashAndGroceries;
        final person = cols.length > 6 ? cols[6].trim() : 'Sin asignar';
        final cardMedia = cols.length > 7 && cols[7].trim().isNotEmpty ? cols[7].trim() : null;
        final uyu = cols.length > 8 ? (double.tryParse(cols[8].trim().replaceAll(',', '.')) ?? 0.0) : 0.0;
        final usd = cols.length > 9 ? (double.tryParse(cols[9].trim().replaceAll(',', '.')) ?? 0.0) : 0.0;
        final status = TransactionStatus.fromString(cols.length > 10 ? cols[10].trim() : 'real');
        final note = cols.length > 11 && cols[11].trim().isNotEmpty ? cols[11].trim() : null;
        final isCanceled = cols.length > 12 ? (cols[12].trim().toLowerCase() == 'true') : false;

        if (concept.isEmpty) {
          errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'El concepto no puede estar vacío.'));
          continue;
        }

        if (uyu == 0 && usd == 0) {
          errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'El monto UYU o USD debe ser mayor a cero.'));
          continue;
        }

        final tx = Transaction(
          id: id,
          month: AppDateUtils.firstDayOfMonth(monthDt),
          date: dateDt,
          type: type,
          concept: concept,
          category: category,
          person: person,
          cardMedia: cardMedia,
          amountUyu: uyu,
          amountUsd: usd,
          status: status,
          note: note,
          createdBy: 'import_csv',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          isCanceled: isCanceled,
        );

        validTxs.add(tx);
        if (existingIds.contains(id)) {
          existingCount++;
        } else {
          newCount++;
        }
      } catch (e) {
        errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'Error al procesar campos: $e'));
      }
    }

    return CsvPreviewData(
      entityType: 'movimientos',
      validTransactions: validTxs,
      rowErrors: errors,
      existingIdsCount: existingCount,
      newIdsCount: newCount,
    );
  }

  // Parse and Validate Installments CSV
  static CsvPreviewData parseAndValidateInstallmentsCsv(String csvContent, List<Installment> existingInstallments) {
    final lines = csvContent.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) {
      return const CsvPreviewData(entityType: 'cuotas', rowErrors: [CsvRowError(rowNumber: 0, rawLine: '', errorMessage: 'El archivo CSV está vacío.')]);
    }

    final existingIds = existingInstallments.map((i) => i.id).toSet();
    final List<Installment> validItems = [];
    final List<CsvRowError> errors = [];
    int existingCount = 0;
    int newCount = 0;

    for (int i = 1; i < lines.length; i++) {
      final rawLine = lines[i].trim();
      final cols = rawLine.split(';');

      if (cols.length < 5) {
        errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'La fila no tiene suficientes columnas.'));
        continue;
      }

      try {
        final rawId = cols[0].trim();
        final id = rawId.isNotEmpty ? rawId : const Uuid().v4();
        final card = cols[1].trim();
        final description = cols[2].trim();
        final uyu = double.tryParse(cols[3].trim().replaceAll(',', '.')) ?? 0.0;
        final usd = cols.length > 4 ? (double.tryParse(cols[4].trim().replaceAll(',', '.')) ?? 0.0) : 0.0;
        final firstMonth = cols.length > 5 ? DateTime.parse(cols[5].trim()) : DateTime.now();
        final totalCuotas = cols.length > 6 ? (int.tryParse(cols[6].trim()) ?? 1) : 1;
        final isCanceled = cols.length > 7 ? (cols[7].trim().toLowerCase() == 'true') : false;

        if (totalCuotas <= 0) {
          errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'El total de cuotas debe ser mayor a 0.'));
          continue;
        }

        final item = Installment(
          id: id,
          card: card,
          description: description,
          amountUyu: uyu,
          amountUsd: usd,
          firstInstallmentMonth: AppDateUtils.firstDayOfMonth(firstMonth),
          totalInstallments: totalCuotas,
          createdBy: 'import_csv',
          createdAt: DateTime.now(),
          isCanceled: isCanceled,
        );

        validItems.add(item);
        if (existingIds.contains(id)) {
          existingCount++;
        } else {
          newCount++;
        }
      } catch (e) {
        errors.add(CsvRowError(rowNumber: i + 1, rawLine: rawLine, errorMessage: 'Error al procesar campos: $e'));
      }
    }

    return CsvPreviewData(
      entityType: 'cuotas',
      validInstallments: validItems,
      rowErrors: errors,
      existingIdsCount: existingCount,
      newIdsCount: newCount,
    );
  }

  // Commit Idempotent Import to Repositories
  static Future<void> commitImport({
    required String householdId,
    required CsvPreviewData previewData,
    required TransactionRepository txRepo,
    required InstallmentRepository instRepo,
    required RecurringRepository recRepo,
  }) async {
    if (previewData.entityType == 'movimientos') {
      for (final tx in previewData.validTransactions) {
        await txRepo.saveTransaction(householdId, tx);
      }
    } else if (previewData.entityType == 'cuotas') {
      for (final inst in previewData.validInstallments) {
        await instRepo.saveInstallment(householdId, inst);
      }
    } else if (previewData.entityType == 'recurrentes') {
      for (final rec in previewData.validRecurring) {
        await recRepo.saveRecurring(householdId, rec);
      }
    }
  }
}
