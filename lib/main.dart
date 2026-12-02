import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:quick_actions/quick_actions.dart';
import 'firebase_options.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Spanish date symbol formatting for Uruguay locale (es_UY)
  await initializeDateFormatting('es_UY', null);

  // Initialize Firebase with generated DefaultFirebaseOptions
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization note: $e');
  }

  // Setup Quick Actions for Android and iOS devices
  if (!kIsWeb) {
    _setupQuickActions();
  }

  runApp(
    const ProviderScope(
      child: FinanCelApp(),
    ),
  );
}

void _setupQuickActions() {
  const quickActions = QuickActions();
  quickActions.setShortcutItems(<ShortcutItem>[
    const ShortcutItem(
      type: 'action_new_movement',
      localizedTitle: 'Nuevo Movimiento',
      icon: 'shortcut_simple',
    ),
    const ShortcutItem(
      type: 'action_new_installment',
      localizedTitle: 'Nueva Cuota',
      icon: 'shortcut_card',
    ),
  ]);

  quickActions.initialize((String type) {
    debugPrint('Quick action triggered: $type');
  });
}
