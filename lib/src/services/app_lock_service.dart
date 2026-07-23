import 'package:flutter/material.dart';
import 'package:cotizapp/src/services/secure_storage_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servicio encargado de gestionar el estado de bloqueo de la aplicación.
/// Utiliza el patrón Singleton y observa el ciclo de vida de la aplicación.
class AppLockService with WidgetsBindingObserver {
  static final AppLockService _instance = AppLockService._internal();
  factory AppLockService() => _instance;
  AppLockService._internal();

  /// Notificador que indica si la aplicación está bloqueada actualmente.
  final ValueNotifier<bool> isLocked = ValueNotifier<bool>(false);
  final SecureStorageService _storage = SecureStorageService();
  bool _initialized = false;

  /// Inicializa el servicio y comienza a observar el ciclo de vida de Flutter.
  Future<void> initialize() async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);
    _initialized = true;

    // Determina si se debe bloquear al inicio basado en la sesión del usuario y la configuración.
    final user = Supabase.instance.client.auth.currentUser;
    final bool lockEnabled = await _storage.isLockEnabled();
    if (user != null && lockEnabled) {
      isLocked.value = true;
    }
  }

  /// Limpia los recursos y deja de observar el ciclo de vida.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _initialized = false;
  }

  /// Responde a cambios en el ciclo de vida de la aplicación.
  ///
  /// Bloquea la app cuando pasa a segundo plano ([AppLifecycleState.paused])
  /// si el bloqueo está habilitado y hay un usuario autenticado.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    debugPrint('AppLock: Estado cambiado a $state');
    
    final user = Supabase.instance.client.auth.currentUser;
    // Si no hay usuario, no tiene sentido bloquear la app.
    if (user == null) return;

    final bool lockEnabled = await _storage.isLockEnabled();
    debugPrint('AppLock: Bloqueo habilitado en storage: $lockEnabled');
    
    if (!lockEnabled) return;

    // Bloquea la app cuando pasa a segundo plano (paused).
    if (state == AppLifecycleState.paused) {
      debugPrint('AppLock: Aplicación en segundo plano. Marcando como bloqueada.');
      isLocked.value = true;
    }
    
    // Al retomar la app, el overlay ya se encarga de re-autenticar si sigue bloqueado.
    if (state == AppLifecycleState.resumed && isLocked.value) {
      debugPrint('AppLock: Aplicación retomada. Manteniendo bloqueo.');
    }
  }

  /// Desbloquea la aplicación (llamado tras una autenticación exitosa).
  void unlock() {
    isLocked.value = false;
  }
}
