import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/csv_service.dart';
import 'csv_preview_dialog.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../movimientos/domain/transaction.dart';
import '../../movimientos/presentation/transaction_form_dialog.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../proyectos/domain/project.dart';
import '../../proyectos/presentation/projects_controller.dart';
import '../../ai_assistant/presentation/voice_input_dialog.dart';
import '../../ai_assistant/presentation/receipt_scanner_dialog.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _formKey = GlobalKey<FormState>();

  late MovementType _type;
  late DateTime _month;
  String _conceptText = '';
  String _category = 'Sin categoría';
  late String _person;
  String? _cardMedia;
  String? _selectedProjectId;
  late TextEditingController _amountUyuController;
  late TextEditingController _amountUsdController;
  late TransactionStatus _status;
  final TextEditingController _conceptTextController = TextEditingController();
  final TextEditingController _csvImportController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final selectedMonth = ref.read(selectedMonthProvider);

    _type = MovementType.expense;
    _month = selectedMonth;
    _person = 'Sin asignar';
    _amountUyuController = TextEditingController();
    _amountUsdController = TextEditingController();
    _status = TransactionStatus.real;
  }

  @override
  void dispose() {
    _amountUyuController.dispose();
    _amountUsdController.dispose();
    _conceptTextController.dispose();
    _csvImportController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _conceptTextController.clear();
    _amountUyuController.clear();
    _amountUsdController.clear();
    setState(() {
      _conceptText = '';
      _person = 'Sin asignar';
      _cardMedia = null;
      _selectedProjectId = null;
    });
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_conceptText.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor ingrese o seleccione un concepto.')),
      );
      return;
    }

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(transactionRepositoryProvider);

    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    if (uyu == 0 && usd == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingrese un monto en UYU o USD.')),
      );
      return;
    }

    final now = DateTime.now();
    final tx = Transaction(
      id: const Uuid().v4(),
      month: AppDateUtils.firstDayOfMonth(_month),
      type: _type,
      concept: _conceptText.trim(),
      category: _category,
      person: _person,
      cardMedia: _cardMedia?.isEmpty == true ? null : _cardMedia,
      amountUyu: uyu,
      amountUsd: usd,
      status: _status,
      projectId: _selectedProjectId?.isEmpty == true ? null : _selectedProjectId,
      createdBy: 'usuario',
      createdAt: now,
      updatedAt: now,
    );

    await repo.saveTransaction(householdId, tx);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Movimiento "$_conceptText" guardado con éxito.'),
          duration: const Duration(seconds: 2),
        ),
      );
      _resetForm();
    }
  }

  void _confirmDeleteTransaction(BuildContext context, Transaction t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Anular Movimiento'),
        content: Text('¿Desea anular el movimiento "${t.concept}" de ${CurrencyFormatter.formatPair(t.amountUyu, t.amountUsd)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(LocalizationService().text('cancelar')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final householdId = ref.read(currentHouseholdIdProvider);
              await ref.read(transactionRepositoryProvider).cancelTransaction(householdId, t.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Movimiento "${t.concept}" anulado.')),
                );
              }
            },
            child: const Text('Anular'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(String entityType) {
    _csvImportController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.file_upload, color: Colors.indigo),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Importar $entityType CSV',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pegue el contenido CSV con separador punto y coma (;).\nSe validará fila por fila antes de guardar.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _csvImportController,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'id;mes;fecha;tipo;concepto;categoria;persona;medio;montoUyu;montoUsd;estado;nota;anulado\n...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(LocalizationService().text('cancelar')),
            ),
            ElevatedButton(
              onPressed: () {
                final content = _csvImportController.text.trim();
                if (content.isEmpty) return;

                Navigator.of(context).pop();

                CsvPreviewData preview;
                if (entityType == 'movimientos') {
                  final existing = ref.read(transactionsStreamProvider).value ?? [];
                  preview = CsvService.parseAndValidateTransactionsCsv(content, existing);
                } else {
                  final existing = ref.read(installmentsStreamProvider).value ?? [];
                  preview = CsvService.parseAndValidateInstallmentsCsv(content, existing);
                }

                CsvPreviewDialog.show(context, preview);
              },
              child: const Text('Validar y Ver Vista Previa'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final loc = LocalizationService();

    final household = ref.watch(householdStreamProvider).value ??
        Household(
          id: 'demo',
          name: 'Hogar',
          creatorId: 'user',
          createdAt: DateTime.now(),
        );

    final concepts = ref.watch(conceptsStreamProvider).value ?? [];
    final recentTxs = ref.watch(recentTransactionsStreamProvider).value ?? [];
    final activeRecentTxs = recentTxs.where((t) => !t.isCanceled).toList();
    final allTxs = ref.watch(transactionsStreamProvider).value ?? [];
    final allInsts = ref.watch(installmentsStreamProvider).value ?? [];
    final allRecs = ref.watch(recurringStreamProvider).value ?? [];
    final projects = ref.watch(projectsStreamProvider).value ?? [];
    final hasPendingWrites = ref.watch(pendingSyncStreamProvider).value ?? false;

    final members = ['Sin asignar', ...household.members];
    final cards = ['', ...household.creditCards];

    final categoriesList = household.categories.isNotEmpty
        ? household.categories
        : const ['Sin categoría'];

    if (!categoriesList.contains(_category)) {
      _category = categoriesList.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: HouseholdSelectorWidget(),
        centerTitle: false,
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 4.0),
            child: LanguagePickerWidget(),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Chip(
              avatar: Icon(
                hasPendingWrites ? Icons.sync_problem : Icons.cloud_done,
                size: 16,
                color: hasPendingWrites ? Colors.amber[900] : Colors.green[800],
              ),
              label: Text(
                hasPendingWrites ? 'Pendiente' : 'Sincronizado',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: hasPendingWrites ? Colors.amber[900] : Colors.green[800],
                ),
              ),
              backgroundColor: hasPendingWrites ? Colors.amber[50] : Colors.green[50],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Quick Registration Form
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              loc.text('registro_rapido'),
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.camera_alt, color: Colors.indigo),
                                tooltip: 'Escanear Ticket por Foto',
                                onPressed: () => ReceiptScannerDialog.show(context),
                              ),
                              IconButton(
                                icon: const Icon(Icons.mic, color: Colors.purple),
                                tooltip: 'Dictar por Voz',
                                onPressed: () => VoiceInputDialog.show(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<MovementType>(
                        segments: [
                          ButtonSegment(value: MovementType.expense, label: Text(loc.text('gastos')), icon: const Icon(Icons.remove_circle_outline)),
                          ButtonSegment(value: MovementType.income, label: Text(loc.text('ingresos')), icon: const Icon(Icons.add_circle_outline)),
                        ],
                        selected: {_type},
                        onSelectionChanged: (set) {
                          setState(() {
                            _type = set.first;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      RawAutocomplete<String>(
                        textEditingController: _conceptTextController,
                        focusNode: FocusNode(),
                        optionsBuilder: (TextEditingValue textEditingValue) {
                          final query = textEditingValue.text.trim().toLowerCase();
                          if (query.isEmpty) {
                            return concepts.map((c) => c.name);
                          }
                          final matches = concepts
                              .where((c) => c.name.toLowerCase().contains(query))
                              .map((c) => c.name)
                              .toList();
                          if (!matches.contains(textEditingValue.text)) {
                            matches.add(textEditingValue.text);
                          }
                          return matches;
                        },
                        onSelected: (String selection) {
                          setState(() {
                            _conceptText = selection;
                            _conceptTextController.text = selection;

                            final match = concepts.firstWhere(
                              (c) => c.name.toLowerCase() == selection.toLowerCase(),
                              orElse: () => ConceptCatalog(
                                id: '',
                                name: selection,
                                category: _category,
                                type: _type,
                              ),
                            );

                            if (match.id.isNotEmpty) {
                              if (categoriesList.contains(match.category)) {
                                _category = match.category;
                              }
                              _type = match.type;
                              if (members.contains(match.defaultPerson)) {
                                _person = match.defaultPerson;
                              }
                            }
                          });
                        },
                        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                          return TextFormField(
                            controller: controller,
                            focusNode: focusNode,
                            decoration: InputDecoration(
                              labelText: '${loc.text("concepto")}',
                              hintText: 'Ej: Supermercado, Sueldo, VISA',
                              prefixIcon: const Icon(Icons.search),
                              border: const OutlineInputBorder(),
                            ),
                            onChanged: (val) {
                              setState(() => _conceptText = val);
                            },
                          );
                        },
                        optionsViewBuilder: (context, onSelected, options) {
                          return Align(
                            alignment: Alignment.topLeft,
                            child: Material(
                              elevation: 4,
                              borderRadius: BorderRadius.circular(8),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width - 64,
                                  maxHeight: 200,
                                ),
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  itemCount: options.length,
                                  itemBuilder: (context, index) {
                                    final option = options.elementAt(index);
                                    final exists = concepts.any((c) => c.name.toLowerCase() == option.toLowerCase());

                                    return ListTile(
                                      dense: true,
                                      title: Text(option),
                                      subtitle: exists
                                          ? Text(concepts.firstWhere((c) => c.name.toLowerCase() == option.toLowerCase()).category)
                                          : const Text('+ Crear concepto nuevo', style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                                      onTap: () {
                                        if (!exists && option.trim().isNotEmpty) {
                                          final newConcept = ConceptCatalog(
                                            id: const Uuid().v4(),
                                            name: option.trim(),
                                            category: _category,
                                            type: _type,
                                          );
                                          final householdId = ref.read(currentHouseholdIdProvider);
                                          ref.read(householdRepositoryProvider).saveConcept(householdId, newConcept);
                                        }
                                        onSelected(option);
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _category,
                        decoration: InputDecoration(labelText: loc.text('categoria'), border: const OutlineInputBorder()),
                        items: categoriesList.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (val) => setState(() => _category = val!),
                      ),
                      if (projects.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _selectedProjectId ?? '',
                          decoration: InputDecoration(labelText: loc.text('proyecto_obra_opcional'), border: const OutlineInputBorder()),
                          items: [
                            DropdownMenuItem(value: '', child: Text(loc.text('ninguno_general'))),
                            ...projects.where((p) => !p.isCanceled).map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))),
                          ],
                          onChanged: (val) => setState(() => _selectedProjectId = val),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _amountUyuController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: '${loc.text("monto_uyu")} *',
                                border: const OutlineInputBorder(),
                                prefixText: r'$ ',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _amountUsdController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: loc.text('monto_usd'),
                                border: const OutlineInputBorder(),
                                prefixText: r'U$S ',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _person,
                              decoration: InputDecoration(labelText: loc.text('persona'), border: const OutlineInputBorder()),
                              items: members.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                              onChanged: (val) => setState(() => _person = val!),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _cardMedia ?? '',
                              decoration: InputDecoration(labelText: loc.text('tarjeta_medio'), border: const OutlineInputBorder()),
                              items: cards.map((t) => DropdownMenuItem(value: t, child: Text(t.isEmpty ? loc.text('ninguna') : t))).toList(),
                              onChanged: (val) => setState(() => _cardMedia = val),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.save),
                        label: Text(loc.text('guardar_movimiento'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Recent Transactions List
            Text(
              loc.text('ultimos_movimientos'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (activeRecentTxs.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(loc.text('sin_movimientos')),
                ),
              )
            else
              ...activeRecentTxs.take(5).map((t) {
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    title: Text(t.concept, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${t.category} • ${t.person}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          CurrencyFormatter.formatPair(t.amountUyu, t.amountUsd),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: t.type == MovementType.income ? Colors.green : Colors.red,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, size: 18),
                          tooltip: 'Editar',
                          onPressed: () => TransactionFormDialog.show(context, transaction: t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                          tooltip: 'Anular / Eliminar',
                          onPressed: () => _confirmDeleteTransaction(context, t),
                        ),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 24),

            // Import/Export Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Importación y Exportación CSV (UTF-8, separador ;)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.upload_file, size: 18),
                          label: const Text('Importar Movimientos CSV'),
                          onPressed: () => _showImportDialog('movimientos'),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.upload_file, size: 18),
                          label: const Text('Importar Cuotas CSV'),
                          onPressed: () => _showImportDialog('cuotas'),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Exportar Movimientos'),
                          onPressed: () {
                            final csv = CsvService.exportTransactionsToCsv(allTxs);
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('CSV Movimientos Exportado'),
                                content: SingleChildScrollView(child: SelectableText(csv)),
                                actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(loc.text('cancelar')))],
                              ),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Exportar Cuotas'),
                          onPressed: () {
                            final csv = CsvService.exportInstallmentsToCsv(allInsts);
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('CSV Cuotas Exportado'),
                                content: SingleChildScrollView(child: SelectableText(csv)),
                                actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(loc.text('cancelar')))],
                              ),
                            );
                          },
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Exportar Recurrentes'),
                          onPressed: () {
                            final csv = CsvService.exportRecurringToCsv(allRecs);
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('CSV Recurrentes Exportado'),
                                content: SingleChildScrollView(child: SelectableText(csv)),
                                actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(loc.text('cancelar')))],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
