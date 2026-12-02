import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../domain/account.dart';
import 'accounts_controller.dart';
import '../../metas/domain/goal.dart';
import '../../metas/presentation/goals_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class TransferDialog extends ConsumerStatefulWidget {
  final Account sourceAccount;

  const TransferDialog({super.key, required this.sourceAccount});

  static Future<void> show(BuildContext context, Account sourceAccount) async {
    await showDialog(
      context: context,
      builder: (context) => TransferDialog(sourceAccount: sourceAccount),
    );
  }

  @override
  ConsumerState<TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends ConsumerState<TransferDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountUyuController = TextEditingController();
  final _amountUsdController = TextEditingController();

  String _destinationType = 'ACCOUNT'; // 'ACCOUNT' or 'GOAL'
  String? _selectedDestinationId;

  @override
  void dispose() {
    _amountUyuController.dispose();
    _amountUsdController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDestinationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, selecciona un destino.')),
      );
      return;
    }

    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(accountRepositoryProvider);

    if (_destinationType == 'ACCOUNT') {
      await repo.transferBetweenAccounts(
        householdId,
        sourceAccountId: widget.sourceAccount.id,
        destinationAccountId: _selectedDestinationId!,
        amountUyu: uyu,
        amountUsd: usd,
      );
    } else {
      await repo.transferToGoal(
        householdId,
        sourceAccountId: widget.sourceAccount.id,
        goalId: _selectedDestinationId!,
        amountUyu: uyu,
        amountUsd: usd,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Transferencia realizada con éxito!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final src = widget.sourceAccount;
    final accountsList = ref.watch(accountsStreamProvider).value ?? [];
    final goalsList = ref.watch(goalsStreamProvider).value ?? [];

    final availableAccounts = accountsList.where((a) => a.id != src.id && !a.isCanceled).toList();
    final availableGoals = goalsList.where((g) => !g.isCanceled).toList();

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.swap_horiz, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mover desde ${src.accountName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
              Text(
                'Disponible en cuenta: ${CurrencyFormatter.formatPair(src.amountUyu, src.amountUsd)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 13),
              ),
              const SizedBox(height: 16),
              const Text('¿A DÓNDE QUIERES MOVER EL DINERO?', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'ACCOUNT', label: Text('Otra Cuenta'), icon: Icon(Icons.account_balance, size: 16)),
                  ButtonSegment(value: 'GOAL', label: Text('Una Meta'), icon: Icon(Icons.flag, size: 16)),
                ],
                selected: {_destinationType},
                onSelectionChanged: (val) => setState(() {
                  _destinationType = val.first;
                  _selectedDestinationId = null;
                }),
              ),
              const SizedBox(height: 16),

              if (_destinationType == 'ACCOUNT') ...[
                if (availableAccounts.isEmpty)
                  const Text('No hay otras cuentas registradas disponibles.', style: TextStyle(color: Colors.orange))
                else
                  DropdownButtonFormField<String>(
                    value: _selectedDestinationId,
                    decoration: const InputDecoration(
                      labelText: 'Seleccionar Cuenta Destino *',
                      border: OutlineInputBorder(),
                    ),
                    items: availableAccounts.map((a) {
                      return DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.accountName} (${CurrencyFormatter.formatPair(a.amountUyu, a.amountUsd)})'),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedDestinationId = val),
                  ),
              ] else ...[
                if (availableGoals.isEmpty)
                  const Text('No hay metas de ahorro activas registradas.', style: TextStyle(color: Colors.orange))
                else
                  DropdownButtonFormField<String>(
                    value: _selectedDestinationId,
                    decoration: const InputDecoration(
                      labelText: 'Seleccionar Meta Destino *',
                      border: OutlineInputBorder(),
                    ),
                    items: availableGoals.map((g) {
                      return DropdownMenuItem(
                        value: g.id,
                        child: Text('${g.title} (${g.currency})'),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _selectedDestinationId = val),
                  ),
              ],

              const SizedBox(height: 16),
              if (src.currency == 'UYU' || src.currency == 'BIMONETARY') ...[
                TextFormField(
                  controller: _amountUyuController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto a Transferir en Pesos (\$) *',
                    border: OutlineInputBorder(),
                    hintText: '0.00',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return null;
                    final amt = double.tryParse(val.replaceAll(',', '.'));
                    if (amt != null && amt > src.amountUyu) {
                      return 'No puede superar el saldo en Pesos (${src.amountUyu})';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (src.currency == 'USD' || src.currency == 'BIMONETARY') ...[
                TextFormField(
                  controller: _amountUsdController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Monto a Transferir en Dólares (U\$S) *',
                    border: OutlineInputBorder(),
                    hintText: '0.00',
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return null;
                    final amt = double.tryParse(val.replaceAll(',', '.'));
                    if (amt != null && amt > src.amountUsd) {
                      return 'No puede superar el saldo en Dólares (${src.amountUsd})';
                    }
                    return null;
                  },
                ),
              ],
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
          onPressed: _submit,
          child: const Text('Transferir'),
        ),
      ],
    );
  }
}
