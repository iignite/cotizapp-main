import 'dart:convert';

import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de cache local para datos necesarios en modo offline.
///
/// Almacena listas de clientes, productos y obras en SharedPreferences
/// como JSON. Los datos se actualizan automaticamente cuando se cargan
/// desde Supabase y se leen cuando no hay conexion a internet.
class OfflineCacheService {
  static final OfflineCacheService _instance = OfflineCacheService._internal();
  factory OfflineCacheService() => _instance;
  OfflineCacheService._internal();

  static const String _keyClients = 'offline_cache_clients';
  static const String _keyProducts = 'offline_cache_products';
  static const String _keyWorks = 'offline_cache_works';

  SharedPreferences? _prefs;

  /// Inicializa el servicio obteniendo la instancia de SharedPreferences.
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'OfflineCacheService no ha sido inicializado');
    return _prefs!;
  }

  // ==========================================================================
  // CLIENTES
  // ==========================================================================

  /// Guarda la lista de clientes en el cache local.
  Future<void> saveClients(List<Client> clients) async {
    try {
      final jsonList = clients.map((c) => c.toJson()).toList();
      await _p.setString(_keyClients, jsonEncode(jsonList));
      debugPrint('[OfflineCache] ${clients.length} clientes guardados');
    } catch (e) {
      debugPrint('[OfflineCache] Error al guardar clientes: $e');
    }
  }

  /// Lee la lista de clientes desde el cache local.
  List<Client> getClients() {
    try {
      final raw = _p.getString(_keyClients);
      if (raw == null || raw.isEmpty) return [];
      final jsonList = jsonDecode(raw) as List<dynamic>;
      return jsonList
          .map((e) => Client.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[OfflineCache] Error al leer clientes: $e');
      return [];
    }
  }

  // ==========================================================================
  // PRODUCTOS
  // ==========================================================================

  /// Guarda la lista de productos en el cache local.
  Future<void> saveProducts(List<Product> products) async {
    try {
      final jsonList = products.map((p) => p.toJson()).toList();
      await _p.setString(_keyProducts, jsonEncode(jsonList));
      debugPrint('[OfflineCache] ${products.length} productos guardados');
    } catch (e) {
      debugPrint('[OfflineCache] Error al guardar productos: $e');
    }
  }

  /// Lee la lista de productos desde el cache local.
  List<Product> getProducts() {
    try {
      final raw = _p.getString(_keyProducts);
      if (raw == null || raw.isEmpty) return [];
      final jsonList = jsonDecode(raw) as List<dynamic>;
      return jsonList
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[OfflineCache] Error al leer productos: $e');
      return [];
    }
  }

  // ==========================================================================
  // OBRAS
  // ==========================================================================

  /// Guarda la lista de obras en el cache local.
  Future<void> saveWorks(List<Work> works) async {
    try {
      final jsonList = works.map((w) => w.toCacheJson()).toList();
      await _p.setString(_keyWorks, jsonEncode(jsonList));
      debugPrint('[OfflineCache] ${works.length} obras guardadas');
    } catch (e) {
      debugPrint('[OfflineCache] Error al guardar obras: $e');
    }
  }

  /// Lee la lista de obras desde el cache local.
  List<Work> getWorks() {
    try {
      final raw = _p.getString(_keyWorks);
      if (raw == null || raw.isEmpty) return [];
      final jsonList = jsonDecode(raw) as List<dynamic>;
      return jsonList
          .map((e) => Work.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[OfflineCache] Error al leer obras: $e');
      return [];
    }
  }

  /// Limpia todo el cache offline.
  Future<void> clearAll() async {
    await _p.remove(_keyClients);
    await _p.remove(_keyProducts);
    await _p.remove(_keyWorks);
    debugPrint('[OfflineCache] Cache limpiado');
  }
}
