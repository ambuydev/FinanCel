import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:financel/features/planilla/presentation/planilla_screen.dart';
import 'package:financel/widgets/household_selector_widget.dart';

void main() {
  setUp(() async {
    await initializeDateFormatting('es_UY', null);
  });

  group('Pruebas de la Pantalla Planilla Responsiva y Funciones Puras', () {
    testWidgets('1. Renderizado en pantalla de Celular con layout espacioso completo', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PlanillaScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HouseholdSelectorWidget), findsOneWidget);
      expect(find.textContaining('Mes Elegido'), findsOneWidget);
      expect(find.text('Gastos Total'), findsOneWidget);
      expect(find.text('Ingresos Total'), findsOneWidget);
      expect(find.textContaining('Gastos por Categoría'), findsOneWidget);
      expect(find.text('Ingresos del Mes por Persona'), findsOneWidget);
      expect(find.textContaining('Mes Siguiente'), findsOneWidget);
    });

    testWidgets('2. Renderizado en pantalla de Tablet / Web en pantalla grande', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PlanillaScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(HouseholdSelectorWidget), findsOneWidget);
      expect(find.textContaining('Mes Elegido'), findsOneWidget);
      expect(find.textContaining('Mes Siguiente'), findsOneWidget);
    });
  });
}
