import 'package:cotizapp/src/screens/payment_checkout_screen.dart';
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

  group('PaymentCheckoutScreen', () {
    testWidgets('debe mostrar título y precio del plan', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Pagar suscripción'), findsAtLeast(1));
      expect(find.text('Plan Profesional · \$12.990 CLP/mes'), findsOneWidget);
    });

    testWidgets('debe mostrar campos de tarjeta', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Número de tarjeta'), findsOneWidget);
      expect(find.text('Nombre del titular'), findsOneWidget);
      expect(find.text('Vencimiento'), findsOneWidget);
      expect(find.text('CVV'), findsOneWidget);
    });

    testWidgets('debe mostrar botón de pago', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Pagar \$12.990'), findsOneWidget);
    });

    testWidgets('debe mostrar texto de seguridad SSL', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Pago seguro encriptado con SSL'), findsOneWidget);
    });

    testWidgets('debe mostrar tarjeta visual con placeholders', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('•••• •••• •••• ••••'), findsOneWidget);
      expect(find.text('NOMBRE DEL TITULAR'), findsOneWidget);
    });

    testWidgets('debe mostrar botón cancelar', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PaymentCheckoutScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Cancelar'), findsOneWidget);
    });
  });
}
