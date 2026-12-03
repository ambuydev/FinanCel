import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/localization/localization_service.dart';

class LanguagePickerWidget extends ConsumerWidget {
  const LanguagePickerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langAsync = ref.watch(languageProvider);
    final currentLang = langAsync.value ?? 'es';
    final colorScheme = Theme.of(context).colorScheme;

    final languages = const [
      {'code': 'es', 'name': '🇪🇸 Español'},
      {'code': 'en', 'name': '🇺🇸 English'},
      {'code': 'pt', 'name': '🇧🇷 Português'},
      {'code': 'zh', 'name': '🇨🇳 中文 (简体)'},
      {'code': 'zh_HK', 'name': '🇭🇰 繁體中文'},
      {'code': 'fr', 'name': '🇫🇷 Français'},
      {'code': 'hi', 'name': '🇮🇳 हिन्दी'},
      {'code': 'de', 'name': '🇩🇪 Deutsch'},
      {'code': 'ja', 'name': '🇯🇵 日本語'},
      {'code': 'ko', 'name': '🇰🇷 한국어'},
      {'code': 'ru', 'name': '🇷🇺 Русский'},
      {'code': 'it', 'name': '🇮🇹 Italiano'},
      {'code': 'ar', 'name': '🇸🇦 العربية'},
      {'code': 'id', 'name': '🇮🇩 Bahasa Indonesia'},
    ];

    return PopupMenuButton<String>(
      icon: Icon(Icons.language, color: colorScheme.primary, size: 22),
      tooltip: LocalizationService().text('idioma'),
      offset: const Offset(0, 40),
      onSelected: (String code) async {
        await ref.read(languageProvider.notifier).changeLanguage(code);
      },
      itemBuilder: (BuildContext context) {
        return languages.map((lang) {
          final isSelected = currentLang == lang['code'];
          return PopupMenuItem<String>(
            value: lang['code']!,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  lang['name']!,
                  style: TextStyle(
                    color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check, color: colorScheme.primary, size: 16),
              ],
            ),
          );
        }).toList();
      },
    );
  }
}
