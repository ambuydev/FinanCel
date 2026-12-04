import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/localization_service.dart';
import '../domain/transaction.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../proyectos/domain/project.dart';
import '../../proyectos/presentation/projects_controller.dart';
import '../../../core/utils/date_utils.dart';

class TransactionFormDialog extends ConsumerStatefulWidget {
  final Transaction? initialTransaction;
  final String? initialProjectId;
  final MovementType? initialType;

  const TransactionFormDialog({
    super.key,
    this.initialTransaction,
    this.initialProjectId,
    this.initialType,
  });

  static Future<void> show(
    BuildContext context, {
    Transaction? transaction,
    String? initialProjectId,
    MovementType? initialType,
  }) {
    return showDialog(
      context: context,
      builder: (context) => TransactionFormDialog(
        initialTransaction: transaction,
        initialProjectId: initialProjectId,
        initialType: initialType,
      ),
    );
  }

  @override
  ConsumerState<TransactionFormDialog> createState() => _TransactionFormDialogState();
}

class _TransactionFormDialogState extends ConsumerState<TransactionFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late MovementType _type;
  late DateTime _month;
  DateTime? _date;
  late TextEditingController _conceptController;
  late String _category;
  late String _person;
  String? _cardMedia;
  String? _selectedProjectId;
  late TextEditingController _amountUyuController;
  late TextEditingController _amountUsdController;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTransaction;
    final selectedMonth = ref.read(selectedMonthProvider);

    _type = t?.type ?? widget.initialType ?? MovementType.expense;
    _month = t?.month ?? selectedMonth;
    _date = t?.date;
    _conceptController = TextEditingController(text: t?.concept ?? '');
    _category = t?.category ?? 'Sin categoría';
    _person = t?.person ?? 'Sin asignar';
    _cardMedia = t?.cardMedia;
    _selectedProjectId = t?.projectId ?? widget.initialProjectId;
    _amountUyuController = TextEditingController(text: t != null && t.amountUyu > 0 ? t.amountUyu.toStringAsFixed(2) : '');
    _amountUsdController = TextEditingController(text: t != null && t.amountUsd > 0 ? t.amountUsd.toStringAsFixed(2) : '');
    _noteController = TextEditingController(text: t?.note ?? '');
  }

  @override
  void dispose() {
    _conceptController.dispose();
    _amountUyuController.dispose();
    _amountUsdController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(transactionRepositoryProvider);

    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final id = widget.initialTransaction?.id ?? const Uuid().v4();
    final now = DateTime.now();

    final isProjectContext = _selectedProjectId != null && _selectedProjectId!.isNotEmpty;

    final tx = Transaction(
      id: id,
      month: AppDateUtils.firstDayOfMonth(_month),
      date: _date,
      type: _type,
      concept: _conceptController.text.trim(),
      category: isProjectContext ? 'Proyecto' : _category,
      person: isProjectContext ? 'Sin asignar' : _person,
      cardMedia: _cardMedia?.isEmpty == true ? null : _cardMedia,
      amountUyu: uyu,
      amountUsd: usd,
      status: TransactionStatus.real,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
      projectId: isProjectContext ? _selectedProjectId : null,
      createdBy: widget.initialTransaction?.createdBy ?? 'user_demo',
      createdAt: widget.initialTransaction?.createdAt ?? now,
      updatedAt: now,
      isCanceled: widget.initialTransaction?.isCanceled ?? false,
    );

    repo.saveTransaction(householdId, tx);
    Navigator.of(context).pop();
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

    final projects = ref.watch(projectsStreamProvider).value ?? [];

    final members = ['Sin asignar', ...household.members];
    final cards = ['', ...household.creditCards];

    final categoriesList = household.categories.isNotEmpty
        ? household.categories
        : const ['Sin categoría'];

    if (!categoriesList.contains(_category)) {
      _category = categoriesList.first;
    }

    final isProjectContext = _selectedProjectId != null && _selectedProjectId!.isNotEmpty;

    return AlertDialog(
      title: Row(
        children: [
          Icon(isProjectContext ? Icons.work : Icons.receipt_long, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.initialTransaction == null
                  ? (isProjectContext ? loc.text('registrar_en_proyecto') : loc.text('nuevo_movimiento'))
                  : loc.text('editar_movimiento'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
              TextFormField(
                controller: _conceptController,
                decoration: InputDecoration(
                  labelText: loc.text('concepto'),
                  hintText: 'Ej: Supermercado, Insumos, Flete',
                  border: const OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese un concepto' : null,
              ),

              // Hide Category Dropdown when transaction belongs to a Project
              if (!isProjectContext) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: InputDecoration(labelText: loc.text('categoria'), border: const OutlineInputBorder()),
                  items: categoriesList.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (val) => setState(() => _category = val!),
                ),
              ],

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

              if (isProjectContext) ...[
                DropdownButtonFormField<String>(
                  initialValue: _cardMedia ?? '',
                  decoration: InputDecoration(labelText: '${loc.text("tarjeta_medio")} (Opcional)', border: const OutlineInputBorder()),
                  items: cards.map((t) => DropdownMenuItem(value: t, child: Text(t.isEmpty ? loc.text('ninguna') : t))).toList(),
                  onChanged: (val) => setState(() => _cardMedia = val),
                ),
              ] else ...[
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
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountUyuController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: loc.text('monto_uyu'),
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
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  labelText: loc.text('nota_opcional'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.text('cancelar')),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(loc.text('guardar')),
        ),
      ],
    );
  }
}
