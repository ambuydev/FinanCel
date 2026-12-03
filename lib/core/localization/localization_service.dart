import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../i18n/es.dart';
import '../../i18n/en.dart';
import '../../i18n/pt.dart';
import '../../i18n/zh.dart';
import '../../i18n/zh_hk.dart';
import '../../i18n/fr.dart';
import '../../i18n/hi.dart';
import '../../i18n/de.dart';
import '../../i18n/ja.dart';
import '../../i18n/ko.dart';
import '../../i18n/ru.dart';
import '../../i18n/it.dart';
import '../../i18n/ar.dart';
import '../../i18n/id.dart';

class LocalizationService {
  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  static const String _keyLanguage = 'app_language';
  String _currentLanguage = 'es';

  final Map<String, Map<String, String>> _translations = {
    'es': esTranslations,
    'en': enTranslations,
    'pt': ptTranslations,
    'zh': zhTranslations,
    'zh_HK': zhHkTranslations,
    'fr': frTranslations,
    'hi': hiTranslations,
    'de': deTranslations,
    'ja': jaTranslations,
    'ko': koTranslations,
    'ru': ruTranslations,
    'it': itTranslations,
    'ar': arTranslations,
    'id': idTranslations,
  };

  String get currentLanguage => _currentLanguage;

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentLanguage = prefs.getString(_keyLanguage) ?? 'es';
    } catch (_) {
      _currentLanguage = 'es';
    }
  }

  Future<void> changeLanguage(String code) async {
    if (_translations.containsKey(code)) {
      _currentLanguage = code;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyLanguage, code);
      } catch (_) {}
    }
  }

  String text(String key) {
    final langMap = _translations[_currentLanguage] ?? esTranslations;
    return langMap[key] ?? esTranslations[key] ?? key;
  }

  String get speechLocaleId {
    switch (_currentLanguage) {
      case 'en':
        return 'en_US';
      case 'pt':
        return 'pt_BR';
      case 'zh':
      case 'zh_HK':
        return 'zh_CN';
      case 'fr':
        return 'fr_FR';
      case 'hi':
        return 'hi_IN';
      case 'de':
        return 'de_DE';
      case 'ja':
        return 'ja_JP';
      case 'ko':
        return 'ko_KR';
      case 'ru':
        return 'ru_RU';
      case 'it':
        return 'it_IT';
      case 'ar':
        return 'ar_SA';
      case 'id':
        return 'id_ID';
      case 'es':
      default:
        return 'es_UY';
    }
  }
}

class LanguageNotifier extends AsyncNotifier<String> {
  final _service = LocalizationService();

  @override
  Future<String> build() async {
    await _service.init();
    return _service.currentLanguage;
  }

  Future<void> changeLanguage(String code) async {
    await _service.changeLanguage(code);
    state = AsyncValue.data(code);
  }
}

final languageProvider = AsyncNotifierProvider<LanguageNotifier, String>(LanguageNotifier.new);
