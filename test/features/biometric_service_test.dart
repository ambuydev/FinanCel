import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:financel/features/auth/data/biometric_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BiometricService Tests', () {
    test('default biometric enabled status is false', () async {
      SharedPreferences.setMockInitialValues({});
      final service = BiometricService();
      final enabled = await service.isBiometricEnabled();
      expect(enabled, isFalse);
    });

    test('setting biometric status persists value', () async {
      SharedPreferences.setMockInitialValues({});
      final service = BiometricService();

      await service.setBiometricEnabled(true);
      final enabledTrue = await service.isBiometricEnabled();
      expect(enabledTrue, isTrue);

      await service.setBiometricEnabled(false);
      final enabledFalse = await service.isBiometricEnabled();
      expect(enabledFalse, isFalse);
    });
  });
}
