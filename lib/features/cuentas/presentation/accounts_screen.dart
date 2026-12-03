import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/brand_badge_widget.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/account.dart';
import 'accounts_controller.dart';
import 'account_form_dialog.dart';
import 'transfer_dialog.dart';
import '../../hogar/presentation/household_controller.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider); // Watch language changes
    final loc = LocalizationService();
    final accountsAsync = ref.watch(accountsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const HouseholdSelectorWidget(),
        centerTitle: false,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: LanguagePickerWidget(),
          ),
        ],
      ),
      body: accountsAsync.when(
        data: (accounts) {
          final activeAccounts = accounts.where((a) => !a.isCanceled).toList();

          double totalUyu = 0.0;
          double totalUsd = 0.0;

          for (final a in activeAccounts) {
            if (a.includeInTotal) {
              totalUyu += a.amountUyu;
              totalUsd += a.amountUsd;
            }
          }

          if (activeAccounts.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.account_balance_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(loc.text('sin_cuentas'), style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => AccountFormDialog.show(context),
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Total Liquidity Card
                Card(
                  elevation: 3,
                  color: Colors.indigo.shade900,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet, color: Colors.white70, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              loc.text('liquidez_total'),
                              style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Pesos Uruguayos:', style: TextStyle(color: Colors.white60, fontSize: 11)),
                                Text(
                                  CurrencyFormatter.formatUyu(totalUyu),
                                  style: const TextStyle(color: Colors.tealAccent, fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            if (totalUsd > 0)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Dólares:', style: TextStyle(color: Colors.white60, fontSize: 11)),
                                  Text(
                                    CurrencyFormatter.formatUsd(totalUsd),
                                    style: const TextStyle(color: Colors.amberAccent, fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Accounts List Header
                Text(
                  'Cuentas y Saldos Actuales',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                ...activeAccounts.map((a) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: a.cardMedia != null
                          ? BrandBadgeWidget(brandName: a.cardMedia!, size: 40)
                          : CircleAvatar(
                              backgroundColor: Colors.indigo.shade100,
                              child: Icon(Icons.account_balance, color: Colors.indigo.shade900),
                            ),
                      title: Text(a.accountName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        '${a.accountType} • ${a.currency}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.formatPair(a.amountUyu, a.amountUsd),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.indigo),
                              ),
                            ],
                          ),
                          PopupMenuButton<String>(
                            onSelected: (val) {
                              if (val == 'transfer') {
                                TransferDialog.show(context, a);
                              } else if (val == 'edit') {
                                AccountFormDialog.show(context, account: a);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'transfer',
                                child: Row(
                                  children: [
                                    Icon(Icons.swap_horiz, size: 18),
                                    SizedBox(width: 8),
                                    Text('Transferir / Aportar'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 18),
                                    SizedBox(width: 8),
                                    Text('Editar Cuenta'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error al cargar cuentas: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(accountsStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => AccountFormDialog.show(context),
        tooltip: 'Nueva Cuenta',
        child: const Icon(Icons.add),
      ),
    );
  }
}
