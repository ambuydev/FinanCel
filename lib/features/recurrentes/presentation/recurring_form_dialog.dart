import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/recurring_expense.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';

class RecurringFormDialog extends ConsumerStatefulWidget {
  final RecurringExpense? initialRecurring;

  const RecurringFormDialog({super.key, this.initialRecurring});

  static Future<void> show(BuildContext context, {RecurringExpense? recurring}) {
    return showDialog(
      context: context,
      builder: (context) => RecurringFormDialog(initialRecurring: recurring),
    );
  }

  @override
  ConsumerState<RecurringFormDialog> createState() => _RecurringFormDialogState();
}

class _RecurringFormDialogState extends ConsumerState<RecurringFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late String _card;
  late TextEditingController _descriptionController;
  late TextEditingController _amountUyuController;
  late TextEditingController _amountUsdController;
  late DateTime _startDate;
  DateTime? _endDate;
  late RecurringNature _nature;

  @override
  void initState() {
    super.initState();
    final rec = widget.initialRecurring;
    final selectedMonth = ref.read(selectedMonthProvider);

    _card = rec?.card ?? 'VISA';
    _descriptionController = TextEditingController(text: rec?.description ?? '');
    _amountUyuController = TextEditingController(text: rec != null && rec.amountUyu > 0 ? rec.amountUyu.toStringAsFixed(2) : '');
    _amountUsdController = TextEditingController(text: rec != null && rec.amountUsd > 0 ? rec.amountUsd.toStringAsFixed(2) : '');
    _startDate = rec?.startDate ?? selectedMonth;
    _endDate = rec?.endDate;
    _nature = rec?.nature ?? RecurringNature.subscriptionContract;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountUyuController.dispose();
    _amountUsdController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(recurringRepositoryProvider);

    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final id = widget.initialRecurring?.id ?? const Uuid().v4();
    final now = DateTime.now();

    final recurring = RecurringExpense(
      id: id,
      card: _card,
      description: _descriptionController.text.trim(),
      amountUyu: uyu,
      amountUsd: usd,
      startDate: DateTime(_startDate.year, _startDate.month, 1),
      endDate: _endDate != null ? DateTime(_endDate!.year, _endDate!.month, 1) : null,
      nature: _nature,
      createdBy: widget.initialRecurring?.createdBy ?? 'user_demo',
      createdAt: widget.initialRecurring?.createdAt ?? now,
      isCanceled: widget.initialRecurring?.isCanceled ?? false,
    );

    repo.saveRecurring(householdId, recurring);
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

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.autorenew, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.initialRecurring == null ? 'Nuevo Recurrente' : 'Editar Recurrente',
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
              DropdownButtonFormField<String>(
                initialValue: household.creditCards.contains(_card) ? _card : (household.creditCards.isNotEmpty ? household.creditCards.first : 'VISA'),
                decoration: const InputDecoration(labelText: 'Tarjeta/Medio *', border: OutlineInputBorder()),
                items: household.creditCards.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (val) => setState(() => _card = val!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción *',
                  hintText: 'Ej: Netflix, Gimnasio',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese una descripción' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _amountUyuController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: r'Monto UYU ($)',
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
                        labelText: r'Monto USD (U$S)',
                        border: OutlineInputBorder(),
                        prefixText: r'U$S ',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RecurringNature>(
                initialValue: _nature,
                decoration: const InputDecoration(labelText: 'Tipo de Recurrente', border: OutlineInputBorder()),
                items: RecurringNature.values
                    .map((n) => DropdownMenuItem(value: n, child: Text(n.displayName)))
                    .toList(),
                onChanged: (val) => setState(() => _nature = val!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _startDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: 'Desde', border: OutlineInputBorder()),
                        child: Text('${_startDate.month}/${_startDate.year}'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _endDate ?? _startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _endDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Hasta (Opcional)',
                          border: const OutlineInputBorder(),
                          suffixIcon: _endDate != null
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16),
                                  onPressed: () => setState(() => _endDate = null),
                                )
                              : null,
                        ),
                        child: Text(_endDate != null ? '${_endDate!.month}/${_endDate!.year}' : 'Indefinido'),
                      ),
                    ),
                  ),
                ],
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
