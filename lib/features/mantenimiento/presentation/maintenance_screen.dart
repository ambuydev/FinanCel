import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/localization_service.dart';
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
      final txs = ref.read(transactionsStreamProvider).value ?? [];
      final txRepo = ref.read(transactionRepositoryProvider);

      final cleanedCount = await _service.normalizeTransactions(
        transactions: txs,
        householdId: householdId,
        txRepo: txRepo,
      );

      if (mounted) {
        _showReportDialog(
          'Normalización Completada',
          'Se procesaron y limpiaron $cleanedCount movimientos con éxito.',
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
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Unificar'),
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
    ref.watch(languageProvider);
    final loc = LocalizationService();

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.text('mantenimiento_bd')),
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
                      Row(
                        children: [
                          const Icon(Icons.cleaning_services, color: Colors.indigo),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(loc.text('normalizacion_texto'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc.text('limpiar_espacios_desc'),
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runNormalization,
                        icon: const Icon(Icons.play_arrow),
                        label: Text(loc.text('ejecutar_normalizacion')),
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
                      Row(
                        children: [
                          const Icon(Icons.content_copy, color: Colors.deepOrange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(loc.text('deteccion_duplicados'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc.text('duplicados_desc'),
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runDuplicateDetection,
                        icon: const Icon(Icons.search),
                        label: Text(loc.text('buscar_unificar_duplicados')),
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
                      Row(
                        children: [
                          const Icon(Icons.fact_check, color: Colors.teal),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(loc.text('auditoria_cuotas'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc.text('auditoria_desc'),
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _isLoading ? null : _runInstallmentAudit,
                        icon: const Icon(Icons.assessment),
                        label: Text(loc.text('auditar_cuotas')),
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
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
