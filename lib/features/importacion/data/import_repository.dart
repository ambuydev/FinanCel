import '../domain/import_data.dart';

class ImportRepository {
  Future<ImportData> getImportStats() async {
    return const ImportData(
      transactionsLoaded: 0,
      installmentsLoaded: 0,
      recurringLoaded: 0,
    );
  }
}
