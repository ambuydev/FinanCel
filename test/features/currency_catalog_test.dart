import 'package:flutter_test/flutter_test.dart';
import 'package:financel/core/constants/currency_catalog.dart';
import 'package:financel/features/hogar/domain/household.dart';

void main() {
  group('CurrencyCatalog and Dynamic Currency Tests', () {
    test('CurrencyCatalog contains global supported currencies', () {
      expect(CurrencyCatalog.supportedCurrencies, isNotEmpty);
      final uyu = CurrencyCatalog.findByCode('UYU');
      expect(uyu.symbol, equals(r'$'));
      expect(uyu.name, contains('Peso Uruguayo'));

      final eur = CurrencyCatalog.findByCode('EUR');
      expect(eur.symbol, equals(r'€'));
      expect(eur.name, contains('Euro'));

      final brl = CurrencyCatalog.findByCode('BRL');
      expect(brl.symbol, equals(r'R$'));
    });

    test('Household manages dynamic currencies correctly', () {
      final now = DateTime.now();
      final household = Household(
        id: 'h_123',
        name: 'Casa Europa',
        creatorId: 'user_1',
        primaryCurrency: 'EUR',
        primaryCurrencySymbol: r'€',
        secondaryCurrency: 'USD',
        secondaryCurrencySymbol: r'U$S',
        createdAt: now,
      );

      expect(household.primaryCurrency, equals('EUR'));
      expect(household.primaryCurrencySymbol, equals(r'€'));
      expect(household.isDualCurrency, isTrue);
      expect(household.hasCurrenciesConfigured, isTrue);
    });

    test('Household single currency mode', () {
      final now = DateTime.now();
      final household = Household(
        id: 'h_456',
        name: 'Personal Brasil',
        creatorId: 'user_2',
        primaryCurrency: 'BRL',
        primaryCurrencySymbol: r'R$',
        secondaryCurrency: null,
        secondaryCurrencySymbol: null,
        createdAt: now,
      );

      expect(household.primaryCurrency, equals('BRL'));
      expect(household.isDualCurrency, isFalse);
    });
  });
}
