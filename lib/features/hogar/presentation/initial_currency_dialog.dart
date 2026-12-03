import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/currency_catalog.dart';
import '../domain/household.dart';
import 'household_controller.dart';

class InitialCurrencyDialog extends ConsumerStatefulWidget {
  final Household household;

  const InitialCurrencyDialog({super.key, required this.household});

  static Future<void> show(BuildContext context, Household household) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => InitialCurrencyDialog(household: household),
    );
  }

  @override
  ConsumerState<InitialCurrencyDialog> createState() => _InitialCurrencyDialogState();
}

class _InitialCurrencyDialogState extends ConsumerState<InitialCurrencyDialog> {
  late String _primaryCode;
  bool _enableSecondary = true;
  late String _secondaryCode;

  @override
  void initState() {
    super.initState();
    _primaryCode = widget.household.primaryCurrency.isNotEmpty ? widget.household.primaryCurrency : 'UYU';
    _enableSecondary = widget.household.isDualCurrency;
    _secondaryCode = widget.household.secondaryCurrency ?? 'USD';
  }

  void _save() async {
    final primary = CurrencyCatalog.findByCode(_primaryCode);
    final secondary = _enableSecondary ? CurrencyCatalog.findByCode(_secondaryCode) : null;

    final updated = widget.household.copyWith(
      primaryCurrency: primary.code,
      primaryCurrencySymbol: primary.symbol,
      secondaryCurrency: secondary?.code,
      secondaryCurrencySymbol: secondary?.symbol,
    );

    await ref.read(householdRepositoryProvider).saveHousehold(updated);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Monedas configuradas: ${primary.code}${secondary != null ? " / ${secondary.code}" : ""}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(Icons.language, color: colorScheme.onPrimaryContainer, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Configuración Inicial de Monedas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selecciona las divisas que utilizarás para registrar tus movimientos, cuentas y presupuestos en este espacio:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            const Text('📌 Moneda Principal *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _primaryCode,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: CurrencyCatalog.supportedCurrencies
                  .map((c) => DropdownMenuItem(value: c.code, child: Text(c.name)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _primaryCode = val);
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('¿Usarás una Segunda Moneda?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              subtitle: const Text('Útil para esquemas bimonetarios (ej: UYU y USD, EUR y USD)'),
              value: _enableSecondary,
              onChanged: (val) => setState(() => _enableSecondary = val),
            ),
            if (_enableSecondary) ...[
              const SizedBox(height: 8),
              const Text('🔄 Moneda Secundaria *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _secondaryCode,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: CurrencyCatalog.supportedCurrencies
                    .where((c) => c.code != _primaryCode)
                    .map((c) => DropdownMenuItem(value: c.code, child: Text(c.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _secondaryCode = val);
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: _save,
          child: const Text('Guardar y Comenzar', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
