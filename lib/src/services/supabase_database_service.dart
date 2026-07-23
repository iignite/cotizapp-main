import 'dart:async';

import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/maintenance_log.dart';
import 'package:cotizapp/src/models/payment.dart';
import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_section.dart';
import 'package:cotizapp/src/models/quote_subsection.dart';
import 'package:cotizapp/src/models/notification.dart';
import 'package:cotizapp/src/models/quote_template.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:flutter/foundation.dart';
import 'package:rxdart/rxdart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Servicio de acceso a datos de Supabase.
///
/// Es el gateway único a PostgreSQL. Todas las pantallas lo usan directamente
/// (sin BLoC/Riverpod/Provider) para mantener la arquitectura simple.
class SupabaseDatabaseService {
  static final SupabaseDatabaseService _instance =
      SupabaseDatabaseService._internal();
  factory SupabaseDatabaseService() => _instance;
  SupabaseDatabaseService._internal();

  /// Cliente de Supabase
  SupabaseClient get _client => Supabase.instance.client;

  /// ID del usuario actual
  String? get _userId => _client.auth.currentUser?.id;

  // Streams compartidos para evitar conexiones realtime duplicadas
  BehaviorSubject<List<Client>>? _clientsSubject;
  String? _clientsUserId;
  StreamSubscription<List<Client>>? _clientsSub;

  BehaviorSubject<List<Product>>? _productsSubject;
  String? _productsUserId;
  StreamSubscription<List<Product>>? _productsSub;

  BehaviorSubject<List<Quote>>? _quotesSubject;
  String? _quotesUserId;
  StreamSubscription<List<Quote>>? _quotesSub;

  /// Notificador reactivo del perfil del usuario.
  ///
  /// Se actualiza cada vez que cambia el perfil (plan, límites, etc.).
  /// Las pantallas pueden escucharlo con [ValueListenableBuilder].
  final ValueNotifier<CompanyProfile?> profileNotifier = ValueNotifier<CompanyProfile?>(null);

  /// Cierra todos los streams activos. Llamar al hacer sign out.
  ///
  /// Nota: no se destruye [profileNotifier] porque el servicio es un singleton
  /// y puede ser usado por múltiples widgets durante el ciclo de vida de la app.
  void dispose() {
    _clientsSub?.cancel();
    _clientsSubject?.close();
    _productsSub?.cancel();
    _productsSubject?.close();
    _quotesSub?.cancel();
    _quotesSubject?.close();
    _clientsSubject = null;
    _productsSubject = null;
    _quotesSubject = null;
  }

  /// Limpia el estado del servicio para un nuevo usuario (al hacer sign out).
  void reset() {
    dispose();
    profileNotifier.value = null;
  }

  // ==========================================================================
  // PERFIL DE USUARIO
  // ==========================================================================

  /// Obtiene el perfil de la empresa del usuario actual.
  ///
  /// Actualiza [profileNotifier] para que los widgets escuchantes se reconstruyan.
  Future<CompanyProfile?> getProfile() async {
    final userId = _userId;
    if (userId == null) return null;

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('user_id', userId)
          .single();

      final profile = _mapToCompanyProfile(data);
      profileNotifier.value = profile;
      return profile;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') return null;
      debugPrint('Error al obtener perfil: ${e.message}');
      rethrow;
    }
  }

  /// Alias de [upsertProfile] para compatibilidad con versiones anteriores.
  Future<void> saveProfile(CompanyProfile profile) async {
    return upsertProfile(profile);
  }

  /// Actualiza o crea el perfil de la empresa del usuario actual.
  Future<void> upsertProfile(CompanyProfile profile) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    await _client.from('profiles').upsert({
      'user_id': userId,
      'name': profile.name,
      'rut': profile.rut,
      'giro': profile.giro,
      'address': profile.address,
      'comuna': profile.comuna,
      'city': profile.city,
      'phone': profile.phone,
      'email': profile.email,
      'logo_url': profile.logoUrl,
      'local_logo_path': profile.localLogoPath,
      'has_digital_signature': profile.hasDigitalSignature,
      'digital_signature_path': profile.digitalSignaturePath,
      'digital_signature_password': profile.digitalSignaturePassword,
    }, onConflict: 'user_id');
  }

  // ==========================================================================
  // CLIENTES
  // ==========================================================================

  /// Stream compartido de clientes del usuario actual.
  ///
  /// Reutiliza la misma suscripción a Supabase para todos los oyentes.
  Stream<List<Client>> getClients() {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    if (_clientsSubject == null || _clientsUserId != userId) {
      _clientsSub?.cancel();
      _clientsSubject?.close();
      _clientsUserId = userId;
      _clientsSubject = BehaviorSubject<List<Client>>();

      _clientsSub = _client
          .from('clients')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('name')
          .map((rows) => rows.map(_mapToClient).toList())
          .listen(
            _clientsSubject!.add,
            onError: _clientsSubject!.addError,
          );
    }

    return _clientsSubject!.stream;
  }

  /// Obtiene la lista de clientes como Future (sin suscripcion continua).
  Future<List<Client>> getClientsList() async {
    final userId = _userId;
    if (userId == null) return [];
    final response = await _client
        .from('clients')
        .select()
        .eq('user_id', userId)
        .order('name');
    return (response as List<dynamic>)
        .map((e) => _mapToClient(e as Map<String, dynamic>))
        .toList();
  }

  /// Inserta un nuevo cliente.
  Future<void> addClient(Client client) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = client.id ?? const Uuid().v4();

    await _client.from('clients').insert({
      'id': id,
      'user_id': userId,
      'name': client.name,
      'rut': client.rut,
      'giro': client.giro,
      'address': client.address,
      'comuna': client.comuna,
      'city': client.city,
      'phone': client.phone,
      'email': client.email,
    });
  }

  /// Actualiza un cliente existente.
  Future<void> updateClient(Client client) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    if (client.id == null) throw Exception('Cliente sin ID');
    await _client.from('clients').update({
      'name': client.name,
      'rut': client.rut,
      'giro': client.giro,
      'address': client.address,
      'comuna': client.comuna,
      'city': client.city,
      'phone': client.phone,
      'email': client.email,
    }).eq('id', client.id!).eq('user_id', userId);
  }

  /// Elimina un cliente.
  Future<void> deleteClient(String clientId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('clients').delete().eq('id', clientId).eq('user_id', userId);
  }

  /// Obtiene un cliente por ID.
  Future<Client?> getClientById(String clientId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    try {
      debugPrint('getClientById: buscando cliente $clientId');
      final data = await _client
          .from('clients')
          .select()
          .eq('id', clientId)
          .eq('user_id', userId)
          .single();
      debugPrint('getClientById: cliente encontrado');
      return _mapToClient(data);
    } on PostgrestException catch (e) {
      debugPrint('getClientById: PostgrestException ${e.code} - ${e.message}');
      if (e.code == 'PGRST116') return null;
      rethrow;
    } catch (e) {
      debugPrint('getClientById: error inesperado $e');
      rethrow;
    }
  }

  /// Obtiene las obras asociadas a un cliente.
  Future<List<Work>> getClientWorks(String clientId) async {
    final userId = _userId;
    if (userId == null) return [];
    try {
      final rows = await _client
          .from('works')
          .select()
          .eq('user_id', userId)
          .eq('client_id', clientId)
          .order('created_at', ascending: false);
      return (rows as List).map((r) => Work.fromJson(r)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Obtiene las cotizaciones asociadas a un cliente con sus ítems para calcular totales.
  Future<List<Quote>> getClientQuotes(String clientId) async {
    final userId = _userId;
    if (userId == null) return [];
    try {
      final rows = await _client
          .from('quotes')
          .select('''
            *,
            quote_sections (
              *,
              quote_subsections (
                *,
                quote_items (*)
              ),
              quote_items (*)
            )
          ''')
          .eq('user_id', userId)
          .eq('client_id', clientId)
          .order('date', ascending: false);
      return (rows as List).map((r) => _mapToQuoteWithItems(r)).toList();
    } catch (e) {
      debugPrint('Error cargando cotizaciones del cliente: $e');
      return [];
    }
  }

  /// Obtiene los documentos de facturación asociados a un cliente.
  Future<List<BillingDocument>> getClientBillingDocuments(String clientId) async {
    final userId = _userId;
    if (userId == null) return [];
    try {
      final rows = await _client
          .from('billing_documents')
          .select()
          .eq('user_id', userId)
          .order('date', ascending: false);
      
      debugPrint('getClientBillingDocuments: ${rows.length} documentos encontrados');
      
      // Filtrar por cliente en el JSONB receiver_data
      final filtered = (rows as List).where((r) {
        try {
          final receiverData = r['receiver_data'] as Map<String, dynamic>?;
          final matches = receiverData?['id'] == clientId;
          if (matches) debugPrint('  -> Match encontrado para cliente $clientId');
          return matches;
        } catch (e) {
          debugPrint('  -> Error filtrando documento: $e');
          return false;
        }
      }).toList();
      
      return filtered
          .map((r) => BillingDocument.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error en getClientBillingDocuments: $e');
      return [];
    }
  }

  // ==========================================================================
  // PRODUCTOS
  // ==========================================================================

  /// Stream compartido de productos del usuario actual.
  ///
  /// Reutiliza la misma suscripción a Supabase para todos los oyentes.
  Stream<List<Product>> getProducts() {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    if (_productsSubject == null || _productsUserId != userId) {
      _productsSub?.cancel();
      _productsSubject?.close();
      _productsUserId = userId;
      _productsSubject = BehaviorSubject<List<Product>>();

      _productsSub = _client
          .from('products')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('description')
          .map((rows) => rows.map(_mapToProduct).toList())
          .listen(
            _productsSubject!.add,
            onError: _productsSubject!.addError,
          );
    }

    return _productsSubject!.stream;
  }

  /// Obtiene la lista de productos como Future (sin suscripcion continua).
  Future<List<Product>> getProductsList() async {
    final userId = _userId;
    if (userId == null) return [];
    final response = await _client
        .from('products')
        .select()
        .eq('user_id', userId)
        .order('description');
    return (response as List<dynamic>)
        .map((e) => _mapToProduct(e as Map<String, dynamic>))
        .toList();
  }

  /// Inserta un nuevo producto.
  Future<void> addProduct(Product product) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = product.id ?? const Uuid().v4();

    await _client.from('products').insert({
      'id': id,
      'user_id': userId,
      'code': product.code,
      'description': product.description,
      'unit_of_measure': product.unitOfMeasure,
      'price_with_vat': product.priceWithVat,
    });
  }

  /// Actualiza un producto existente.
  Future<void> updateProduct(Product product) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    if (product.id == null) throw Exception('Producto sin ID');
    await _client.from('products').update({
      'code': product.code,
      'description': product.description,
      'unit_of_measure': product.unitOfMeasure,
      'price_with_vat': product.priceWithVat,
      'net_price': product.netPrice,
    }).eq('id', product.id!).eq('user_id', userId);
  }

  /// Elimina un producto.
  Future<void> deleteProduct(String productId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('products').delete().eq('id', productId).eq('user_id', userId);
  }

  // ==========================================================================
  // COTIZACIONES
  // ==========================================================================

  /// Obtiene la lista de cotizaciones del usuario actual (consulta directa).
  ///
  /// Más confiable que el stream para dashboards donde se necesitan datos inmediatos.
  Future<List<Quote>> getQuotesList() async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final rows = await _client
          .from('quotes')
          .select()
          .eq('user_id', userId)
          .order('folio', ascending: false);

      return (rows as List).map((r) => _mapToQuote(r)).toList();
    } catch (e) {
      debugPrint('Error cargando cotizaciones: $e');
      return [];
    }
  }

  /// Stream compartido de cotizaciones del usuario actual.
  ///
  /// Reutiliza la misma suscripción a Supabase para todos los oyentes.
  Stream<List<Quote>> getQuotes() {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    if (_quotesSubject == null || _quotesUserId != userId) {
      _quotesSub?.cancel();
      _quotesSubject?.close();
      _quotesUserId = userId;
      _quotesSubject = BehaviorSubject<List<Quote>>();

      _quotesSub = _client
          .from('quotes')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('folio', ascending: false)
          .map((rows) => rows.map((r) => _mapToQuote(r)).toList())
          .listen(
            _quotesSubject!.add,
            onError: _quotesSubject!.addError,
          );
    }

    return _quotesSubject!.stream;
  }

  /// Obtiene una cotización con todas sus secciones, subsecciones e ítems.
  ///
  /// Usa relaciones de Supabase para cargar la estructura completa en una sola consulta.
  Future<Quote?> getQuoteWithItems(String quoteId) async {
    final userId = _userId;
    if (userId == null) return null;

    try {
      final data = await _client
          .from('quotes')
          .select('''
            *,
            quote_sections (
              *,
              quote_subsections (
                *,
                quote_items (*)
              ),
              quote_items (*)
            )
          ''')
          .eq('id', quoteId)
          .eq('user_id', userId)
          .single();

      return _mapToQuoteWithItems(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') return null;
      debugPrint('Error al obtener cotización con ítems: ${e.message}');
      rethrow;
    }
  }

  /// Obtiene todas las cotizaciones del usuario con sus secciones e ítems.
  ///
  /// Retorna un Future en lugar de Stream para evitar suscripciones realtime
  /// costosas cuando se necesitan los datos completos.
  Future<List<Quote>> getQuotesWithItems() async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final data = await _client
          .from('quotes')
          .select('''
            *,
            quote_sections (
              *,
              quote_subsections (
                *,
                quote_items (*)
              ),
              quote_items (*)
            )
          ''')
          .eq('user_id', userId)
          .order('folio', ascending: false);

      return (data as List<dynamic>)
          .map((r) => _mapToQuoteWithItems(r))
          .toList();
    } catch (e) {
      debugPrint('Error al obtener cotizaciones con ítems: $e');
      rethrow;
    }
  }

  /// Genera un nuevo folio para cotizaciones.
  Future<int> getNextFolio() async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final result = await _client.rpc(
      'get_next_folio',
      params: {'p_user_id': userId, 'p_doc_type': 'quotes'},
    );
    return result as int;
  }

  /// Inserta una nueva cotización con sus secciones e ítems.
  Future<Quote> addQuote(Quote quote) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = quote.id ?? const Uuid().v4();
    final folio = quote.folio == 0 ? await getNextFolio() : quote.folio;

    // Insertar quote
    await _client.from('quotes').insert({
      'id': id,
      'user_id': userId,
      'folio': folio,
      'work_id': quote.workId,
      'client_id': quote.clientId,
      'client_name_snapshot': quote.clientName,
      'date': quote.date.toIso8601String().split('T').first,
      'valid_until': quote.validUntil?.toIso8601String().split('T').first,
      'status': quote.status.value,
      'payment_conditions': quote.paymentConditions,
      'notes': quote.notes,
      'global_discount_percent': quote.globalDiscountPercent,
    });

    // Insertar secciones, subsecciones e ítems
    await _insertQuoteSections(id, quote.sections);

    return quote.copyWith(id: id, folio: folio);
  }

  /// Actualiza una cotización existente.
  Future<Quote> updateQuote(Quote quote) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    if (quote.id == null) throw Exception('Cotización sin ID');

    await _client.from('quotes').update({
      'work_id': quote.workId,
      'client_id': quote.clientId,
      'client_name_snapshot': quote.clientName,
      'date': quote.date.toIso8601String().split('T').first,
      'valid_until': quote.validUntil?.toIso8601String().split('T').first,
      'status': quote.status.value,
      'payment_conditions': quote.paymentConditions,
      'notes': quote.notes,
      'signature_storage_path': quote.signatureStoragePath,
      'signature_public_url': quote.signaturePublicUrl,
      'signed_at': quote.signedAt?.toIso8601String(),
      'sent_at': quote.sentAt?.toIso8601String(),
      'sent_via': quote.sentVia,
      'is_invoiced': quote.isInvoiced,
      'invoice_id': quote.invoiceId,
      'global_discount_percent': quote.globalDiscountPercent,
    }).eq('id', quote.id!).eq('user_id', userId);

    // Eliminar secciones antiguas e insertar nuevas
    await _client.from('quote_sections').delete().eq('quote_id', quote.id!);
    await _insertQuoteSections(quote.id!, quote.sections);

    return quote;
  }

  /// Elimina una cotización.
  Future<void> deleteQuote(String quoteId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('quotes').delete().eq('id', quoteId).eq('user_id', userId);
  }

  /// Actualiza los campos de firma y estado de una cotización.
  ///
  /// Al firmar, la cotización pasa automáticamente a estado 'accepted'.
  /// Usado desde SignatureScreen.
  Future<void> updateQuoteSignature(String quoteId, String signatureUrl, String storagePath) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('quotes').update({
      'signature_public_url': signatureUrl,
      'signature_storage_path': storagePath,
      'signed_at': DateTime.now().toIso8601String(),
      'status': 'accepted',
    }).eq('id', quoteId).eq('user_id', userId);
  }

  /// Actualiza solo el estado de una cotización.
  Future<void> updateQuoteStatus(String quoteId, QuoteStatus status) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    final Map<String, dynamic> data = {'status': status.value};

    if (status == QuoteStatus.sent) {
      data['sent_at'] = DateTime.now().toIso8601String();
    }

    await _client.from('quotes').update(data).eq('id', quoteId).eq('user_id', userId);
  }

  /// Duplica una cotización.
  Future<void> duplicateQuote(Quote original) async {
    final newFolio = await getNextFolio();
    final newSections = original.sections.map((s) {
      return QuoteSection(
        name: s.name,
        items: s.items.map((i) => QuoteItem(
          description: i.description,
          unitOfMeasure: i.unitOfMeasure,
          quantity: i.quantity,
          unitPrice: i.unitPrice,
        )).toList(),
        subsections: s.subsections.map((ss) => QuoteSubsection(
          name: ss.name,
          items: ss.items.map((i) => QuoteItem(
            description: i.description,
            unitOfMeasure: i.unitOfMeasure,
            quantity: i.quantity,
            unitPrice: i.unitPrice,
          )).toList(),
        )).toList(),
      );
    }).toList();

    final newQuote = Quote(
      folio: newFolio,
      clientId: original.clientId,
      clientName: original.clientName,
      date: DateTime.now(),
      sections: newSections,
      paymentConditions: original.paymentConditions,
      notes: original.notes,
    );

    await addQuote(newQuote);
  }

  /// Sincroniza operaciones pendientes (placeholder para compatibilidad).
  Future<void> syncPending() async {
    // Con Supabase no se necesita sync manual como en la arquitectura anterior.
    // Las operaciones son sincrónicas contra la base de datos.
    debugPrint('syncPending: no-op en modo Supabase');
  }

  // ==========================================================================
  // OBRAS / PROYECTOS
  // ==========================================================================

  /// Stream compartido de obras del usuario actual.
  Stream<List<Work>> getWorks() {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    return _client
        .from('works')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((r) => Work.fromJson(r)).toList());
  }

  /// Obtiene la lista de obras como Future (sin suscripcion continua).
  Future<List<Work>> getWorksList() async {
    final userId = _userId;
    if (userId == null) return [];
    final response = await _client
        .from('works')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return (response as List).map((r) => Work.fromJson(r)).toList();
  }

  /// Inserta una nueva obra.
  Future<Work> addWork(Work work) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = work.id ?? const Uuid().v4();

    await _client.from('works').insert({
      'id': id,
      'user_id': userId,
      'client_id': work.clientId,
      'name': work.name,
      'description': work.description,
      'address': work.address,
      if (work.lat != null) 'latitude': work.lat,
      if (work.lng != null) 'longitude': work.lng,
    });

    return work.copyWith(id: id);
  }

  /// Actualiza una obra existente.
  Future<Work> updateWork(Work work) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    if (work.id == null) throw Exception('Obra sin ID');

    await _client.from('works').update({
      'client_id': work.clientId,
      'name': work.name,
      'description': work.description,
      'address': work.address,
      if (work.lat != null) 'latitude': work.lat,
      if (work.lng != null) 'longitude': work.lng,
    }).eq('id', work.id!).eq('user_id', userId);

    return work;
  }

  /// Elimina una obra.
  Future<void> deleteWork(String workId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('works').delete().eq('id', workId).eq('user_id', userId);
  }

  /// Obtiene una obra por ID.
  Future<Work?> getWorkById(String workId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    try {
      final data = await _client
          .from('works')
          .select()
          .eq('id', workId)
          .eq('user_id', userId)
          .single();
      return Work.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') return null;
      rethrow;
    }
  }

  // ==========================================================================
  // BITÁCORAS DE MANTENIMIENTO
  // ==========================================================================

  /// Stream compartido de bitácoras del usuario actual.
  ///
  /// Si se proporciona [workId], filtra solo las bitácoras de esa obra.
  Stream<List<MaintenanceLog>> getMaintenanceLogs({String? workId}) {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    return _client
        .from('maintenance_logs')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('date', ascending: false)
        .map((rows) {
          final logs = rows.map((r) => MaintenanceLog.fromJson(r)).toList();
          if (workId != null) {
            return logs.where((l) => l.workId == workId).toList();
          }
          return logs;
        });
  }

  /// Obtiene la lista de bitácoras como Future (sin suscripcion continua).
  Future<List<MaintenanceLog>> getMaintenanceLogsList({String? workId}) async {
    final userId = _userId;
    if (userId == null) return [];
    var query = _client
        .from('maintenance_logs')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);
    final response = await query;
    final logs = (response as List).map((r) => MaintenanceLog.fromJson(r)).toList();
    if (workId != null) {
      return logs.where((l) => l.workId == workId).toList();
    }
    return logs;
  }

  /// Inserta una nueva bitácora de mantenimiento.
  Future<MaintenanceLog> addMaintenanceLog(MaintenanceLog log) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = log.id ?? const Uuid().v4();

    await _client.from('maintenance_logs').insert({
      'id': id,
      'user_id': userId,
      ...log.toJson()..remove('user_id'),
    });

    return log.copyWith(id: id);
  }

  /// Actualiza una bitácora existente.
  Future<MaintenanceLog> updateMaintenanceLog(MaintenanceLog log) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    if (log.id == null) throw Exception('Bitácora sin ID');

    final data = log.toJson()..remove('user_id');
    await _client.from('maintenance_logs').update(data).eq('id', log.id!).eq('user_id', userId);

    return log;
  }

  /// Elimina una bitácora.
  Future<void> deleteMaintenanceLog(String logId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('maintenance_logs').delete().eq('id', logId).eq('user_id', userId);
  }

  /// Obtiene una bitácora por ID.
  Future<MaintenanceLog?> getMaintenanceLogById(String logId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    try {
      final data = await _client
          .from('maintenance_logs')
          .select()
          .eq('id', logId)
          .eq('user_id', userId)
          .single();
      return MaintenanceLog.fromJson(data);
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST116') return null;
      rethrow;
    }
  }

  /// Sube una foto de bitácora al bucket de Storage y retorna el path relativo.
  ///
  /// A diferencia de la implementación anterior, ya no retorna una URL pública
  /// porque el bucket puede ser privado. En su lugar se guarda el path relativo
  /// (por ejemplo: `userId/logId/timestamp.jpg`) y luego se genera una signed
  /// URL al momento de mostrar la imagen mediante [getMaintenancePhotoUrl].
  Future<String?> uploadMaintenancePhoto(String logId, Uint8List bytes) async {
    final userId = _userId;
    if (userId == null) return null;

    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final storagePath = '$userId/$logId/$fileName';

    await _client.storage.from('maintenance_photos').uploadBinary(
      storagePath,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/jpeg'),
    );

    return storagePath;
  }

  /// Genera una URL firmada (signed URL) para una foto de bitácora.
  ///
  /// Mantiene compatibilidad con registros antiguos que almacenan la URL
  /// pública completa. Si [value] comienza con `http` se retorna tal cual;
  /// de lo contrario se asume que es un path relativo de Storage y se genera
  /// una signed URL válida por [expiresIn] segundos.
  ///
  /// El valor por defecto es de 1 hora (3600 segundos) para minimizar el
  /// riesgo en caso de que una URL firmada sea filtrada o compartida.
  Future<String> getMaintenancePhotoUrl(String value, {int expiresIn = 3600}) async {
    if (value.startsWith('http')) return value;

    return await _client.storage
        .from('maintenance_photos')
        .createSignedUrl(value, expiresIn);
  }

  // ==========================================================================
  // NOTIFICACIONES / RECORDATORIOS
  // ==========================================================================

  /// Stream de notificaciones del usuario actual.
  ///
  /// Si [onlyUnread] es true, solo retorna las no leídas.
  Stream<List<Notification>> getNotifications({bool onlyUnread = false}) {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('scheduled_at', ascending: false)
        .map((rows) {
      final notifications =
          rows.map((r) => Notification.fromJson(r)).toList();
      if (onlyUnread) {
        return notifications.where((n) => !n.isRead).toList();
      }
      return notifications;
    });
  }

  /// Crea una nueva notificación o recordatorio.
  Future<Notification> addNotification(Notification notification) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = notification.id ?? const Uuid().v4();

    await _client.from('notifications').insert({
      'id': id,
      'user_id': userId,
      'work_id': notification.workId,
      'quote_id': notification.quoteId,
      'title': notification.title,
      'description': notification.description,
      'type': notification.type.value,
      'scheduled_at': notification.scheduledAt.toIso8601String(),
      'is_read': false,
    });

    return notification.copyWith(id: id);
  }

  /// Marca una notificación como leída.
  Future<void> markNotificationAsRead(String notificationId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', userId);
  }

  /// Marca todas las notificaciones del usuario como leídas.
  Future<void> markAllNotificationsAsRead() async {
    final userId = _userId;
    if (userId == null) return;

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId);
  }

  /// Elimina una notificación.
  Future<void> deleteNotification(String notificationId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('notifications').delete().eq('id', notificationId).eq('user_id', userId);
  }

  /// Obtiene el conteo de notificaciones no leídas.
  Future<int> getUnreadCount() async {
    final userId = _userId;
    if (userId == null) return 0;

    final response = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);

    return response.length;
  }

  // ==========================================================================
  // STORAGE
  // ==========================================================================

  /// Sube el logo de la empresa al bucket público de Storage.
  ///
  /// Retorna la URL pública permanente del archivo subido.
  Future<String?> uploadLogo(Uint8List bytes) async {
    final userId = _userId;
    if (userId == null) return null;

    final storagePath = '$userId/logo_${DateTime.now().millisecondsSinceEpoch}.png';

    await _client.storage.from('logos').uploadBinary(
      storagePath,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png'),
    );

    return _client.storage.from('logos').getPublicUrl(storagePath);
  }

  /// Sube una firma digital al bucket público de Storage.
  ///
  /// Retorna un mapa con 'url' (pública) y 'path' (en storage).
  Future<Map<String, String>?> uploadSignature(String quoteId, Uint8List bytes) async {
    final userId = _userId;
    if (userId == null) return null;

    final storagePath = '$userId/$quoteId/signature_${DateTime.now().millisecondsSinceEpoch}.png';

    await _client.storage.from('signatures').uploadBinary(
      storagePath,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png'),
    );

    final publicUrl = _client.storage.from('signatures').getPublicUrl(storagePath);
    return {'url': publicUrl, 'path': storagePath};
  }

  // ==========================================================================
  // SUSCRIPCIÓN (Freemium)
  // ==========================================================================

  /// Verifica si el usuario tiene acceso a una feature.
  Future<bool> hasFeatureAccess(String feature) async {
    final userId = _userId;
    if (userId == null) return false;

    final result = await _client.rpc(
      'has_feature_access',
      params: {'p_user_id': userId, 'p_feature': feature},
    );
    return result as bool;
  }

  /// Verifica si puede crear más cotizaciones.
  Future<bool> canCreateQuote() async {
    final userId = _userId;
    if (userId == null) return false;

    final result = await _client.rpc(
      'can_create_quote',
      params: {'p_user_id': userId},
    );
    return result as bool;
  }

  /// Incrementa contador de cotizaciones.
  Future<void> incrementQuoteCounter() async {
    final userId = _userId;
    if (userId == null) return;

    await _client.rpc(
      'increment_quote_counter',
      params: {'p_user_id': userId},
    );
  }

  // ==========================================================================
  // FREEMIUM ENFORCEMENT
  // ==========================================================================

  /// Verifica si el usuario puede crear más clientes según su plan.
  Future<bool> canCreateClient() async {
    final userId = _userId;
    if (userId == null) return false;

    final profile = await getProfile();
    if (profile == null) return false;
    if (profile.isPaid) return true;

    final rows = await _client
        .from('clients')
        .select('id')
        .eq('user_id', userId);

    return (rows as List).length < profile.clientsLimit;
  }

  /// Verifica si el usuario puede crear más productos según su plan.
  Future<bool> canCreateProduct() async {
    final userId = _userId;
    if (userId == null) return false;

    final profile = await getProfile();
    if (profile == null) return false;
    if (profile.isPaid) return true;

    final rows = await _client
        .from('products')
        .select('id')
        .eq('user_id', userId);

    return (rows as List).length < profile.productsLimit;
  }

  /// Verifica si el usuario puede crear más obras según su plan.
  Future<bool> canCreateWork() async {
    final userId = _userId;
    if (userId == null) return false;

    final profile = await getProfile();
    if (profile == null) return false;
    if (profile.isPaid) return true;

    final rows = await _client
        .from('works')
        .select('id')
        .eq('user_id', userId);

    return (rows as List).length < profile.worksLimit;
  }

  /// Verifica si el usuario puede crear plantillas (solo Pro o Enterprise).
  Future<bool> canCreateTemplate() async {
    final profile = await getProfile();
    if (profile == null) return false;
    return profile.isPaid;
  }

  /// Verifica si el usuario puede crear más bitácoras según su plan.
  Future<bool> canCreateMaintenanceLog() async {
    final userId = _userId;
    if (userId == null) return false;

    final profile = await getProfile();
    if (profile == null) return false;
    if (profile.isPaid) return true;

    final rows = await _client
        .from('maintenance_logs')
        .select('id')
        .eq('user_id', userId);

    return (rows as List).length < profile.maintenanceLogsLimit;
  }

  /// Obtiene los conteos actuales de todos los recursos del usuario.
  ///
  /// Retorna un mapa con las claves: clients, products, works, maintenanceLogs, quotes.
  Future<Map<String, int>> getResourceCounts() async {
    final userId = _userId;
    if (userId == null) return {};

    final results = <String, int>{};

    try {
      final clientsRows = await _client.from('clients').select('id').eq('user_id', userId);
      results['clients'] = (clientsRows as List).length;
    } catch (_) {
      results['clients'] = 0;
    }

    try {
      final productsRows = await _client.from('products').select('id').eq('user_id', userId);
      results['products'] = (productsRows as List).length;
    } catch (_) {
      results['products'] = 0;
    }

    try {
      final worksRows = await _client.from('works').select('id').eq('user_id', userId);
      results['works'] = (worksRows as List).length;
    } catch (_) {
      results['works'] = 0;
    }

    try {
      final logsRows = await _client.from('maintenance_logs').select('id').eq('user_id', userId);
      results['maintenanceLogs'] = (logsRows as List).length;
    } catch (_) {
      results['maintenanceLogs'] = 0;
    }

    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final quotesRows = await _client
          .from('quotes')
          .select('id')
          .eq('user_id', userId)
          .gte('created_at', startOfMonth.toIso8601String());
      results['quotes'] = (quotesRows as List).length;
    } catch (_) {
      results['quotes'] = 0;
    }

    return results;
  }

  /// Refresca el perfil con los conteos actuales de recursos.
  ///
  /// Actualiza el [profileNotifier] con los valores de uso reales.
  Future<void> refreshProfileWithCounts() async {
    final profile = await getProfile();
    if (profile == null) return;

    final counts = await getResourceCounts();

    final updated = profile.copyWith(
      quotesUsedThisMonth: counts['quotes'] ?? profile.quotesUsedThisMonth,
    );

    profileNotifier.value = updated;
  }

  /// Actualiza el plan del usuario a 'pro' con vigencia de 30 días.
  ///
  /// Después del update, refresca el perfil para notificar a los listeners.
  Future<void> upgradePlan() async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final expiresAt = DateTime.now().add(const Duration(days: 30));

    await _client.from('profiles').update({
      'plan': 'pro',
      'plan_expires_at': expiresAt.toIso8601String(),
      'quotes_limit': 100,
      'clients_limit': 200,
      'products_limit': 500,
      'works_limit': 999999,
      'maintenance_logs_limit': 999999,
    }).eq('user_id', userId);

    // Refresca el perfil para notificar a los widgets.
    await getProfile();
  }

  /// Actualiza el plan del usuario a 'enterprise' con vigencia de 30 días.
  ///
  /// Después del update, refresca el perfil para notificar a los listeners.
  Future<void> upgradeToEnterprise() async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final expiresAt = DateTime.now().add(const Duration(days: 30));

    await _client.from('profiles').update({
      'plan': 'enterprise',
      'plan_expires_at': expiresAt.toIso8601String(),
      'quotes_limit': 999999,
      'clients_limit': 999999,
      'products_limit': 999999,
      'works_limit': 999999,
      'maintenance_logs_limit': 999999,
    }).eq('user_id', userId);

    // Refresca el perfil para notificar a los widgets.
    await getProfile();
  }

  /// Cancela la suscripción Pro o Enterprise del usuario, volviendo al plan Gratis.
  ///
  /// Restablece los límites por defecto y elimina la fecha de vencimiento.
  Future<void> cancelSubscription() async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    await _client.from('profiles').update({
      'plan': 'free',
      'plan_expires_at': null,
      'quotes_limit': 10,
      'clients_limit': 20,
      'products_limit': 30,
      'works_limit': 0,
      'maintenance_logs_limit': 0,
    }).eq('user_id', userId);

    // Refresca el perfil para notificar a los widgets.
    await getProfile();
  }

  // ==========================================================================
  // HELPERS PRIVADOS
  // ==========================================================================

  /// Inserta secciones, subsecciones e ítems de una cotización.
  Future<void> _insertQuoteSections(String quoteId, List<QuoteSection> sections) async {
    for (final section in sections) {
      final sectionId = const Uuid().v4();
      await _client.from('quote_sections').insert({
        'id': sectionId,
        'quote_id': quoteId,
        'name': section.name,
      });

      // Ítems directos de la sección
      for (final item in section.items) {
        await _client.from('quote_items').insert({
          'id': const Uuid().v4(),
          'quote_id': quoteId,
          'section_id': sectionId,
          'description': item.description,
          'unit_of_measure': item.unitOfMeasure,
          'quantity': item.quantity,
          'unit_price': item.unitPrice,
          'discount_percent': item.discountPercent,
        });
      }

      // Subsecciones
      for (final sub in section.subsections) {
        final subId = const Uuid().v4();
        await _client.from('quote_subsections').insert({
          'id': subId,
          'section_id': sectionId,
          'name': sub.name,
        });

        for (final item in sub.items) {
          await _client.from('quote_items').insert({
            'id': const Uuid().v4(),
            'quote_id': quoteId,
            'section_id': sectionId,
            'subsection_id': subId,
            'description': item.description,
            'unit_of_measure': item.unitOfMeasure,
            'quantity': item.quantity,
            'unit_price': item.unitPrice,
            'discount_percent': item.discountPercent,
          });
        }
      }
    }
  }

  // --------------------------------------------------------------------------
  // Mapeo de modelos desde JSON de Supabase (snake_case)
  // --------------------------------------------------------------------------

  CompanyProfile _mapToCompanyProfile(Map<String, dynamic> data) {
    return CompanyProfile(
      name: data['name'] as String? ?? '',
      rut: data['rut'] as String? ?? '',
      address: data['address'] as String? ?? '',
      giro: data['giro'] as String? ?? '',
      comuna: data['comuna'] as String? ?? '',
      city: data['city'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String? ?? '',
      logoUrl: data['logo_url'] as String?,
      localLogoPath: data['local_logo_path'] as String?,
      hasDigitalSignature: data['has_digital_signature'] as bool? ?? false,
      digitalSignaturePath: data['digital_signature_path'] as String?,
      digitalSignaturePassword: data['digital_signature_password'] as String?,
      plan: data['plan'] as String? ?? 'free',
      planExpiresAt: data['plan_expires_at'] != null
          ? DateTime.parse(data['plan_expires_at'] as String)
          : null,
      quotesUsedThisMonth: data['quotes_used_this_month'] as int? ?? 0,
      quotesLimit: data['quotes_limit'] as int? ?? 10,
      clientsLimit: data['clients_limit'] as int? ?? 20,
      productsLimit: data['products_limit'] as int? ?? 30,
      worksLimit: data['works_limit'] as int? ?? 0,
      maintenanceLogsLimit: data['maintenance_logs_limit'] as int? ?? 0,
    );
  }

  Client _mapToClient(Map<String, dynamic> data) {
    return Client(
      id: data['id'] as String?,
      name: data['name'] as String? ?? '',
      rut: data['rut'] as String?,
      giro: data['giro'] as String?,
      address: data['address'] as String? ?? '',
      comuna: data['comuna'] as String?,
      city: data['city'] as String?,
      phone: data['phone'] as String? ?? '',
      email: data['email'] as String?,
    );
  }

  Product _mapToProduct(Map<String, dynamic> data) {
    return Product(
      id: data['id'] as String?,
      code: data['code'] as String?,
      description: data['description'] as String? ?? '',
      unitOfMeasure: data['unit_of_measure'] as String? ?? '',
      priceWithVat: (data['price_with_vat'] as num?)?.toDouble() ?? 0.0,
      netPrice: (data['net_price'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Quote _mapToQuote(Map<String, dynamic> data) {
    // Nota: las secciones no vienen en el stream simple de quotes.
    // Para cotizaciones con secciones, usar getQuoteWithItems().
    return Quote(
      id: data['id'] as String?,
      folio: (data['folio'] as num?)?.toInt() ?? 0,
      workId: data['work_id'] as String?,
      clientId: data['client_id'] as String? ?? '',
      clientName: data['client_name_snapshot'] as String? ?? '',
      date: _parseDate(data['date']),
      validUntil: data['valid_until'] != null ? _parseDate(data['valid_until']) : null,
      status: QuoteStatus.fromString(data['status'] as String?),
      paymentConditions: data['payment_conditions'] as String?,
      notes: data['notes'] as String?,
      signatureStoragePath: data['signature_storage_path'] as String?,
      signaturePublicUrl: data['signature_public_url'] as String?,
      signedAt: data['signed_at'] != null ? DateTime.parse(data['signed_at'] as String) : null,
      sentAt: data['sent_at'] != null ? DateTime.parse(data['sent_at'] as String) : null,
      sentVia: data['sent_via'] as String?,
      isInvoiced: data['is_invoiced'] as bool? ?? false,
      invoiceId: data['invoice_id'] as String?,
      globalDiscountPercent: (data['global_discount_percent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Mapea una cotización con sus secciones, subsecciones e ítems cargados.
  Quote _mapToQuoteWithItems(Map<String, dynamic> data) {
    final sections = <QuoteSection>[];

    final rawSections = data['quote_sections'] as List<dynamic>?;
    if (rawSections != null) {
      for (final sectionData in rawSections) {
        final sectionMap = sectionData as Map<String, dynamic>;

        // Mapear ítems directos de la sección
        final sectionItems = <QuoteItem>[];
        final rawSectionItems = sectionMap['quote_items'] as List<dynamic>?;
        if (rawSectionItems != null) {
          for (final itemData in rawSectionItems) {
            if (itemData is Map<String, dynamic> && itemData['subsection_id'] == null) {
              sectionItems.add(_mapToQuoteItem(itemData));
            }
          }
        }

        // Mapear subsecciones con sus ítems
        final subsections = <QuoteSubsection>[];
        final rawSubsections = sectionMap['quote_subsections'] as List<dynamic>?;
        if (rawSubsections != null) {
          for (final subData in rawSubsections) {
            final subMap = subData as Map<String, dynamic>;

            final subItems = <QuoteItem>[];
            final rawSubItems = subMap['quote_items'] as List<dynamic>?;
            if (rawSubItems != null) {
              for (final itemData in rawSubItems) {
                if (itemData is Map<String, dynamic>) {
                  subItems.add(_mapToQuoteItem(itemData));
                }
              }
            }

            subsections.add(QuoteSubsection(
              name: subMap['name'] as String? ?? '',
              items: subItems,
            ));
          }
        }

        sections.add(QuoteSection(
          name: sectionMap['name'] as String? ?? '',
          items: sectionItems,
          subsections: subsections,
        ));
      }
    }

    final baseQuote = _mapToQuote(data);
    return Quote(
      id: baseQuote.id,
      folio: baseQuote.folio,
      workId: baseQuote.workId,
      clientId: baseQuote.clientId,
      clientName: baseQuote.clientName,
      date: baseQuote.date,
      validUntil: baseQuote.validUntil,
      status: baseQuote.status,
      sections: sections,
      paymentConditions: baseQuote.paymentConditions,
      notes: baseQuote.notes,
      signatureStoragePath: baseQuote.signatureStoragePath,
      signaturePublicUrl: baseQuote.signaturePublicUrl,
      signedAt: baseQuote.signedAt,
      sentAt: baseQuote.sentAt,
      sentVia: baseQuote.sentVia,
      isInvoiced: baseQuote.isInvoiced,
      invoiceId: baseQuote.invoiceId,
      globalDiscountPercent: baseQuote.globalDiscountPercent,
    );
  }

  /// Mapea un ítem de cotización desde JSON de Supabase.
  QuoteItem _mapToQuoteItem(Map<String, dynamic> data) {
    return QuoteItem(
      description: data['description'] as String? ?? '',
      unitOfMeasure: data['unit_of_measure'] as String? ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (data['unit_price'] as num?)?.toDouble() ?? 0.0,
      discountPercent: (data['discount_percent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  DateTime _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return DateTime.now();
  }

  // ==========================================================================
  // PLANTILLAS DE COTIZACIÓN
  // ==========================================================================

  /// Stream de plantillas de cotización del usuario actual.
  Stream<List<QuoteTemplate>> getQuoteTemplates() {
    final userId = _userId;
    if (userId == null) return Stream.value([]);

    return _client
        .from('quote_templates')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map((r) => QuoteTemplate.fromJson(r)).toList());
  }

  /// Guarda una nueva plantilla a partir de una cotización existente.
  Future<QuoteTemplate> saveQuoteTemplate(Quote quote, {String? templateName}) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final id = const Uuid().v4();
    final name = templateName ?? 'Plantilla ${quote.folio}';

    await _client.from('quote_templates').insert({
      'id': id,
      'user_id': userId,
      'name': name,
      'sections': quote.sections.map((s) => s.toMap()).toList(),
      'payment_conditions': quote.paymentConditions,
    });

    return QuoteTemplate(
      id: id,
      userId: userId,
      name: name,
      sections: quote.sections,
      paymentConditions: quote.paymentConditions,
      notes: quote.notes,
    );
  }

  /// Elimina una plantilla.
  Future<void> deleteQuoteTemplate(String templateId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');
    await _client.from('quote_templates').delete().eq('id', templateId).eq('user_id', userId);
  }

  // ==========================================================================
  // MÉTRICAS DEL DASHBOARD
  // ==========================================================================

  /// Obtiene métricas agregadas del dashboard: total facturado, cotizaciones firmadas, etc.
  Future<Map<String, dynamic>> getDashboardMetrics() async {
    final userId = _userId;
    if (userId == null) return {};

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0);

    // Total facturado este mes
    final billingResponse = await _client
        .from('billing_documents')
        .select('total_amount')
        .eq('user_id', userId)
        .eq('status', 'active')
        .gte('date', startOfMonth.toIso8601String().split('T').first)
        .lte('date', endOfMonth.toIso8601String().split('T').first);

    final totalInvoiced = (billingResponse as List<dynamic>)
        .fold<double>(0, (sum, r) => sum + ((r['total_amount'] as num?)?.toDouble() ?? 0));

    // Cotizaciones firmadas
    final signedResponse = await _client
        .from('quotes')
        .select('id')
        .eq('user_id', userId)
        .not('signed_at', 'is', null);

    final signedCount = (signedResponse as List<dynamic>).length;

    // Cotizaciones del mes actual
    final monthlyQuotesResponse = await _client
        .from('quotes')
        .select('id')
        .eq('user_id', userId)
        .gte('date', startOfMonth.toIso8601String().split('T').first)
        .lte('date', endOfMonth.toIso8601String().split('T').first);

    final monthlyQuotesCount = (monthlyQuotesResponse as List<dynamic>).length;

    return {
      'total_invoiced': totalInvoiced,
      'signed_quotes': signedCount,
      'monthly_quotes': monthlyQuotesCount,
    };
  }

  // ==========================================================================
  // PAGOS
  // ==========================================================================

  /// Registra un pago contra un documento de facturación.
  Future<Payment> addPayment(Payment payment) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final data = payment.toJson();
    data['user_id'] = userId;

    final response = await _client
        .from('payments')
        .insert(data)
        .select()
        .single();

    return Payment.fromJson(response);
  }

  /// Obtiene todos los pagos asociados a un documento de facturación.
  Future<List<Payment>> getPayments(String billingDocumentId) async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('payments')
          .select()
          .eq('user_id', userId)
          .eq('billing_document_id', billingDocumentId)
          .order('date', ascending: false);

      return (response as List<dynamic>)
          .map((r) => Payment.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error cargando pagos: $e');
      return [];
    }
  }

  /// Obtiene el total pagado para un documento de facturación.
  Future<double> getTotalPaid(String billingDocumentId) async {
    try {
      final response = await _client
          .from('payments')
          .select('amount')
          .eq('billing_document_id', billingDocumentId);

      double total = 0;
      for (final row in response as List<dynamic>) {
        total += (row['amount'] as num).toDouble();
      }
      return total;
    } catch (e) {
      return 0;
    }
  }

  // ==========================================================================
  // NOTAS DE CRÉDITO (DTE 61)
  // ==========================================================================

  /// Obtiene todas las notas de crédito del usuario.
  Future<List<CreditNote>> getCreditNotesList() async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('credit_notes')
          .select()
          .eq('user_id', userId)
          .order('date', ascending: false);

      return (response as List<dynamic>)
          .map((r) => CreditNote.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error cargando notas de crédito: $e');
      return [];
    }
  }

  /// Obtiene las notas de crédito asociadas a un cliente.
  Future<List<CreditNote>> getClientCreditNotes(String clientId) async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final rows = await _client
          .from('credit_notes')
          .select()
          .eq('user_id', userId)
          .order('date', ascending: false);

      final filtered = (rows as List).where((r) {
        try {
          final receiverData = r['receiver_data'] as Map<String, dynamic>?;
          return receiverData?['id'] == clientId;
        } catch (e) {
          return false;
        }
      }).toList();

      return filtered
          .map((r) => CreditNote.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error en getClientCreditNotes: $e');
      return [];
    }
  }

  /// Obtiene las notas de crédito asociadas a un documento de facturación específico.
  Future<List<CreditNote>> getCreditNotesForDocument(String documentId) async {
    final userId = _userId;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('credit_notes')
          .select()
          .eq('user_id', userId)
          .eq('original_document_id', documentId)
          .order('date', ascending: false);

      return (response as List<dynamic>)
          .map((r) => CreditNote.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error cargando NCs del documento: $e');
      return [];
    }
  }

  /// Obtiene el total pagado por un cliente en todos sus documentos de facturación.
  Future<double> getClientTotalPaid(String clientId) async {
    final userId = _userId;
    if (userId == null) return 0;

    try {
      final billingDocs = await getClientBillingDocuments(clientId);
      double total = 0;
      for (final doc in billingDocs) {
        total += await getTotalPaid(doc.id!);
      }
      return total;
    } catch (e) {
      debugPrint('Error calculando total pagado del cliente: $e');
      return 0;
    }
  }

  /// Obtiene el total facturado a un cliente (facturas + boletas).
  Future<double> getClientTotalBilled(String clientId) async {
    try {
      final docs = await getClientBillingDocuments(clientId);
      return docs.fold<double>(0, (sum, doc) => sum + doc.totalAmount);
    } catch (e) {
      return 0;
    }
  }

  /// Obtiene el total de notas de crédito emitidas a un cliente.
  Future<double> getClientTotalCreditNotes(String clientId) async {
    try {
      final creditNotes = await getClientCreditNotes(clientId);
      return creditNotes.fold<double>(0, (sum, cn) => sum + cn.totalAmount);
    } catch (e) {
      return 0;
    }
  }
}


