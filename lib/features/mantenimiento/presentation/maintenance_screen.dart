import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/maintenance_service.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen> {
  final MaintenanceService _service = MaintenanceService();
  bool _isLoading = false;

  void _showReportDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _runNormalization() async {
    setState(() => _isLoading = true);
    try {
      final householdId = ref.read(currentHouseholdIdProvider);
      final txRepo = ref.read(transactionRepositoryProvider);
      final transactions = ref.read(transactionsStreamProvider).value ?? [];

      final updatedCount = await _service.normalizeTransactions(
        transactions: transactions,
        householdId: householdId,
        txRepo: txRepo,
      );

      if (mounted) {
        _showReportDialog(
          'Normalización Finalizada',
          'Se limpiaron e inspeccionaron $updatedCount movimientos en la base de datos del hogar.',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _runDuplicateDetection() async {
    setState(() => _isLoading = true);
    try {
      final transactions = ref.read(transactionsStreamProvider).value ?? [];
      final duplicates = _service.findDuplicateTransactions(transactions);

      if (duplicates.isEmpty) {
        if (mounted) {
          _showReportDialog(
            'Integridad de la BD',
            '¡Excelente! No se encontraron movimientos duplicados en la base de datos.',
          );
        }
        return;
      }

      int totalDupes = duplicates.fold(0, (sum, list) => sum + (list.length - 1));

      if (mounted) {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Unificar Duplicados Detectados'),
            content: Text(
              'Se encontraron $totalDupes movimientos duplicados en ${duplicates.length} grupos.\n\n'
              '¿Desea conservar el registro original y anular los duplicados de forma automatizada?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
                child: const Text('Unificar Duplicados'),
              ),
            ],
          ),
        );

        if (confirm == true) {
          final householdId = ref.read(currentHouseholdIdProvider);
          final txRepo = ref.read(transactionRepositoryProvider);

          final canceledCount = await _service.mergeDuplicates(
            duplicateGroups: duplicates,
            householdId: householdId,
            txRepo: txRepo,
          );

          if (mounted) {
            _showReportDialog(
              'Unificación Completada',
              'Se anularon con éxito $canceledCount movimientos duplicados.',
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _runInstallmentAudit() async {
    final installments = ref.read(installmentsStreamProvider).value ?? [];
    final issues = _service.auditInstallmentsConsistency(installments);

    if (issues == 0) {
      _showReportDialog(
        'Auditoría de Cuotas',
        '¡Todo correcto! No se encontraron inconsistencias en las compras en cuotas registradas.',
      );
    } else {
      _showReportDialog(
        'Auditoría de Cuotas',
        'Se encontraron $issues compras en cuotas con inconsistencias en el número de cuotas o montos.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mantenimiento y Sanidad de la BD'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.cleaning_services, color: Colors.indigo),
                          SizedBox(width: 8),
                          Text('Normalización de Texto y Descripciones', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Limpia espacios adicionales y caracteres de formato en conceptos e importaciones CSV.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runNormalization,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Ejecutar Normalización'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.content_copy, color: Colors.deepOrange),
                          SizedBox(width: 8),
                          Text('Detección y Unificación de Duplicados', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Busca registros idénticos creados por doble importación de archivos CSV y los unifica.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runDuplicateDetection,
                        icon: const Icon(Icons.search),
                        label: const Text('Buscar y Unificar Duplicados'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.verified, color: Colors.teal),
                          SizedBox(width: 8),
                          Text('Auditoría de Consistencia de Cuotas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Verifica que el número total de cuotas y los montos registrados sean consistentes.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runInstallmentAudit,
                        icon: const Icon(Icons.fact_check),
                        label: const Text('Auditar Cuotas'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
