import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// Servicio de deteccion de conectividad de red.
///
/// Expone un stream [isOnline] que indica si el dispositivo tiene
/// conexion a internet. Se usa para decidir entre datos en vivo
/// (Supabase) o datos en cache local.
class ConnectivityService {
  static final ConnectivityService _instance = ConnectivityService._internal();
  factory ConnectivityService() => _instance;
  ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final StreamController<bool> _onlineController =
      StreamController<bool>.broadcast();

  bool _isOnline = true;

  /// Indica si hay conexion a internet en este momento.
  bool get isOnline => _isOnline;

  /// Stream que emite `true` cuando hay conexion y `false` cuando se pierde.
  Stream<bool> get onConnectivityChanged => _onlineController.stream;

  /// Inicializa el servicio y comienza a escuchar cambios de conectividad.
  Future<void> initialize() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _isOnline = _hasConnection(results);
      _onlineController.add(_isOnline);
    } catch (e) {
      debugPrint('[ConnectivityService] Error al verificar conectividad: $e');
      _isOnline = true;
      _onlineController.add(true);
    }

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final connected = _hasConnection(results);
      if (_isOnline != connected) {
        _isOnline = connected;
        _onlineController.add(_isOnline);
        debugPrint('[ConnectivityService] Conectividad cambio: $_isOnline');
      }
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Libera los recursos del servicio.
  void dispose() {
    _subscription?.cancel();
    _onlineController.close();
  }
}
