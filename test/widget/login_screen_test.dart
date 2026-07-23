import 'package:cotizapp/src/screens/login_screen.dart';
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

  group('LoginScreen', () {
    testWidgets('debe mostrar título Cotizapp', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Cotizapp'), findsOneWidget);
    });

    testWidgets('debe mostrar campos de correo y contraseña', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Correo Electrónico'), findsOneWidget);
      expect(find.text('Contraseña'), findsOneWidget);
    });

    testWidgets('debe mostrar botón Iniciar Sesión', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Iniciar Sesión'), findsOneWidget);
    });

    testWidgets('debe mostrar botón Continuar con Google', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Continuar con Google'), findsOneWidget);
    });

    testWidgets('debe mostrar enlace de registro', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Regístrate aquí'), findsOneWidget);
    });

    testWidgets('debe mostrar enlace de recuperación de contraseña', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    });
  });
}
