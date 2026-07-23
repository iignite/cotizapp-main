import 'package:cotizapp/src/services/app_lock_service.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servicio encargado de gestionar la autenticación de usuarios mediante Supabase Auth.
///
/// Soporta inicio de sesión con email/contraseña, registro con RUT,
/// Google Sign-In (vía Supabase) y recuperación de contraseña.
class SupabaseAuthService {
  static final SupabaseAuthService _instance = SupabaseAuthService._internal();
  factory SupabaseAuthService() => _instance;
  SupabaseAuthService._internal();

  /// Cliente de Supabase (singleton inicializado en main.dart)
  SupabaseClient get _client => Supabase.instance.client;

  /// Stream que emite cambios en el estado de autenticación del usuario.
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Usuario actual autenticado (null si no hay sesión activa)
  User? get currentUser => _client.auth.currentUser;

  /// Verifica si hay una sesión activa.
  bool get isAuthenticated => currentUser != null;

  /// Inicia sesión con correo electrónico y contraseña.
  ///
  /// Lanza [AuthException] si las credenciales son incorrectas.
  Future<AuthResponse> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
    } on AuthException catch (e) {
      debugPrint('Error en inicio de sesión: ${e.message}');
      rethrow;
    }
  }

  /// Registra un nuevo usuario con email, contraseña, RUT y nombre de empresa.
  ///
  /// El flujo es:
  /// 1. Verificar que el RUT no esté registrado (RPC is_rut_available)
  /// 2. Crear usuario en Supabase Auth
  /// 3. Insertar perfil en tabla profiles con RUT y nombre
  ///
  /// Si el paso 3 falla, elimina el usuario huérfano de Auth.
  Future<AuthResponse> registerWithRut({
    required String email,
    required String password,
    required String rut,
    required String businessName,
  }) async {
    try {
      // 1. Verificar RUT disponible
      final isAvailable = await _client.rpc(
        'is_rut_available',
        params: {'p_rut': rut},
      ) as bool;

      if (!isAvailable) {
        throw AuthException(
          'Este RUT ya está registrado. Utilice otro o inicie sesión.',
        );
      }

      // 2. Crear usuario en Auth
      final authResponse = await _client.auth.signUp(
        email: email,
        password: password,
      );

      final user = authResponse.user;
      if (user == null) {
        throw AuthException('No se pudo crear el usuario.');
      }

      // 3. Insertar perfil
      try {
        await _client.from('profiles').insert({
          'user_id': user.id,
          'name': businessName,
          'rut': rut,
          'address': '',
          'phone': '',
          'plan': 'free',
          'quotes_limit': 10,
          'clients_limit': 20,
          'products_limit': 30,
          'works_limit': 0,
          'maintenance_logs_limit': 0,
        });
      } catch (profileError) {
        // Si falla la inserción del perfil, limpiar usuario huérfano
        debugPrint('Error al crear perfil: $profileError');
        await _client.rpc(
          'delete_orphan_user_by_email',
          params: {'p_email': email},
        );
        throw AuthException(
          'No se pudo completar el registro. El RUT puede estar duplicado.',
        );
      }

      return authResponse;
    } on AuthException catch (e) {
      // Traducir errores comunes de Supabase a mensajes amigables
      final msg = e.message.toLowerCase();
      if (msg.contains('rate limit')) {
        throw AuthException('Has enviado demasiadas solicitudes. Espera unos minutos antes de intentarlo de nuevo.');
      }
      if (msg.contains('already registered') || msg.contains('already exists') || msg.contains('user already')) {
        throw AuthException('Este correo ya está registrado. Intenta iniciar sesión o recuperar tu contraseña.');
      }
      if (msg.contains('password')) {
        throw AuthException('La contraseña no cumple los requisitos de seguridad. Usa al menos 6 caracteres.');
      }
      rethrow;
    } catch (e) {
      debugPrint('Error en registro: $e');
      throw AuthException('Error inesperado durante el registro.');
    }
  }

  /// Envía un correo electrónico para restablecer la contraseña.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      debugPrint('Error en recuperación de contraseña: ${e.message}');
      rethrow;
    }
  }

  /// Cierra la sesión del usuario actual.
  ///
  /// También desbloquea el servicio [AppLockService] para asegurar un estado limpio.
  Future<void> signOut() async {
    await _client.auth.signOut();
    AppLockService().unlock();
  }

  /// Inicia sesión con Google.
  ///
  /// **Android/iOS**: Usa el plugin nativo `google_sign_in`.
  /// Requiere `google-services.json` (Android) o `GoogleService-Info.plist` (iOS).
  ///
  /// **Web**: Usa OAuth redirect. Requiere configurar la Callback URL en Google Cloud Console:
  /// `https://mcdkqvpmxixpunsneesg.supabase.co/auth/v1/callback`
  ///
  /// **Desktop**: No soportado nativamente. Usar email/contraseña.
  Future<bool> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        return await _signInWithGoogleWeb();
      }

      if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) {
        return await _signInWithGoogleNative();
      }

      // Desktop no soportado
      throw AuthException(
        'Google Sign-In no está disponible en escritorio. '
        'Usa correo y contraseña.',
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('Error en Google Sign-In: $e');
      throw AuthException(
        'Error al iniciar sesión con Google: ${e.toString()}',
      );
    }
  }

  /// Flujo OAuth para Web.
  Future<bool> _signInWithGoogleWeb() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: Uri.base.toString(),
    );
    return true;
  }

  /// Google Sign-In nativo para Android/iOS.
  ///
  /// Usa el plugin `google_sign_in` configurado para este proyecto.
  /// Asegúrate de que el OAuth client ID de Google Cloud esté configurado.
  Future<bool> _signInWithGoogleNative() async {
    final GoogleSignIn googleSignIn = GoogleSignIn.instance;

    try {
      await googleSignIn.initialize();
    } catch (e) {
      debugPrint('Error inicializando GoogleSignIn: $e');
      throw AuthException(
        'No se pudo inicializar Google Sign-In. '
        'Verifica que google-services.json esté configurado.',
      );
    }

    try {
      final googleUser = await googleSignIn.authenticate();

      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw AuthException(
          'No se pudo obtener el ID token de Google. '
          'Verifica la configuración en Google Cloud Console.',
        );
      }

      await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );

      return true;
    } on GoogleSignInException catch (e) {
      debugPrint('GoogleSignInException: ${e.code} - ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return false; // El usuario canceló
      }
      throw AuthException(
        'Error de Google Sign-In: ${e.description ?? e.code.name}',
      );
    } catch (e) {
      debugPrint('Error inesperado en Google Sign-In: $e');
      throw AuthException('Error inesperado: ${e.toString()}');
    }
  }
}
