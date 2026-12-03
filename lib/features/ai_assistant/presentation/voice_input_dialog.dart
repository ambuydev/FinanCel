import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/voice_parser_service.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/presentation/transaction_form_dialog.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../proyectos/presentation/projects_controller.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/localization/localization_service.dart';

class VoiceInputDialog extends ConsumerStatefulWidget {
  const VoiceInputDialog({super.key});

  static Future<void> show(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => const VoiceInputDialog(),
    );
  }

  @override
  ConsumerState<VoiceInputDialog> createState() => _VoiceInputDialogState();
}

class _VoiceInputDialogState extends ConsumerState<VoiceInputDialog> with SingleTickerProviderStateMixin {
  final VoiceParserService _parserService = VoiceParserService();
  late AnimationController _animController;

  bool _isListening = false;
  String _spokenText = '';
  ParsedVoiceTransaction? _parsedResult;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _startListening();
  }

  @override
  void dispose() {
    _animController.dispose();
    _parserService.stopListening();
    super.dispose();
  }

  void _startListening() async {
    setState(() {
      _isListening = true;
      _spokenText = '';
      _parsedResult = null;
    });

    final projects = ref.read(projectsStreamProvider).value ?? [];
    final household = ref.read(householdStreamProvider).value;
    final speechLocale = LocalizationService().speechLocaleId;

    await _parserService.startListening(
      localeId: speechLocale,
      onResult: (text) {
        if (mounted) {
          setState(() {
            _spokenText = text;
            _parsedResult = VoiceParserService.parseText(
              text,
              availableProjects: projects,
              primaryCurrency: household?.primaryCurrency ?? 'UYU',
              secondaryCurrency: household?.secondaryCurrency,
            );
          });
        }
      },
      onDone: () {
        if (mounted) {
          setState(() => _isListening = false);
        }
      },
    );
  }

  void _stopListening() async {
    await _parserService.stopListening();
    if (mounted) {
      setState(() => _isListening = false);
    }
  }

  void _confirmAndOpenEditableForm() {
    final res = _parsedResult;
    if (res == null) return;

    final selectedMonth = ref.read(selectedMonthProvider);
    final now = DateTime.now();

    final prefilledTx = Transaction(
      id: '',
      month: AppDateUtils.firstDayOfMonth(selectedMonth),
      date: now,
      type: res.type,
      concept: res.concept,
      category: res.category,
      amountUyu: res.amountUyu,
      amountUsd: res.amountUsd,
      status: TransactionStatus.real,
      projectId: res.projectId,
      createdBy: 'usuario_voz',
      createdAt: now,
      updatedAt: now,
    );

    Navigator.of(context).pop();
    TransactionFormDialog.show(
      context,
      transaction: prefilledTx,
      initialProjectId: res.projectId,
      initialType: res.type,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final res = _parsedResult;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: _isListening ? Colors.red.shade100 : colorScheme.primaryContainer,
            child: Icon(
              Icons.mic,
              color: _isListening ? Colors.red : colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _isListening ? LocalizationService().text('escuchando') : LocalizationService().text('dictado_voz'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isListening) ...[
              ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.15).animate(_animController),
                child: const CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.redAccent,
                  child: Icon(Icons.mic, size: 40, color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                LocalizationService().text('escuchando'),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],

            // Spoken Text Display Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _spokenText.isEmpty ? '...' : '"$_spokenText"',
                style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),

            // Parsed Result Preview Card
            if (res != null) ...[
              Card(
                color: res.type == MovementType.income ? Colors.green.shade50 : colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            res.type == MovementType.income ? '🟢 INGRESO DETECTADO' : '🔴 GASTO DETECTADO',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              color: res.type == MovementType.income ? Colors.green.shade900 : colorScheme.onPrimaryContainer,
                            ),
                          ),
                          Text(
                            CurrencyFormatter.formatPair(res.amountUyu, res.amountUsd),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Concepto: ${res.concept}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      if (res.projectId != null)
                        Text('Proyecto ID: ${res.projectId}', style: const TextStyle(fontSize: 11, color: Colors.indigo)),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (_isListening)
          OutlinedButton.icon(
            icon: const Icon(Icons.stop),
            label: const Text('Detener'),
            onPressed: _stopListening,
          )
        else
          OutlinedButton.icon(
            icon: const Icon(Icons.mic),
            label: const Text('Reintentar'),
            onPressed: _startListening,
          ),
        if (res != null)
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
            ),
            icon: const Icon(Icons.check),
            label: Text(LocalizationService().text('confirmar_cargar')),
            onPressed: _confirmAndOpenEditableForm,
          ),
      ],
    );
  }
}
