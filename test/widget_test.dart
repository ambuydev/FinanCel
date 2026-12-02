import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:financel/app.dart';

void main() {
  testWidgets('FinanCel app renders AuthScreen smoke test when unauthenticated', (WidgetTester tester) async {
    await initializeDateFormatting('es_UY', null);

    await tester.pumpWidget(
      const ProviderScope(
        child: FinanCelApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify AuthScreen components: title and tabs
    expect(find.text('FinanCel - Autenticación'), findsOneWidget);
    expect(find.text('Iniciar Sesión'), findsWidgets);
    expect(find.text('Registrarse'), findsOneWidget);
  });
}
