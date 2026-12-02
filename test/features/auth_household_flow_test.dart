import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/auth/domain/app_user.dart';
import 'package:financel/features/auth/data/auth_repository.dart';
import 'package:financel/features/hogar/data/household_repository.dart';

void main() {
  group('Pruebas de Autenticación, Creación de Hogar e Invitación por Código', () {
    late AuthRepository authRepo;
    late HouseholdRepository hogRepo;

    setUp(() {
      authRepo = AuthRepository();
      hogRepo = HouseholdRepository();
    });

    test('1. Registro de usuario e inicio de sesión con email y contraseña', () async {
      final newUser = await authRepo.signUpWithEmailAndPassword(
        email: 'padre@familia.com',
        password: 'password123',
        displayName: 'Juan Pérez',
      );

      expect(newUser.email, 'padre@familia.com');
      expect(newUser.displayName, 'Juan Pérez');

      final signedInUser = await authRepo.signInWithEmailAndPassword(
        email: 'padre@familia.com',
        password: 'password123',
      );

      expect(signedInUser.email, 'padre@familia.com');
    });

    test('2. Creación automática del hogar al registrarse con código de invitación y catálogos iniciales', () async {
      const user = AppUser(
        uid: 'user_padre_101',
        email: 'padre@familia.com',
        displayName: 'Juan Pérez',
      );

      final household = await hogRepo.createHouseholdForUser(
        user,
        householdName: 'Hogar Pérez',
      );

      expect(household.name, 'Hogar Pérez');
      expect(household.creatorId, 'user_padre_101');
      expect(household.memberIds, contains('user_padre_101'));

      // Verify 6-character invitation code
      expect(household.inviteCode.length, 6);

      // Verify initial card catalog is empty
      expect(household.creditCards, isEmpty);
    });

    test('3. Invitación y unión de un segundo miembro mediante código de invitación', () async {
      const creator = AppUser(
        uid: 'user_creador_1',
        email: 'creador@familia.com',
        displayName: 'Carlos',
      );

      final createdHousehold = await hogRepo.createHouseholdForUser(
        creator,
        householdName: 'Hogar Familia',
      );

      final code = createdHousehold.inviteCode;
      expect(code.length, 6);

      const secondMember = AppUser(
        uid: 'user_segundo_2',
        email: 'segundo@familia.com',
        displayName: 'María',
      );

      final joinedHousehold = await hogRepo.joinHouseholdWithCode(code, secondMember);

      expect(joinedHousehold.memberIds, contains('user_segundo_2'));
      expect(joinedHousehold.members, contains('María'));
    });
  });
}
