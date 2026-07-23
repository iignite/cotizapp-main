import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servicio de facturación electrónica basado en Supabase.
///
/// Gestiona la emisión de facturas (DTE 33), boletas (DTE 39), notas de crédito
/// y el historial de documentos tributarios. Todo opera sobre PostgreSQL con RLS.
class BillingService {
  final SupabaseClient _client = Supabase.instance.client;

  String? get _userId => _client.auth.currentUser?.id;

  /// Genera el siguiente folio para facturas, boletas o notas de crédito.
  Future<int> _getNextFolio(BillingDocumentType type) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final docType = type == BillingDocumentType.invoice
        ? 'invoices'
        : type == BillingDocumentType.receipt
            ? 'receipts'
            : 'credit_notes';
    final result = await _client.rpc(
      'get_next_folio',
      params: {'p_user_id': userId, 'p_doc_type': docType},
    );
    return result as int;
  }

  /// Emite un documento tributario (factura o boleta) a partir de una cotización.
  ///
  /// Actualiza automáticamente la cotización marcándola como facturada.
  /// Lanza una excepción si la cotización ya tiene un documento activo (trigger SQL).
  Future<BillingDocument> createDocumentFromQuote({
    required Quote quote,
    required BillingDocumentType type,
    required CompanyProfile emitter,
    required Client receiver,
    int paymentDays = 0,
  }) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final folio = await _getNextFolio(type);
    final items = quote.items;
    final netAmount = quote.subtotal;
    final ivaAmount = quote.tax;
    final totalAmount = quote.total;

    final doc = BillingDocument(
      folio: folio,
      type: type,
      date: DateTime.now(),
      quoteId: quote.id,
      workId: quote.workId,
      workName: quote.workId != null ? await _resolveWorkName(quote.workId!) : null,
      emitter: emitter,
      receiver: receiver,
      items: items,
      netAmount: netAmount,
      ivaAmount: ivaAmount,
      totalAmount: totalAmount,
      paymentDays: paymentDays,
    );

    final insertData = doc.toJson();
    insertData['user_id'] = userId;

    final response = await _client
        .from('billing_documents')
        .insert(insertData)
        .select()
        .single();

    final created = BillingDocument.fromJson(response);

    // Actualizar cotización como facturada y aceptada
    await _client.from('quotes').update({
      'is_invoiced': true,
      'invoice_id': created.id,
      'status': 'accepted',
    }).eq('id', quote.id!);

    return created;
  }

  /// Obtiene el listado de documentos tributarios del usuario.
  ///
  /// Si [type] es null, retorna facturas y boletas ordenadas por fecha descendente.
  Future<List<BillingDocument>> getDocuments({BillingDocumentType? type}) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    var query = _client
        .from('billing_documents')
        .select()
        .eq('user_id', userId);

    if (type != null) {
      query = query.eq('type', type.name);
    }

    final response = await query.order('date', ascending: false);
    return (response as List<dynamic>)
        .map((r) => BillingDocument.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// Obtiene un documento por su ID.
  Future<BillingDocument?> getDocumentById(String id) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final response = await _client
        .from('billing_documents')
        .select()
        .eq('id', id)
        .eq('user_id', userId)
        .maybeSingle();

    if (response == null) return null;
    return BillingDocument.fromJson(response);
  }

  /// Emite una Nota de Crédito Electrónica (DTE 61) que corrige total o
  /// parcialmente un documento de facturación existente.
  ///
  /// En la legislación chilena, la Nota de Crédito es un documento independiente
  /// que referencia al original. El documento original **no** se modifica;
  /// permanece vigente. La cotización asociada se libera para permitir refacturar.
  ///
  /// [originalDocument] es el BillingDocument que se corrige.
  /// [items] son los ítems que incluye la NC (subset para NC parcial, todos para total).
  /// [reason] es la glosa obligatoria requerida por normativa SII.
  Future<CreditNote> createCreditNote({
    required BillingDocument originalDocument,
    required List<QuoteItem> items,
    required String reason,
  }) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    if (items.isEmpty) {
      throw Exception('La nota de crédito debe incluir al menos un ítem');
    }

    if (reason.trim().isEmpty) {
      throw Exception('Debe indicar un motivo para la nota de crédito');
    }

    // Calcular montos de la NC (no necesariamente iguales al original para NC parcial)
    final netAmount = items.fold<double>(
        0, (sum, item) => sum + (item.quantity * item.unitPrice));
    final discountAmount = items.fold<double>(
        0, (sum, item) => sum + (item.quantity * item.unitPrice * item.discountPercent / 100));
    final ncNetAmount = netAmount - discountAmount;
    final ncIvaAmount = ncNetAmount * 0.19;
    final ncTotalAmount = ncNetAmount + ncIvaAmount;

    // Generar folio para nota de crédito (counter credit_notes)
    final folio = await _getNextFolio(BillingDocumentType.creditNote);

    final creditNote = CreditNote(
      folio: folio,
      originalDocumentId: originalDocument.id!,
      originalFolio: originalDocument.folio,
      originalDocumentType: originalDocument.type.name,
      date: DateTime.now(),
      emitter: originalDocument.emitter,
      receiver: originalDocument.receiver,
      items: items,
      netAmount: ncNetAmount,
      ivaAmount: ncIvaAmount,
      totalAmount: ncTotalAmount,
      cancelReason: reason.trim(),
    );

    final creditData = creditNote.toJson();
    creditData['user_id'] = userId;

    final creditResponse = await _client
        .from('credit_notes')
        .insert(creditData)
        .select()
        .single();

    final createdCredit = CreditNote.fromJson(creditResponse);

    // Liberar cotización para que pueda facturarse nuevamente
    if (originalDocument.quoteId != null) {
      await _client.from('quotes').update({
        'is_invoiced': false,
        'invoice_id': null,
      }).eq('id', originalDocument.quoteId!);
    }

    return createdCredit;
  }

  /// Obtiene todas las notas de crédito del usuario.
  Future<List<CreditNote>> getCreditNotes() async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final response = await _client
        .from('credit_notes')
        .select()
        .eq('user_id', userId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map((r) => CreditNote.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// Obtiene las notas de crédito asociadas a un documento de facturación.
  Future<List<CreditNote>> getCreditNotesForDocument(String documentId) async {
    final userId = _userId;
    if (userId == null) return [];

    final response = await _client
        .from('credit_notes')
        .select()
        .eq('user_id', userId)
        .eq('original_document_id', documentId)
        .order('date', ascending: false);

    return (response as List<dynamic>)
        .map((r) => CreditNote.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  /// Obtiene una nota de crédito por su ID.
  Future<CreditNote?> getCreditNoteById(String id) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final response = await _client
        .from('credit_notes')
        .select()
        .eq('id', id)
        .eq('user_id', userId)
        .maybeSingle();

    if (response == null) return null;
    return CreditNote.fromJson(response);
  }

  /// Verifica si una cotización ya tiene un documento de facturación activo.
  Future<bool> hasActiveDocument(String quoteId) async {
    final userId = _userId;
    if (userId == null) throw Exception('Usuario no autenticado');

    final response = await _client
        .from('billing_documents')
        .select('id')
        .eq('quote_id', quoteId)
        .eq('status', 'active')
        .maybeSingle();

    return response != null;
  }

  /// Resuelve el nombre de una obra desde su ID.
  Future<String?> _resolveWorkName(String workId) async {
    try {
      final response = await _client
          .from('works')
          .select('name')
          .eq('id', workId)
          .maybeSingle();
      if (response != null) {
        return response['name'] as String?;
      }
    } catch (_) {}
    return null;
  }
}
