import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class GoalContributionDialog extends ConsumerStatefulWidget {
  final Goal goal;

  const GoalContributionDialog({super.key, required this.goal});

  static Future<void> show(BuildContext context, Goal goal) async {
    await showDialog(
      context: context,
      builder: (context) => GoalContributionDialog(goal: goal),
    );
  }

  @override
  ConsumerState<GoalContributionDialog> createState() => _GoalContributionDialogState();
}

class _GoalContributionDialogState extends ConsumerState<GoalContributionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _isContribution = true; // true = Aportar, false = Retirar

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', '.')) ?? 0.0;
    final signedAmount = _isContribution ? amount : -amount;

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(goalRepositoryProvider);

    await repo.contributeToGoal(
      householdId,
      widget.goal.id,
      deltaUyu: widget.goal.currency == 'UYU' ? signedAmount : 0.0,
      deltaUsd: widget.goal.currency == 'USD' ? signedAmount : 0.0,
    );

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isContribution
              ? '¡Aporte registrado con éxito en "${widget.goal.title}"!'
              : 'Retiro registrado en "${widget.goal.title}".'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.goal.currency == 'USD' ? 'U\$S' : '\$';
    final currentAmount = widget.goal.currency == 'USD' ? widget.goal.currentAmountUsd : widget.goal.currentAmountUyu;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.savings, color: Colors.teal),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Aportar o Retirar: ${widget.goal.title}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Acumulado Actual: ${widget.goal.currency == 'USD' ? CurrencyFormatter.formatUsd(currentAmount) : CurrencyFormatter.formatUyu(currentAmount)}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Aportar (+)'), icon: Icon(Icons.add_circle_outline)),
                ButtonSegment(value: false, label: Text('Retirar (-)'), icon: Icon(Icons.remove_circle_outline)),
              ],
              selected: {_isContribution},
              onSelectionChanged: (val) => setState(() => _isContribution = val.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Monto en $symbol *',
                border: const OutlineInputBorder(),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) return 'Ingrese un monto';
                final num = double.tryParse(val.replaceAll(',', '.'));
                if (num == null || num <= 0) return 'Ingrese un monto válido mayor a 0';
                if (!_isContribution && num > currentAmount) {
                  return 'El retiro no puede superar el saldo acumulado';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: _isContribution ? Colors.teal : Colors.deepOrange,
            foregroundColor: Colors.white,
          ),
          child: Text(_isContribution ? 'Registrar Aporte' : 'Registrar Retiro'),
        ),
      ],
    );
  }
}
