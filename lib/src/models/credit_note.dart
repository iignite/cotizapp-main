import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote_item.dart';

/// Representa una Nota de Crédito Electrónica (DTE 61) que corrige total o
/// parcialmente un documento de facturación (Factura DTE 33 o Boleta DTE 39).
///
/// En la legislación chilena, una Nota de Crédito es el mecanismo oficial para
/// corregir montos, anular facturas o ajustar diferencias. Es un documento
/// independiente con su propio folio, TED y formato SII. El documento original
/// **no** se modifica; permanece vigente en el sistema.
class CreditNote {
  /// ID único en Supabase.
  final String? id;

  /// Folio numérico de la nota de crédito (serie credit_notes).
  final int folio;

  /// ID del documento de facturación original que se corrige.
  final String originalDocumentId;

  /// Folio del documento original (para mostrar sin hacer JOIN).
  final int? originalFolio;

  /// Tipo del documento original (invoice o receipt).
  final String? originalDocumentType;

  /// Fecha de emisión.
  final DateTime date;

  /// Datos del emisor snapshot.
  final CompanyProfile emitter;

  /// Datos del receptor snapshot.
  final Client receiver;

  /// Ítems que se corrigen (puede ser un subset del documento original para NC parcial).
  final List<QuoteItem> items;

  /// Monto neto (sin IVA) de la nota de crédito.
  final double netAmount;

  /// Monto de IVA (19%) de la nota de crédito.
  final double ivaAmount;

  /// Monto total (neto + IVA) de la nota de crédito.
  final double totalAmount;

  /// Motivo de la nota de crédito (glosa, requerido por normativa SII).
  final String cancelReason;

  /// Timbre Electrónico mock (TED XML).
  final String? tedXml;

  /// Crea una nueva nota de crédito.
  CreditNote({
    this.id,
    required this.folio,
    required this.originalDocumentId,
    this.originalFolio,
    this.originalDocumentType,
    required this.date,
    required this.emitter,
    required this.receiver,
    required this.items,
    required this.netAmount,
    required this.ivaAmount,
    required this.totalAmount,
    required this.cancelReason,
    this.tedXml,
  });

  /// Código SII: 61 para Nota de Crédito Electrónica.
  int get sIICode => 61;

  /// Nombre legible del tipo de documento.
  String get typeName => 'NOTA DE CRÉDITO ELECTRÓNICA';

  /// Crea una [CreditNote] a partir de un registro de Supabase.
  factory CreditNote.fromJson(Map<String, dynamic> json) {
    final emitterJson = json['emitter_data'];
    final receiverJson = json['receiver_data'];
    final itemsJson = json['items'] as List<dynamic>? ?? [];

    return CreditNote(
      id: json['id'] as String?,
      folio: json['folio'] as int,
      originalDocumentId: json['original_document_id'] as String,
      originalFolio: json['original_folio'] as int?,
      originalDocumentType: json['original_document_type'] as String?,
      date: DateTime.parse(json['date'] as String),
      emitter: CompanyProfile.fromJson(
        emitterJson is Map<String, dynamic>
            ? emitterJson
            : <String, dynamic>{},
      ),
      receiver: Client.fromJson(
        receiverJson is Map<String, dynamic>
            ? receiverJson
            : <String, dynamic>{},
      ),
      items: itemsJson.map((e) => QuoteItem.fromMap(e as Map<String, dynamic>)).toList(),
      netAmount: (json['net_amount'] as num).toDouble(),
      ivaAmount: (json['iva_amount'] as num).toDouble(),
      totalAmount: (json['total_amount'] as num).toDouble(),
      cancelReason: json['cancel_reason'] as String? ?? '',
      tedXml: json['ted_xml'] as String?,
    );
  }

  /// Convierte la nota de crédito a un [Map] para insertar en Supabase.
  Map<String, dynamic> toJson() {
    return {
      'folio': folio,
      'original_document_id': originalDocumentId,
      'original_folio': originalFolio,
      'original_document_type': originalDocumentType,
      'date': date.toIso8601String().split('T').first,
      'emitter_data': emitter.toJson(),
      'receiver_data': receiver.toJson(),
      'items': items.map((e) => e.toMap()).toList(),
      'net_amount': netAmount,
      'iva_amount': ivaAmount,
      'total_amount': totalAmount,
      'cancel_reason': cancelReason,
      'ted_xml': tedXml,
    };
  }
}
