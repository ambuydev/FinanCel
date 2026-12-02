import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/hogar/data/household_repository.dart';
import 'package:financel/features/auth/domain/app_user.dart';

void main() {
  group('Multi-Workspace / HouseholdRepository Tests', () {
    late HouseholdRepository repository;
    late AppUser user;

    setUp(() {
      repository = HouseholdRepository();
      user = const AppUser(
        uid: 'user_123',
        email: 'test@financel.app',
        displayName: 'Alejandro Test',
      );
    });

    test('creates household and generates 6-character invite code', () async {
      final household = await repository.createHouseholdForUser(user, householdName: 'Hogar Test');

      expect(household.name, equals('Hogar Test'));
      expect(household.creatorId, equals('user_123'));
      expect(household.memberIds, contains('user_123'));
      expect(household.inviteCode.length, equals(6));
    });

    test('ensures personal private workspace for user', () async {
      final personal = await repository.ensurePersonalHousehold(user);

      expect(personal.name, equals('Personal'));
      expect(personal.creatorId, equals('user_123'));
      expect(personal.memberIds, contains('user_123'));
    });

    test('allows user to join household via invite code', () async {
      final owner = const AppUser(uid: 'owner_999', email: 'owner@test.com', displayName: 'Duenio');
      final sharedHogar = await repository.createHouseholdForUser(owner, householdName: 'Familia');

      final joiner = const AppUser(uid: 'user_456', email: 'joiner@test.com', displayName: 'Miembro');
      final updatedHogar = await repository.joinHouseholdWithCode(sharedHogar.inviteCode, joiner);

      expect(updatedHogar.memberIds, contains('user_456'));
      expect(updatedHogar.members, contains('Miembro'));
    });
  });
}
