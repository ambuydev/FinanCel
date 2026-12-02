import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/account.dart';
import 'accounts_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class AccountFormDialog extends ConsumerStatefulWidget {
  final Account? account;

  const AccountFormDialog({super.key, this.account});

  static Future<void> show(BuildContext context, {Account? account}) async {
    await showDialog(
      context: context,
      builder: (context) => AccountFormDialog(account: account),
    );
  }

  @override
  ConsumerState<AccountFormDialog> createState() => _AccountFormDialogState();
}

class _AccountFormDialogState extends ConsumerState<AccountFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountUyuController = TextEditingController();
  final _amountUsdController = TextEditingController();

  String _currency = 'UYU'; // 'UYU', 'USD', 'BIMONETARY'
  String _accountType = 'BANK'; // 'BANK', 'CASH', 'WALLET', 'OTHER'
  String? _cardMedia;

  final List<String> _suggestedEntities = const [
    'BROU',
    'ITAÚ',
    'SANTANDER',
    'BBVA',
    'SCOTIABANK',
    'OCA',
    'PREX',
    'MIDINERO',
    'EFECTIVO',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.account != null) {
      final a = widget.account!;
      _nameController.text = a.accountName;
      _currency = a.currency;
      _accountType = a.accountType;
      _cardMedia = a.cardMedia;
      _amountUyuController.text = a.amountUyu > 0 ? a.amountUyu.toStringAsFixed(2) : '';
      _amountUsdController.text = a.amountUsd > 0 ? a.amountUsd.toStringAsFixed(2) : '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountUyuController.dispose();
    _amountUsdController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final uyu = double.tryParse(_amountUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final usd = double.tryParse(_amountUsdController.text.replaceAll(',', '.')) ?? 0.0;

    final isEdit = widget.account != null;
    final accountId = isEdit ? widget.account!.id : const Uuid().v4();

    final newAccount = Account(
      id: accountId,
      accountName: name,
      currency: _currency,
      accountType: _accountType,
      cardMedia: _cardMedia,
      amountUyu: (_currency == 'UYU' || _currency == 'BIMONETARY') ? uyu : 0.0,
      amountUsd: (_currency == 'USD' || _currency == 'BIMONETARY') ? usd : 0.0,
      createdAt: isEdit ? widget.account!.createdAt : DateTime.now(),
      updatedAt: DateTime.now(),
      createdBy: isEdit ? widget.account!.createdBy : 'miembro',
    );

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(accountRepositoryProvider);

    await repo.saveAccount(householdId, newAccount);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEdit ? 'Cuenta actualizada con éxito' : '¡Cuenta creada con éxito!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.account_balance, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.account != null ? 'Editar Cuenta' : 'Nueva Cuenta',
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
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la Cuenta (Ej: BROU) *',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese el nombre' : null,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _accountType,
                decoration: const InputDecoration(
                  labelText: 'Tipo de Cuenta',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'BANK', child: Text('Banco / Institución')),
                  DropdownMenuItem(value: 'CASH', child: Text('Efectivo / Caja')),
                  DropdownMenuItem(value: 'WALLET', child: Text('Billetera Electrónica')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Otro')),
                ],
                onChanged: (val) => setState(() => _accountType = val!),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _cardMedia,
                decoration: const InputDecoration(
                  labelText: 'Institución / Marca (Para Insignia)',
                  border: OutlineInputBorder(),
                  hintText: 'Seleccione o deje en blanco',
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Ninguna')),
                  ..._suggestedEntities.map((e) => DropdownMenuItem(value: e, child: Text(e))),
                ],
                onChanged: (val) => setState(() => _cardMedia = val),
              ),
              const SizedBox(height: 16),
              const Text('Moneda de la Cuenta:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'UYU', label: Text('UYU (\$)')),
                  ButtonSegment(value: 'USD', label: Text('USD (U\$S)')),
                  ButtonSegment(value: 'BIMONETARY', label: Text('Ambas')),
                ],
                selected: {_currency},
                onSelectionChanged: (val) => setState(() => _currency = val.first),
              ),
              const SizedBox(height: 16),
              if (_currency == 'UYU' || _currency == 'BIMONETARY') ...[
                TextFormField(
                  controller: _amountUyuController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Saldo Inicial en Pesos (\$) *',
                    border: OutlineInputBorder(),
                    hintText: '0.00',
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_currency == 'USD' || _currency == 'BIMONETARY') ...[
                TextFormField(
                  controller: _amountUsdController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Saldo Inicial en Dólares (U\$S) *',
                    border: OutlineInputBorder(),
                    hintText: '0.00',
                  ),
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
          onPressed: _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
