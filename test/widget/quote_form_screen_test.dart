import 'package:cotizapp/src/screens/quote_form_screen.dart';
import 'package:cotizapp/src/config/supabase_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  });

  group('QuoteFormScreen', () {
    testWidgets('debe mostrar título Nueva Cotización', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Nueva Cotización'), findsOneWidget);
    });

    testWidgets('debe mostrar selección de cliente', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Selecciona un cliente'), findsOneWidget);
    });

    testWidgets('debe mostrar estado vacío sin ítems', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Sin ítems aún'), findsOneWidget);
    });

    testWidgets('debe mostrar totales con IVA', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('IVA (19%)'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
    });

    testWidgets('debe mostrar botón Guardar', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Guardar'), findsAtLeast(1));
    });

    testWidgets('debe mostrar condiciones de pago', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: QuoteFormScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Condiciones de Pago'), findsOneWidget);
    });
  });
}
