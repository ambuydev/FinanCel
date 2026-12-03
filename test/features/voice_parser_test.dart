import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/ai_assistant/data/voice_parser_service.dart';
import 'package:financel/features/hogar/domain/concept_catalog.dart';
import 'package:financel/features/proyectos/domain/project.dart';

void main() {
  group('VoiceParserService Tests', () {
    test('parses expense transaction from spoken text assigning primary currency by default', () {
      const rawText = 'Gasté 1800 en combustible';
      final result = VoiceParserService.parseText(rawText, primaryCurrency: 'EUR', secondaryCurrency: 'USD');

      expect(result.type, equals(MovementType.expense));
      expect(result.amountUyu, equals(1800.0));
      expect(result.amountUsd, equals(0.0));
      expect(result.concept, contains('Combustible'));
    });

    test('parses formatted thousands from speech recognizer (123.000 -> 123000)', () {
      const rawText = 'Ingreso de 123.000 pesos en supermercado';
      final result = VoiceParserService.parseText(rawText);

      expect(result.type, equals(MovementType.income));
      expect(result.amountUyu, equals(123000.0));
      expect(result.concept, contains('Supermercado'));
    });

    test('parses secondary currency when explicitly spoken in text', () {
      const rawText = 'Cobré 500 dólares de seña';
      final result = VoiceParserService.parseText(rawText, primaryCurrency: 'EUR', secondaryCurrency: 'USD');

      expect(result.type, equals(MovementType.income));
      expect(result.amountUsd, equals(500.0));
      expect(result.amountUyu, equals(0.0));
      expect(result.concept, contains('Seña'));
    });

    test('detects project ID when spoken text mentions project name', () {
      final now = DateTime.now();
      final projects = [
        Project(id: 'proj_inv', name: 'Invernadero A', createdAt: now, updatedAt: now),
      ];

      const rawText = 'Gasté 2500 en tubos para el Invernadero A';
      final result = VoiceParserService.parseText(rawText, availableProjects: projects);

      expect(result.projectId, equals('proj_inv'));
      expect(result.category, equals('Proyecto'));
      expect(result.amountUyu, equals(2500.0));
    });
  });
}
