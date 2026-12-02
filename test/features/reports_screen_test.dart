import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:financel/features/reportes/presentation/reports_screen.dart';
import 'package:financel/widgets/household_selector_widget.dart';

void main() {
  group('Pruebas de la Pantalla Reportes y Caché de Métricas', () {
    testWidgets('1. Renderizado cuando no hay datos', (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HouseholdSelectorWidget), findsOneWidget);
      expect(find.textContaining('Resumen del Último Mes'), findsOneWidget);
    });

    testWidgets('2. Renderizado de la Pantalla Reportes con tarjetas de resumen y gráficos fl_chart', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: ReportsScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HouseholdSelectorWidget), findsOneWidget);
      expect(find.textContaining('Resumen del Último Mes'), findsOneWidget);
      expect(find.textContaining('Ingresos vs Gastos'), findsOneWidget);
      expect(find.textContaining('Saldo Mensual'), findsOneWidget);
      expect(find.textContaining('Gastos por Categoría'), findsOneWidget);
      expect(find.textContaining('Tarjetas por Mes'), findsOneWidget);
    });
  });
}
