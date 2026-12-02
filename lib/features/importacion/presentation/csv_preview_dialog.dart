import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/csv_service.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';

class CsvPreviewDialog extends ConsumerWidget {
  final CsvPreviewData previewData;

  const CsvPreviewDialog({super.key, required this.previewData});

  static Future<void> show(BuildContext context, CsvPreviewData data) {
    return showDialog(
      context: context,
      builder: (context) => CsvPreviewDialog(previewData: data),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalValid = previewData.validTransactions.length +
        previewData.validInstallments.length +
        previewData.validRecurring.length;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.preview, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Vista Previa (${previewData.entityType})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Summary Banner
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _StatChip(label: 'Válidos', count: totalValid, color: Colors.green),
                      _StatChip(label: 'Errores', count: previewData.rowErrors.length, color: Colors.red),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Errors List
              if (previewData.rowErrors.isNotEmpty) ...[
                const Text('Errores Encontrados:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                const SizedBox(height: 4),
                ...previewData.rowErrors.map((e) => Text('• $e', style: const TextStyle(color: Colors.red, fontSize: 12))),
                const SizedBox(height: 12),
              ],

              // Valid Transactions Preview
              if (previewData.validTransactions.isNotEmpty) ...[
                Text('Movimientos a Importar (${previewData.validTransactions.length}):', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...previewData.validTransactions.map((t) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.add_circle, color: Colors.green, size: 16),
                      title: Text(t.concept),
                      subtitle: Text('${t.category} • ${t.person}'),
                    )),
              ],

              // Valid Installments Preview
              if (previewData.validInstallments.isNotEmpty) ...[
                Text('Cuotas a Importar (${previewData.validInstallments.length}):', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                ...previewData.validInstallments.map((c) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.credit_card, color: Colors.blue, size: 16),
                      title: Text(c.description),
                      subtitle: Text(c.card),
                    )),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (totalValid > 0)
          ElevatedButton(
            onPressed: () async {
              final householdId = ref.read(currentHouseholdIdProvider);

              if (previewData.entityType == 'movimientos') {
                final repo = ref.read(transactionRepositoryProvider);
                for (final tx in previewData.validTransactions) {
                  await repo.saveTransaction(householdId, tx);
                }
              } else if (previewData.entityType == 'cuotas') {
                final repo = ref.read(installmentRepositoryProvider);
                for (final inst in previewData.validInstallments) {
                  await repo.saveInstallment(householdId, inst);
                }
              }

              if (context.mounted) {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('¡Importación completada! ($totalValid procesados)')),
                );
              }
            },
            child: const Text('Confirmar e Importar'),
          ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatChip({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(count.toString(), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: color)),
      ],
    );
  }
}
