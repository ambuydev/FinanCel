import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/metas/domain/goal.dart';
import 'package:financel/features/metas/data/goal_repository.dart';

void main() {
  group('Goal Domain Tests', () {
    test('calculates correct progress percentage for UYU goal', () {
      final goal = Goal(
        id: 'g1',
        title: 'Fondo de Emergencia',
        currency: 'UYU',
        targetAmountUyu: 100000.0,
        currentAmountUyu: 25000.0,
        createdAt: DateTime.now(),
      );

      expect(goal.targetAmountUyuCentavos, equals(10000000));
      expect(goal.currentAmountUyuCentavos, equals(2500000));
      expect(goal.progressPercentage, equals(0.25));
      expect(goal.isCompleted, isFalse);
    });

    test('calculates correct progress percentage for USD goal', () {
      final goal = Goal(
        id: 'g2',
        title: 'Vacaciones EE.UU.',
        currency: 'USD',
        targetAmountUsd: 2000.0,
        currentAmountUsd: 2000.0,
        createdAt: DateTime.now(),
      );

      expect(goal.targetAmountUsdCentavos, equals(200000));
      expect(goal.currentAmountUsdCentavos, equals(200000));
      expect(goal.progressPercentage, equals(1.0));
      expect(goal.isCompleted, isTrue);
    });
  });

  group('GoalRepository In-Memory Tests', () {
    late GoalRepository repository;

    setUp(() {
      repository = GoalRepository();
    });

    test('saves and streams goals', () async {
      final goal = Goal(
        id: 'g1',
        title: 'Fondo Auto',
        currency: 'UYU',
        targetAmountUyu: 500000.0,
        currentAmountUyu: 50000.0,
        createdAt: DateTime.now(),
      );

      await repository.saveGoal('hogar_123', goal);

      final stream = repository.streamGoals('hogar_123');
      final list = await stream.first;

      expect(list.length, equals(1));
      expect(list.first.title, equals('Fondo Auto'));
    });

    test('contributes and withdraws from goal', () async {
      final goal = Goal(
        id: 'g1',
        title: 'Reserva',
        currency: 'UYU',
        targetAmountUyu: 100000.0,
        currentAmountUyu: 10000.0,
        createdAt: DateTime.now(),
      );

      await repository.saveGoal('hogar_123', goal);

      // Contribute $5,000
      await repository.contributeToGoal('hogar_123', 'g1', deltaUyu: 5000.0, deltaUsd: 0.0);

      final stream1 = repository.streamGoals('hogar_123');
      final list1 = await stream1.first;
      expect(list1.first.currentAmountUyu, equals(15000.0));

      // Withdraw $2,000
      await repository.contributeToGoal('hogar_123', 'g1', deltaUyu: -2000.0, deltaUsd: 0.0);

      final stream2 = repository.streamGoals('hogar_123');
      final list2 = await stream2.first;
      expect(list2.first.currentAmountUyu, equals(13000.0));
    });

    test('cancels goal soft delete', () async {
      final goal = Goal(
        id: 'g1',
        title: 'Antigua Meta',
        createdAt: DateTime.now(),
      );

      await repository.saveGoal('hogar_123', goal);
      await repository.cancelGoal('hogar_123', 'g1');

      final stream = repository.streamGoals('hogar_123');
      final list = await stream.first;

      expect(list.first.isCanceled, isTrue);
    });
  });
}
