import 'dart:async';

import 'package:cotizapp/src/config/supabase_config.dart';
import 'package:cotizapp/src/navigation/app_router.dart';
import 'package:cotizapp/src/screens/lock_screen_overlay.dart';
import 'package:cotizapp/src/services/app_lock_service.dart';
import 'package:cotizapp/src/services/connectivity_service.dart';
import 'package:cotizapp/src/services/offline_cache_service.dart';
import 'package:cotizapp/src/theme/app_theme.dart';
import 'package:cotizapp/src/theme/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Punto de entrada principal de la aplicacion Cotizapp.
///
/// Muestra inmediatamente la UI y luego inicializa los servicios
/// de forma diferida para no bloquear el hilo principal.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppInitializer());
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  ThemeProvider? _themeProvider;
  bool _initialized = false;
  bool _hasError = false;
  String? _errorMessage;
  String _status = 'Cargando...';

  @override
  void initState() {
    super.initState();
    // Renderizar primero, luego inicializar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  Future<void> _initialize() async {
    try {
      // Esperar a que el primer frame se renderice completamente
      await Future.delayed(const Duration(milliseconds: 300));
      _setStatus('Conectando...');

      // Supabase
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      ).timeout(const Duration(seconds: 15));
      _setStatus('Configurando...');

      // Formato de fechas en español chileno
      try {
        await initializeDateFormatting('es_CL');
        Intl.defaultLocale = 'es_CL';
      } catch (_) {
        debugPrint('[AppInit] es_CL fallo, intentando es...');
        try {
          await initializeDateFormatting('es');
          Intl.defaultLocale = 'es';
        } catch (_) {
          debugPrint('[AppInit] initializeDateFormatting fallo completamente');
        }
      }

      // Tema
      await Future.delayed(const Duration(milliseconds: 200));
      final themeProvider = ThemeProvider();
      await themeProvider.init().timeout(const Duration(seconds: 5));

      // AppLock (no bloquea)
      unawaited(AppLockService().initialize());

      // Conectividad y cache offline (no bloquean)
      unawaited(ConnectivityService().initialize());
      unawaited(OfflineCacheService().initialize());

      if (mounted) {
        setState(() {
          _themeProvider = themeProvider;
          _initialized = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
        });
      }
    }
  }

  void _setStatus(String msg) {
    if (mounted) {
      setState(() {
        _status = msg;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0A0A),
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3B30).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        color: Color(0xFFFF3B30),
                        size: 48,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Error al iniciar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage ?? 'Error desconocido',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 14),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _hasError = false;
                          _initialized = false;
                        });
                        _initialize();
                      },
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (!_initialized) {
      return _SplashVisual(status: _status);
    }

    return MyApp(themeProvider: _themeProvider!);
  }
}

class _SplashVisual extends StatelessWidget {
  final String status;
  const _SplashVisual({required this.status});

  @override
  Widget build(BuildContext context) {
    // No se usa ThemeProvider aqui porque el splash se muestra ANTES de la inicializacion
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF5B2D8E).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    size: 36,
                    color: Color(0xFF5B2D8E),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Cotizapp',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  status,
                  style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  final ThemeProvider themeProvider;
  late final GoRouter _router;

  MyApp({super.key, required this.themeProvider})
    : _router = createRouter(Supabase.instance.client.auth.onAuthStateChange);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeProvider,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Cotizapp',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          routerConfig: _router,
          builder: (context, child) {
            return LockScreenOverlay(child: child ?? const SizedBox.shrink());
          },
        );
      },
    );
  }
}
