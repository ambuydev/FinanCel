import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/account_repository.dart';
import '../domain/account.dart';
import '../../metas/presentation/goals_controller.dart';
import '../../hogar/presentation/household_controller.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final goalRepo = ref.watch(goalRepositoryProvider);
  return AccountRepository(goalRepository: goalRepo);
});

final accountsStreamProvider = StreamProvider<List<Account>>((ref) {
  final repo = ref.watch(accountRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  return repo.streamAccounts(householdId);
});
