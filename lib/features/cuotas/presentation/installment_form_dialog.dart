import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/installment.dart';
import '../../hogar/domain/household.dart';
import '../../hogar/presentation/household_controller.dart';
import '../../planilla/presentation/planilla_controller.dart';

class InstallmentFormDialog extends ConsumerStatefulWidget {
  final Installment? initialInstallment;

  const InstallmentFormDialog({super.key, this.initialInstallment});

  static Future<void> show(BuildContext context, {Installment? installment}) {
    return showDialog(
      context: context,
      builder: (context) => InstallmentFormDialog(initialInstallment: installment),
    );
  }

  @override
  ConsumerState<InstallmentFormDialog> createState() => _InstallmentFormDialogState();
}

class _InstallmentFormDialogState extends ConsumerState<InstallmentFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late String _card;
  late TextEditingController _descriptionController;
  late TextEditingController _amountUyuController;
  late TextEditingController _amountUsdController;
  late DateTime _firstMonth;
  late int _totalInstallments;

  @override
  void initState() {
    super.initState();
    final inst = widget.initialInstallment;
    final selectedMonth = ref.read(selectedMonthProvider);

    _card = inst?.card ?? 'VISA';
    _descriptionController = TextEditingController(text: inst?.description ?? '');
    _amountUyuController = TextEditingController(text: inst != null && inst.amountUyu > 0 ? inst.amountUyu.toStringAsFixed(2) : '');
    _amountUsdController = TextEditingController(text: inst != null && inst.amountUsd > 0 ? inst.amountUsd.toStringAsFixed(2) : '');
    _firstMonth = inst?.firstInstallmentMonth ?? selectedMonth;
    _totalInstallments = inst?.totalInstallments ?? 12;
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
    final repo = ref.read(installmentRepositoryProvider);

    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final id = widget.initialInstallment?.id ?? const Uuid().v4();
    final now = DateTime.now();

    final installment = Installment(
      id: id,
      card: _card,
      description: _descriptionController.text.trim(),
      amountUyu: uyu,
      amountUsd: usd,
      firstInstallmentMonth: DateTime(_firstMonth.year, _firstMonth.month, 1),
      totalInstallments: _totalInstallments,
      createdBy: widget.initialInstallment?.createdBy ?? 'user_demo',
      createdAt: widget.initialInstallment?.createdAt ?? now,
      isCanceled: widget.initialInstallment?.isCanceled ?? false,
    );

    repo.saveInstallment(householdId, installment);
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
          const Icon(Icons.credit_card, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.initialInstallment == null ? 'Nueva Cuota' : 'Editar Cuota',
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
                decoration: const InputDecoration(labelText: 'Tarjeta de Crédito *', border: OutlineInputBorder()),
                items: household.creditCards.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (val) => setState(() => _card = val!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción *',
                  hintText: 'Ej: Electrodoméstico, Viaje',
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
                        labelText: r'Cuota UYU ($)',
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
                        labelText: r'Cuota USD (U$S)',
                        border: OutlineInputBorder(),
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
                    child: TextFormField(
                      initialValue: _totalInstallments.toString(),
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total Cuotas *',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => _totalInstallments = int.tryParse(val) ?? 12,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _firstMonth,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setState(() => _firstMonth = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: '1ª Cuota',
                          border: OutlineInputBorder(),
                        ),
                        child: Text('${_firstMonth.month}/${_firstMonth.year}'),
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
