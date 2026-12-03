import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:financel/core/localization/localization_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalizationService Tests', () {
    test('resolves text in default Spanish language', () async {
      SharedPreferences.setMockInitialValues({});
      final service = LocalizationService();
      await service.init();

      expect(service.currentLanguage, equals('es'));
      expect(service.text('planilla'), equals('Planilla'));
      expect(service.text('saldo'), contains('Saldo'));
      expect(service.speechLocaleId, equals('es_UY'));
    });

    test('changes language to English and updates speech locale', () async {
      SharedPreferences.setMockInitialValues({});
      final service = LocalizationService();
      await service.changeLanguage('en');

      expect(service.currentLanguage, equals('en'));
      expect(service.text('planilla'), equals('Spreadsheet'));
      expect(service.text('saldo'), contains('Balance'));
      expect(service.speechLocaleId, equals('en_US'));
    });

    test('changes language to Portuguese and updates speech locale', () async {
      SharedPreferences.setMockInitialValues({});
      final service = LocalizationService();
      await service.changeLanguage('pt');

      expect(service.currentLanguage, equals('pt'));
      expect(service.text('planilla'), equals('Planilha'));
      expect(service.text('saldo'), contains('Saldo'));
      expect(service.speechLocaleId, equals('pt_BR'));
    });
  });
}
