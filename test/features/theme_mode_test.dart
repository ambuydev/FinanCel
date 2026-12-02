import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:financel/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeModeNotifier Tests', () {
    test('default theme mode is system', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      final mode = await container.read(themeModeProvider.future);
      expect(mode, equals(ThemeMode.system));
    });

    test('setting theme mode persists dark and light modes', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();

      await container.read(themeModeProvider.future);
      await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('theme_mode'), equals('dark'));

      await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.light);
      expect(prefs.getString('theme_mode'), equals('light'));
    });

    test('AppTheme returns valid ThemeData for light and dark', () {
      final light = AppTheme.lightTheme;
      final dark = AppTheme.darkTheme;

      expect(light.colorScheme.brightness, equals(Brightness.light));
      expect(dark.colorScheme.brightness, equals(Brightness.dark));
    });
  });
}
