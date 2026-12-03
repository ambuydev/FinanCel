import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../hogar/domain/concept_catalog.dart';
import '../../proyectos/domain/project.dart';

class ParsedVoiceTransaction {
  final MovementType type;
  final String concept;
  final double amountUyu;
  final double amountUsd;
  final String category;
  final String? projectId;
  final String rawText;

  const ParsedVoiceTransaction({
    required this.type,
    required this.concept,
    this.amountUyu = 0.0,
    this.amountUsd = 0.0,
    this.category = 'Sin categoría',
    this.projectId,
    required this.rawText,
  });
}

class VoiceParserService {
  final SpeechToText _speechToText = SpeechToText();
  bool _isInitialized = false;

  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speechToText.initialize(
        onError: (err) => debugPrint('SpeechToText Error: $err'),
        onStatus: (status) => debugPrint('SpeechToText Status: $status'),
      );
      return _isInitialized;
    } catch (e) {
      debugPrint('Error initializing SpeechToText: $e');
      return false;
    }
  }

  Future<void> startListening({
    required Function(String text) onResult,
    required Function() onDone,
    String localeId = 'es_UY',
  }) async {
    final available = await initialize();
    if (!available) {
      onDone();
      return;
    }

    await _speechToText.listen(
      onResult: (result) {
        onResult(result.recognizedWords);
        if (result.finalResult) {
          onDone();
        }
      },
      localeId: localeId,
      cancelOnError: true,
    );
  }

  Future<void> stopListening() async {
    if (_speechToText.isListening) {
      await _speechToText.stop();
    }
  }

  bool get isListening => _speechToText.isListening;

  /// Parse text input into a structured financial transaction model
  static ParsedVoiceTransaction parseText(
    String rawText, {
    List<Project> availableProjects = const [],
    String primaryCurrency = 'UYU',
    String? secondaryCurrency = 'USD',
  }) {
    final cleanText = rawText.trim();
    final lower = cleanText.toLowerCase();

    // 1. Detect Movement Type
    MovementType type = MovementType.expense;
    if (lower.contains('cobré') ||
        lower.contains('cobre') ||
        lower.contains('ingreso') ||
        lower.contains('recibí') ||
        lower.contains('recibi') ||
        lower.contains('gané') ||
        lower.contains('gane') ||
        lower.contains('seña') ||
        lower.contains('senia') ||
        lower.contains('received') ||
        lower.contains('income') ||
        lower.contains('earned')) {
      type = MovementType.income;
    }

    // 2. Detect Amounts based on Primary vs Secondary Currency
    double primaryAmount = 0.0;
    double secondaryAmount = 0.0;

    bool isSecondary = false;
    if (secondaryCurrency != null && secondaryCurrency.isNotEmpty) {
      final secLower = secondaryCurrency.toLowerCase();
      if (secLower == 'usd' && (lower.contains('dólar') || lower.contains('dolar') || lower.contains('dólares') || lower.contains('dolares') || lower.contains('usd') || lower.contains('dollar'))) {
        isSecondary = true;
      } else if (secLower == 'eur' && (lower.contains('euro') || lower.contains('euros') || lower.contains('eur'))) {
        isSecondary = true;
      } else if (secLower == 'brl' && (lower.contains('real') || lower.contains('reales') || lower.contains('brl'))) {
        isSecondary = true;
      } else if (secLower.isNotEmpty && lower.contains(secLower)) {
        isSecondary = true;
      }
    }

    // Pre-normalize text to handle formatted thousands from Android speech recognizer (e.g., "123.000", "123,000", "1.500.000")
    String normalizedNumText = lower;
    normalizedNumText = normalizedNumText.replaceAllMapped(
      RegExp(r'(\d{1,3})[\.,](\d{3})(?!\d)'),
      (m) => '${m.group(1)}${m.group(2)}',
    );

    // Extract numbers and multipliers (e.g., "123 mil", "1.5 mil", "2 millones", "123000")
    final numberMultiplierRegex = RegExp(r'(\d+(?:[\.,]\d+)?)\s*(mil|k|millón|millon|millones)?', caseSensitive: false);
    final match = numberMultiplierRegex.firstMatch(normalizedNumText);

    if (match != null) {
      double baseNum = double.tryParse(match.group(1)!.replaceAll(',', '.')) ?? 0.0;
      final multiplierStr = match.group(2)?.toLowerCase() ?? '';

      if (multiplierStr == 'mil' || multiplierStr == 'k') {
        baseNum *= 1000;
      } else if (multiplierStr.contains('millon') || multiplierStr.contains('millón')) {
        baseNum *= 1000000;
      }

      if (isSecondary) {
        secondaryAmount = baseNum;
      } else {
        primaryAmount = baseNum;
      }
    }

    // 3. Detect Project ID
    String? matchedProjectId;
    for (final p in availableProjects) {
      if (lower.contains(p.name.toLowerCase()) || (p.clientName.isNotEmpty && lower.contains(p.clientName.toLowerCase()))) {
        matchedProjectId = p.id;
        break;
      }
    }

    // 4. Extract Concept (clean stopwords and currency symbols)
    String concept = cleanText;
    final stopwords = ['gasto', 'gasté', 'gaste', 'cobré', 'cobre', 'ingreso', 'pesos', 'dólares', 'dolares', 'euros', 'reales', 'usd', 'eur', 'brl', 'uyu', 'mil', 'millón', 'millon', 'millones', 'en', 'para', 'el', 'la', 'de', 'un', 'una', 'proyecto', 'obra', 'spent', 'received', 'earned', 'dollars'];
    for (final word in stopwords) {
      concept = concept.replaceAll(RegExp('(?:^|\\s+)${RegExp.escape(word)}(?:\\s+|\$)', caseSensitive: false), ' ');
    }
    concept = concept.replaceAll(RegExp(r'[\$\€\£\₲]'), '').replaceAll(RegExp(r'\d+([\.,]\d+)?'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

    if (concept.isEmpty) {
      concept = type == MovementType.income ? 'Ingreso por Voz' : 'Gasto por Voz';
    } else {
      concept = concept[0].toUpperCase() + concept.substring(1);
    }

    return ParsedVoiceTransaction(
      type: type,
      concept: concept,
      amountUyu: primaryAmount,
      amountUsd: secondaryAmount,
      category: matchedProjectId != null ? 'Proyecto' : 'Sin categoría',
      projectId: matchedProjectId,
      rawText: rawText,
    );
  }
}
