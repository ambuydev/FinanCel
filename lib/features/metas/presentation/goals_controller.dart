import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/goal_repository.dart';
import '../domain/goal.dart';
import '../../hogar/presentation/household_controller.dart';

final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  return GoalRepository();
});

final goalsStreamProvider = StreamProvider<List<Goal>>((ref) {
  final repo = ref.watch(goalRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  return repo.streamGoals(householdId);
});
