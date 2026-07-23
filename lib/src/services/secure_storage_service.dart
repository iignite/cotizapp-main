import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Servicio singleton de almacenamiento seguro para datos sensibles.
///
/// Utiliza [FlutterSecureStorage] para persistir el hash del PIN de bloqueo,
/// su salt correspondiente y la preferencia de bloqueo habilitado. El PIN
/// nunca se almacena en texto plano; solo se conserva su hash SHA-256 con
/// un salt aleatorio por dispositivo.
class SecureStorageService {
  static final SecureStorageService _instance = SecureStorageService._internal();
  factory SecureStorageService() => _instance;
  SecureStorageService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Clave legacy donde anteriormente se guardaba el PIN en texto plano.
  /// Se mantiene solo para migración automática a la versión hasheada.
  static const String _legacyPinKey = 'app_lock_pin';

  /// Clave donde se almacena el hash SHA-256 del PIN.
  static const String _pinHashKey = 'app_lock_pin_hash';

  /// Clave donde se almacena el salt usado para el hash del PIN.
  static const String _pinSaltKey = 'app_lock_pin_salt';

  /// Clave donde se almacena si el bloqueo está habilitado.
  static const String _lockEnabledKey = 'app_lock_enabled';

  /// Guarda el PIN de bloqueo de la aplicación de forma hasheada.
  ///
  /// Genera un salt aleatorio de 16 bytes, calcula el hash SHA-256 del PIN
  /// concatenado con el salt y almacena ambos valores de forma segura.
  Future<void> savePin(String pin) async {
    final salt = _generateSalt();
    final hash = _hashPin(pin, salt);
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(key: _pinSaltKey, value: salt);
    // Aseguramos que no quede ningún residuo del formato legacy.
    await _storage.delete(key: _legacyPinKey);
  }

  /// Verifica si el PIN ingresado coincide con el hash almacenado.
  ///
  /// Antes de verificar, migra automáticamente un PIN legacy guardado en
  /// texto plano al nuevo formato hasheado. Retorna `false` si no hay PIN
  /// configurado o si la verificación falla.
  Future<bool> verifyPin(String pin) async {
    await _migrateLegacyPinIfNeeded();
    final savedHash = await _storage.read(key: _pinHashKey);
    final salt = await _storage.read(key: _pinSaltKey);
    if (savedHash == null || savedHash.isEmpty || salt == null || salt.isEmpty) {
      return false;
    }
    final hash = _hashPin(pin, salt);
    return hash == savedHash;
  }

  /// Indica si existe un PIN configurado.
  Future<bool> hasPin() async {
    await _migrateLegacyPinIfNeeded();
    final savedHash = await _storage.read(key: _pinHashKey);
    return savedHash != null && savedHash.isNotEmpty;
  }

  /// Habilita o deshabilita el bloqueo de la aplicación.
  Future<void> setLockEnabled(bool enabled) async {
    await _storage.write(key: _lockEnabledKey, value: enabled.toString());
  }

  /// Indica si el bloqueo de la aplicación está habilitado.
  Future<bool> isLockEnabled() async {
    final value = await _storage.read(key: _lockEnabledKey);
    return value == 'true';
  }

  /// Elimina todos los datos almacenados de forma segura.
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  /// Migra un PIN guardado en texto plano (versiones anteriores) al
  /// nuevo formato hasheado.
  Future<void> _migrateLegacyPinIfNeeded() async {
    final legacyPin = await _storage.read(key: _legacyPinKey);
    if (legacyPin != null && legacyPin.isNotEmpty) {
      await savePin(legacyPin);
    }
  }

  /// Calcula el hash SHA-256 del PIN concatenado con el salt.
  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode(pin + salt);
    final digest = sha256.convert(bytes);
    return base64Encode(digest.bytes);
  }

  /// Genera un salt aleatorio de 16 bytes codificado en base64.
  String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }
}
