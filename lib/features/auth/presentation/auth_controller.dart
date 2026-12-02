import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../data/biometric_service.dart';
import '../domain/app_user.dart';
import '../../hogar/presentation/household_controller.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final authStateProvider = StreamProvider<AppUser?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

final biometricServiceProvider = Provider<BiometricService>((ref) {
  return BiometricService();
});

class BiometricEnabledNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final service = ref.watch(biometricServiceProvider);
    return await service.isBiometricEnabled();
  }

  Future<bool> toggleBiometric(bool enabled) async {
    final service = ref.read(biometricServiceProvider);
    if (enabled) {
      final authenticated = await service.authenticate(
        localizedReason: 'Confirme su biometría para activar la protección.',
      );
      if (!authenticated) return false;
    }
    await service.setBiometricEnabled(enabled);
    state = AsyncValue.data(enabled);
    return true;
  }
}

final biometricEnabledProvider = AsyncNotifierProvider<BiometricEnabledNotifier, bool>(BiometricEnabledNotifier.new);

class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
    required String householdName,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.signUpWithEmailAndPassword(
        email: email,
        password: password,
        displayName: displayName,
      );

      final hogRepo = ref.read(householdRepositoryProvider);
      final list = await hogRepo.ensureDefaultWorkspacesForUser(
        user,
        defaultSharedHouseholdName: householdName,
      );

      if (list.isNotEmpty) {
        ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(list.first.id);
      }
    });
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      final user = await authRepo.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final hogRepo = ref.read(householdRepositoryProvider);
      final list = await hogRepo.ensureDefaultWorkspacesForUser(user);
      if (list.isNotEmpty) {
        ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(list.first.id);
      }
    });
  }

  Future<AppUser?> signInWithGoogle() async {
    state = const AsyncValue.loading();
    AppUser? googleUser;
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      googleUser = await authRepo.signInWithGoogle();

      if (googleUser != null) {
        final hogRepo = ref.read(householdRepositoryProvider);
        final list = await hogRepo.ensureDefaultWorkspacesForUser(googleUser!);
        if (list.isNotEmpty) {
          ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(list.first.id);
        }
      }
    });
    return googleUser;
  }

  Future<void> signInAnonymously() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      final demoUser = await authRepo.signInAnonymously();

      final hogRepo = ref.read(householdRepositoryProvider);
      final list = await hogRepo.ensureDefaultWorkspacesForUser(
        demoUser,
        defaultSharedHouseholdName: 'Hogar Demo',
      );

      if (list.isNotEmpty) {
        ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(list.first.id);
      }
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.sendPasswordResetEmail(email);
    });
  }

  Future<void> createHouseholdForUserWithCustomName({
    required AppUser user,
    required String householdName,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final hogRepo = ref.read(householdRepositoryProvider);
      final household = await hogRepo.createHouseholdForUser(
        user,
        householdName: householdName,
      );

      ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(household.id);
    });
  }

  Future<void> joinHousehold(String inviteCode) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final user = ref.read(authStateProvider).value;
      if (user == null) {
        throw Exception('Debe iniciar sesión para unirse a un hogar.');
      }

      final hogRepo = ref.read(householdRepositoryProvider);
      final household = await hogRepo.joinHouseholdWithCode(inviteCode, user);

      ref.read(currentHouseholdIdProvider.notifier).setHouseholdId(household.id);
    });
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.signOut();
    });
  }
}

final authControllerProvider = NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);
