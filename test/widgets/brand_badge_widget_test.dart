import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:financel/core/utils/brand_badge_utils.dart';
import 'package:financel/widgets/brand_badge_widget.dart';

void main() {
  group('BrandBadgeUtils Tests', () {
    test('resolves Itaú brand colors and label', () {
      final style = BrandBadgeUtils.getBrandStyle('Itaú VISA');
      expect(style.label, equals('IT'));
      expect(style.backgroundColor, equals(const Color(0xFFEC7000)));
    });

    test('resolves Santander brand colors and label', () {
      final style = BrandBadgeUtils.getBrandStyle('Santander Cr');
      expect(style.label, equals('SAN'));
      expect(style.backgroundColor, equals(const Color(0xFFEC0000)));
    });

    test('resolves BROU brand colors and label', () {
      final style = BrandBadgeUtils.getBrandStyle('BROU Recompensa');
      expect(style.label, equals('BROU'));
      expect(style.backgroundColor, equals(const Color(0xFF003B70)));
    });

    test('resolves OCA brand colors and label', () {
      final style = BrandBadgeUtils.getBrandStyle('OCA Card');
      expect(style.label, equals('OCA'));
      expect(style.backgroundColor, equals(const Color(0xFF00529C)));
    });

    test('resolves VISA brand colors and label', () {
      final style = BrandBadgeUtils.getBrandStyle('VISA Platinum');
      expect(style.label, equals('VISA'));
      expect(style.backgroundColor, equals(const Color(0xFF1A1F71)));
    });

    test('fallback to uppercase initials for unknown card', () {
      final style = BrandBadgeUtils.getBrandStyle('Mi Tarjeta Personal');
      expect(style.label, equals('MT'));
    });

    test('fallback for empty string', () {
      final style = BrandBadgeUtils.getBrandStyle('');
      expect(style.label, equals('—'));
    });
  });

  group('BrandBadgeWidget Widget Tests', () {
    testWidgets('renders brand badge label in widget tree', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BrandBadgeWidget(
              brandName: 'Itaú Credit',
              size: 40,
            ),
          ),
        ),
      );

      expect(find.text('IT'), findsOneWidget);
    });
  });
}
