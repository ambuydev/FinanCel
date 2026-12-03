import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/localization/localization_service.dart';
import '../../../widgets/household_selector_widget.dart';
import '../../../widgets/language_picker_widget.dart';
import '../domain/goal.dart';
import 'goals_controller.dart';
import 'goal_form_dialog.dart';
import 'goal_contribution_dialog.dart';
import '../../hogar/presentation/household_controller.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  IconData _resolveIcon(String iconKey) {
    switch (iconKey) {
      case 'flag':
        return Icons.flag;
      case 'flight':
        return Icons.flight;
      case 'directions_car':
        return Icons.directions_car;
      case 'home':
        return Icons.home;
      case 'shopping_bag':
        return Icons.shopping_bag;
      case 'star':
        return Icons.star;
      case 'savings':
      default:
        return Icons.savings;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(languageProvider); // Watch language changes
    final loc = LocalizationService();
    final goalsAsync = ref.watch(goalsStreamProvider);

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
      body: goalsAsync.when(
        data: (goals) {
          final activeGoals = goals.where((g) => !g.isCanceled).toList();

          if (activeGoals.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.savings_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(loc.text('sin_metas'), style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => GoalFormDialog.show(context),
                    child: const Icon(Icons.add),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: activeGoals.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final g = activeGoals[index];
              final isUsd = g.currency == 'USD';
              final target = isUsd ? g.targetAmountUsd : g.targetAmountUyu;
              final current = isUsd ? g.currentAmountUsd : g.currentAmountUyu;
              final progress = g.progressPercentage;

              return Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                            child: Icon(_resolveIcon(g.icon), color: Theme.of(context).colorScheme.onSecondaryContainer),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(g.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 20),
                            onPressed: () => GoalFormDialog.show(context, goal: g),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Progress Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: Colors.grey.shade300,
                          color: g.isCompleted ? Colors.green : Colors.indigo,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Metric Details
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Acumulado Actual:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text(
                                isUsd ? CurrencyFormatter.formatUsd(current) : CurrencyFormatter.formatUyu(current),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.green),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Objetivo Meta:', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              Text(
                                isUsd ? CurrencyFormatter.formatUsd(target) : CurrencyFormatter.formatUyu(target),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Action Button
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Aportar o Retirar Fondos'),
                          onPressed: () => GoalContributionDialog.show(context, g),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error al cargar metas: $err', style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.invalidate(goalsStreamProvider),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => GoalFormDialog.show(context),
        tooltip: 'Nueva Meta',
        child: const Icon(Icons.add),
      ),
    );
  }
}
