import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LimitReachedDialog', () {
    testWidgets('debe mostrar título con nombre del recurso', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showLimitReachedDialog(
                context,
                resourceName: 'cotización',
                resourceNamePlural: 'cotizaciones',
                limit: 5,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.text('Límite alcanzado'), findsOneWidget);
      expect(find.textContaining('Alcanzaste el límite de 5 cotizaciones'), findsOneWidget);
    });

    testWidgets('debe tener botón "Suscríbete a Pro"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showLimitReachedDialog(
                context,
                resourceName: 'cliente',
                resourceNamePlural: 'clientes',
                limit: 10,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.text('Suscríbete a Pro'), findsOneWidget);
      expect(find.text('Ahora no'), findsOneWidget);
    });

    testWidgets('debe mostrar icono de advertencia', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showLimitReachedDialog(
                context,
                resourceName: 'obra',
                resourceNamePlural: 'obras',
                limit: 5,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.byIcon(BootstrapIcons.exclamation_triangle_fill), findsOneWidget);
    });

    testWidgets('debe cerrar al presionar "Ahora no"', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showLimitReachedDialog(
                context,
                resourceName: 'producto',
                resourceNamePlural: 'productos',
                limit: 15,
              ),
              child: const Text('Show'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
