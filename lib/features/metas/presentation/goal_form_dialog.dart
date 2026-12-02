import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class GoalFormDialog extends ConsumerStatefulWidget {
  final Goal? goal;

  const GoalFormDialog({super.key, this.goal});

  static Future<void> show(BuildContext context, {Goal? goal}) async {
    await showDialog(
      context: context,
      builder: (context) => GoalFormDialog(goal: goal),
    );
  }

  @override
  ConsumerState<GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends ConsumerState<GoalFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetUyuController = TextEditingController();
  final _targetUsdController = TextEditingController();

  String _currency = 'UYU'; // 'UYU' or 'USD'

  @override
  void initState() {
    super.initState();
    if (widget.goal != null) {
      final g = widget.goal!;
      _titleController.text = g.title;
      _currency = g.currency;
      _targetUyuController.text = g.targetAmountUyu > 0 ? g.targetAmountUyu.toStringAsFixed(2) : '';
      _targetUsdController.text = g.targetAmountUsd > 0 ? g.targetAmountUsd.toStringAsFixed(2) : '';
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetUyuController.dispose();
    _targetUsdController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final targetUyu = double.tryParse(_targetUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final targetUsd = double.tryParse(_targetUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final isEdit = widget.goal != null;
    final goalId = isEdit ? widget.goal!.id : const Uuid().v4();

    final newGoal = Goal(
      id: goalId,
      title: title,
      targetAmountUyu: _currency == 'UYU' ? targetUyu : 0.0,
      targetAmountUsd: _currency == 'USD' ? targetUsd : 0.0,
      currentAmountUyu: isEdit ? widget.goal!.currentAmountUyu : 0.0,
      currentAmountUsd: isEdit ? widget.goal!.currentAmountUsd : 0.0,
      currency: _currency,
      createdAt: isEdit ? widget.goal!.createdAt : DateTime.now(),
      createdBy: isEdit ? widget.goal!.createdBy : 'miembro',
    );

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(goalRepositoryProvider);

    await repo.saveGoal(householdId, newGoal);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEdit ? 'Meta actualizada con éxito' : '¡Meta creada con éxito!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.flag, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.goal != null ? 'Editar Meta' : 'Nueva Meta',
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Título de la Meta (Ej: Vacaciones 2026) *',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese un título' : null,
              ),
              const SizedBox(height: 16),
              const Text('Moneda de la Meta:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'UYU', label: Text('Pesos (\$)')),
                  ButtonSegment(value: 'USD', label: Text('Dólares (U\$S)')),
                ],
                selected: {_currency},
                onSelectionChanged: (val) => setState(() => _currency = val.first),
              ),
              const SizedBox(height: 16),
              if (_currency == 'UYU')
                TextFormField(
                  controller: _targetUyuController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto Objetivo en Pesos (\$) *',
                    border: OutlineInputBorder(),
                    prefixText: r'$ ',
                  ),
                )
              else
                TextFormField(
                  controller: _targetUsdController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto Objetivo en Dólares (U\$S) *',
                    border: OutlineInputBorder(),
                    prefixText: r'U$S ',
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
