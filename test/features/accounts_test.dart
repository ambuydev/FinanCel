import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/cuentas/domain/account.dart';
import 'package:financel/features/cuentas/data/account_repository.dart';
import 'package:financel/features/metas/domain/goal.dart';
import 'package:financel/features/metas/data/goal_repository.dart';

void main() {
  group('Account Domain Tests', () {
    test('calculates integer cents correctly for bimonetary account', () {
      final account = Account(
        id: 'a1',
        accountName: 'Caja BROU',
        currency: 'BIMONETARY',
        amountUyu: 15420.50,
        amountUsd: 350.00,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(account.amountUyuCentavos, equals(1542050));
      expect(account.amountUsdCentavos, equals(35000));
    });
  });

  group('AccountRepository In-Memory Tests', () {
    late AccountRepository accountRepo;
    late GoalRepository goalRepo;

    setUp(() {
      goalRepo = GoalRepository();
      accountRepo = AccountRepository(goalRepository: goalRepo);
    });

    test('saves and streams accounts', () async {
      final account = Account(
        id: 'a1',
        accountName: 'Prex UYU',
        currency: 'UYU',
        amountUyu: 8500.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await accountRepo.saveAccount('hogar_123', account);

      final stream = accountRepo.streamAccounts('hogar_123');
      final list = await stream.first;

      expect(list.length, equals(1));
      expect(list.first.accountName, equals('Prex UYU'));
    });

    test('transfers between accounts correctly', () async {
      final srcAccount = Account(
        id: 'a1',
        accountName: 'BROU UYU',
        currency: 'UYU',
        amountUyu: 20000.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final dstAccount = Account(
        id: 'a2',
        accountName: 'Prex UYU',
        currency: 'UYU',
        amountUyu: 5000.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await accountRepo.saveAccount('hogar_123', srcAccount);
      await accountRepo.saveAccount('hogar_123', dstAccount);

      await accountRepo.transferBetweenAccounts(
        'hogar_123',
        sourceAccountId: 'a1',
        destinationAccountId: 'a2',
        amountUyu: 3000.0,
        amountUsd: 0.0,
      );

      final list = await accountRepo.streamAccounts('hogar_123').first;
      final src = list.firstWhere((a) => a.id == 'a1');
      final dst = list.firstWhere((a) => a.id == 'a2');

      expect(src.amountUyu, equals(17000.0));
      expect(dst.amountUyu, equals(8000.0));
    });

    test('transfers from account to goal correctly', () async {
      final srcAccount = Account(
        id: 'a1',
        accountName: 'Itaú USD',
        currency: 'USD',
        amountUsd: 1000.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final goal = Goal(
        id: 'g1',
        title: 'Fondo Viaje',
        currency: 'USD',
        targetAmountUsd: 3000.0,
        currentAmountUsd: 500.0,
        createdAt: DateTime.now(),
      );

      await accountRepo.saveAccount('hogar_123', srcAccount);
      await goalRepo.saveGoal('hogar_123', goal);

      await accountRepo.transferToGoal(
        'hogar_123',
        sourceAccountId: 'a1',
        goalId: 'g1',
        amountUyu: 0.0,
        amountUsd: 400.0,
      );

      final accounts = await accountRepo.streamAccounts('hogar_123').first;
      final goals = await goalRepo.streamGoals('hogar_123').first;

      expect(accounts.first.amountUsd, equals(600.0));
      expect(goals.first.currentAmountUsd, equals(900.0));
    });
  });
}
