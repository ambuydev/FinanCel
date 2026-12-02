import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/transaction.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';
import '../../../core/utils/date_utils.dart';

class TransactionFormDialog extends ConsumerStatefulWidget {
  final Transaction? initialTransaction;

  const TransactionFormDialog({super.key, this.initialTransaction});

  static Future<void> show(BuildContext context, {Transaction? transaction}) {
    return showDialog(
      context: context,
      builder: (context) => TransactionFormDialog(initialTransaction: transaction),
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
  late TextEditingController _amountUyuController;
  late TextEditingController _amountUsdController;
  late TransactionStatus _status;
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final t = widget.initialTransaction;
    final selectedMonth = ref.read(selectedMonthProvider);

    _type = t?.type ?? MovementType.expense;
    _month = t?.month ?? selectedMonth;
    _date = t?.date;
    _conceptController = TextEditingController(text: t?.concept ?? '');
    _category = t?.category ?? ConceptCategory.cashAndGroceries;
    _person = t?.person ?? 'Sin asignar';
    _cardMedia = t?.cardMedia;
    _amountUyuController = TextEditingController(text: t != null && t.amountUyu > 0 ? t.amountUyu.toStringAsFixed(2) : '');
    _amountUsdController = TextEditingController(text: t != null && t.amountUsd > 0 ? t.amountUsd.toStringAsFixed(2) : '');
    _status = t?.status ?? TransactionStatus.real;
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

    final tx = Transaction(
      id: id,
      month: AppDateUtils.firstDayOfMonth(_month),
      date: _date,
      type: _type,
      concept: _conceptController.text.trim(),
      category: _category,
      person: _person,
      cardMedia: _cardMedia?.isEmpty == true ? null : _cardMedia,
      amountUyu: uyu,
      amountUsd: usd,
      status: _status,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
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
    final household = ref.watch(householdStreamProvider).value ??
        Household(
          id: 'demo',
          name: 'Hogar',
          creatorId: 'user',
          createdAt: DateTime.now(),
        );

    final members = ['Sin asignar', ...household.members];
    final cards = ['', ...household.creditCards];

    return AlertDialog(
      title: Text(widget.initialTransaction == null ? 'Nuevo Movimiento' : 'Editar Movimiento'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<MovementType>(
                segments: const [
                  ButtonSegment(value: MovementType.expense, label: Text('Gasto'), icon: Icon(Icons.remove_circle_outline)),
                  ButtonSegment(value: MovementType.income, label: Text('Ingreso'), icon: Icon(Icons.add_circle_outline)),
                  ButtonSegment(value: MovementType.payment, label: Text('Pago'), icon: Icon(Icons.payment)),
                ],
                selected: {_type},
                onSelectionChanged: (set) {
                  setState(() {
                    _type = set.first;
                    if (_type == MovementType.income) {
                      _category = ConceptCategory.income;
                    } else if (_category == ConceptCategory.income) {
                      _category = ConceptCategory.cashAndGroceries;
                    }
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _conceptController,
                decoration: const InputDecoration(
                  labelText: 'Concepto *',
                  hintText: 'Ej: Supermercado, Sueldo, VISA',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese un concepto' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Categoría', border: OutlineInputBorder()),
                items: ConceptCategory.values.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) => setState(() => _category = val!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _person,
                      decoration: const InputDecoration(labelText: 'Persona', border: OutlineInputBorder()),
                      items: members.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                      onChanged: (val) => setState(() => _person = val!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _cardMedia ?? '',
                      decoration: const InputDecoration(labelText: 'Tarjeta/Medio', border: OutlineInputBorder()),
                      items: cards.map((t) => DropdownMenuItem(value: t, child: Text(t.isEmpty ? 'Ninguna' : t))).toList(),
                      onChanged: (val) => setState(() => _cardMedia = val),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountUyuController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: r'Monto ($ UYU)',
                        border: OutlineInputBorder(),
                        prefixText: r'$ ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _amountUsdController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: r'Monto (U$S USD)',
                        border: OutlineInputBorder(),
                        prefixText: r'U$S ',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TransactionStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Estado', border: OutlineInputBorder()),
                items: TransactionStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.displayName))).toList(),
                onChanged: (val) => setState(() => _status = val!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Nota (Opcional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
