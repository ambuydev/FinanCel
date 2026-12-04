import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../data/receipt_scanner_service.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/presentation/transaction_form_dialog.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../proyectos/presentation/projects_controller.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/localization/localization_service.dart';

class ReceiptScannerDialog extends ConsumerStatefulWidget {
  const ReceiptScannerDialog({super.key});

  static Future<void> show(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => const ReceiptScannerDialog(),
    );
  }

  @override
  ConsumerState<ReceiptScannerDialog> createState() => _ReceiptScannerDialogState();
}

class _ReceiptScannerDialogState extends ConsumerState<ReceiptScannerDialog> {
  final ReceiptScannerService _service = ReceiptScannerService();

  bool _isProcessing = false;
  XFile? _capturedFile;
  ParsedReceipt? _parsedReceipt;

  void _pickAndScan(ImageSource source) async {
    setState(() {
      _isProcessing = true;
      _capturedFile = null;
      _parsedReceipt = null;
    });

    final photo = await _service.captureReceiptImage(source: source);
    if (photo == null) {
      if (mounted) setState(() => _isProcessing = false);
      return;
    }

    final projects = ref.read(projectsStreamProvider).value ?? [];
    final household = ref.read(householdStreamProvider).value;

    final parsed = await _service.analyzeImageWithVisionAi(
      photo,
      availableProjects: projects,
      primaryCurrency: household?.primaryCurrency ?? 'UYU',
      secondaryCurrency: household?.secondaryCurrency,
    );

    if (mounted) {
      setState(() {
        _capturedFile = photo;
        _parsedReceipt = parsed;
        _isProcessing = false;
      });
    }
  }

  void _confirmAndOpenEditableForm() {
    final res = _parsedReceipt;
    if (res == null) return;

    final selectedMonth = ref.read(selectedMonthProvider);
    final now = DateTime.now();

    final prefilledTx = Transaction(
      id: '',
      month: AppDateUtils.firstDayOfMonth(selectedMonth),
      date: now,
      type: MovementType.expense,
      concept: res.merchantName,
      category: res.category,
      amountUyu: res.amountUyu,
      amountUsd: res.amountUsd,
      status: TransactionStatus.real,
      projectId: res.projectId,
      note: res.imagePath != null ? 'Comprobante: ${res.imagePath}' : null,
      createdBy: 'usuario_foto',
      createdAt: now,
      updatedAt: now,
    );

    Navigator.of(context).pop();
    TransactionFormDialog.show(
      context,
      transaction: prefilledTx,
      initialProjectId: res.projectId,
      initialType: MovementType.expense,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final res = _parsedReceipt;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(Icons.camera_alt, color: colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Escáner de Tickets por Foto',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isProcessing) ...[
              const SizedBox(height: 20),
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Analizando imagen con Gemini 1.5 Flash Vision...', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 20),
            ] else if (_capturedFile == null) ...[
              const Text(
                'Toma una foto al ticket o selecciona un comprobante de la galería:',
                style: TextStyle(fontSize: 13, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Cámara'),
                    onPressed: () => _pickAndScan(ImageSource.camera),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galería'),
                    onPressed: () => _pickAndScan(ImageSource.gallery),
                  ),
                ],
              ),
            ] else ...[
              // Preview parsed result
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '📸 TICKET PROCESADO',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatPair(res?.amountUyu ?? 0, res?.amountUsd ?? 0),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (res?.processedByAi == true) ? Colors.green.shade100 : Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              res?.processedByAi == true ? Icons.auto_awesome : Icons.flash_on,
                              size: 14,
                              color: res?.processedByAi == true ? Colors.green.shade900 : Colors.amber.shade900,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              res?.processedByAi == true ? 'PROCESADO CON FIREBASE AI LOGIC (financel-a6ef8)' : 'PROCESADO CON OCR LOCAL',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: res?.processedByAi == true ? Colors.green.shade900 : Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (res?.aiErrorMessage != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Text(
                            'Aviso API Gemini: ${res!.aiErrorMessage}',
                            style: TextStyle(fontSize: 10, color: Colors.red.shade900, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text('Comercio: ${res?.merchantName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      if (res?.projectId != null)
                        Text('Proyecto ID: ${res?.projectId}', style: const TextStyle(fontSize: 11, color: Colors.indigo)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(LocalizationService().text('cancelar')),
        ),
        if (res != null)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            icon: const Icon(Icons.check),
            label: const Text('Confirmar y Revisar'),
            onPressed: _confirmAndOpenEditableForm,
          ),
      ],
    );
  }
}
