import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/household_repository.dart';
import '../domain/household.dart';
import '../domain/concept_catalog.dart';
import '../domain/household_member.dart';
import '../../auth/presentation/auth_controller.dart';

final householdRepositoryProvider = Provider<HouseholdRepository>((ref) {
  return HouseholdRepository();
});

class CurrentHouseholdIdNotifier extends Notifier<String> {
  @override
  String build() {
    final user = ref.watch(authStateProvider).value;
    if (user == null) return '';

    final households = ref.watch(userHouseholdsStreamProvider).value ?? [];
    if (households.isNotEmpty) {
      if (state.isEmpty || state == user.uid || !households.any((h) => h.id == state)) {
        return households.first.id;
      }
    }

    return state;
  }

  void setHouseholdId(String id) => state = id;
}

final currentHouseholdIdProvider = NotifierProvider<CurrentHouseholdIdNotifier, String>(CurrentHouseholdIdNotifier.new);

final userHouseholdsStreamProvider = StreamProvider<List<Household>>((ref) {
  final repo = ref.watch(householdRepositoryProvider);
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return repo.streamUserHouseholds(user.uid);
});

final householdStreamProvider = StreamProvider<Household>((ref) {
  final repo = ref.watch(householdRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(Household(id: '', name: 'Mi Hogar', creatorId: '', createdAt: DateTime.now()));
  return repo.streamHousehold(householdId);
});

final conceptsStreamProvider = StreamProvider<List<ConceptCatalog>>((ref) {
  final repo = ref.watch(householdRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamConcepts(householdId);
});

final membersStreamProvider = StreamProvider<List<HouseholdMember>>((ref) {
  final repo = ref.watch(householdRepositoryProvider);
  final householdId = ref.watch(currentHouseholdIdProvider);
  if (householdId.isEmpty) return Stream.value(const []);
  return repo.streamMembers(householdId);
});
