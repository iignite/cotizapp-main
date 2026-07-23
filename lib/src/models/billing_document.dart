import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote_item.dart';

/// Estados posibles de un documento de facturación.
///
/// En Chile, una factura/boleta electrónica nunca se "anula" ante el SII.
/// Para corregir un documento se emite una Nota de Crédito (DTE 61) que
/// lo referencia. Este enum solo existe para mantener retrocompatibilidad.
enum BillingDocumentStatus {
  /// Documento vigente y válido.
  active,
  /// [DEPRECATED] No usar. Las correcciones se hacen vía Nota de Crédito (DTE 61).
  cancelled,
}

/// Tipos de documentos tributarios electrónicos (DTE) soportados.
enum BillingDocumentType {
  /// Factura Electrónica (DTE 33)
  invoice,
  /// Boleta Electrónica (DTE 39)
  receipt,
  /// Nota de Crédito Electrónica (DTE 61)
  creditNote,
}

/// Representa un documento tributario (Factura o Boleta) generado a partir de una cotización.
///
/// Almacena snapshots del emisor y receptor para preservar el estado histórico
/// en caso de que los datos cambien posteriormente.
class BillingDocument {
  /// ID único en Supabase.
  final String? id;

  /// Folio numérico del documento (único por usuario y tipo).
  final int folio;

  /// Tipo de documento: factura o boleta.
  final BillingDocumentType type;

  /// Estado del documento: activo.
  ///
  /// En Chile los DTE no se anulan; se corrigen vía Nota de Crédito (DTE 61).
  final BillingDocumentStatus status;

  /// Fecha de emisión del documento.
  final DateTime date;

  /// ID de la cotización asociada (puede ser nulo si se crea sin cotización).
  final String? quoteId;

  /// ID de la obra/proyecto asociada (propagada desde la cotización).
  final String? workId;

  /// Nombre de la obra al momento de emitir (snapshot).
  final String? workName;

  /// Datos del emisor snapshot al momento de emitir.
  final CompanyProfile emitter;

  /// Datos del receptor snapshot al momento de emitir.
  final Client receiver;

  /// Ítems incluidos en el documento.
  final List<QuoteItem> items;

  /// Monto neto (sin IVA).
  final double netAmount;

  /// Monto de IVA (19%).
  final double ivaAmount;

  /// Monto total (neto + IVA).
  final double totalAmount;

  /// Indica si el documento tiene firma digital (mock TED).
  final bool isSigned;

  /// Fecha de firma digital.
  final DateTime? signedAt;

  /// [DEPRECATED] No usar. Las anulaciones se hacen vía Nota de Crédito.
  final DateTime? cancelledAt;

  /// [DEPRECATED] No usar. Las anulaciones se hacen vía Nota de Crédito.
  final String? cancelReason;

  /// [DEPRECATED] No usar. Las anulaciones se hacen vía Nota de Crédito.
  final String? creditNoteId;

  /// Condición de pago: contado, 15, 30, 45 o 60 días.
  final int paymentDays;

  /// Crea un nuevo documento de facturación.
  BillingDocument({
    this.id,
    required this.folio,
    required this.type,
    this.status = BillingDocumentStatus.active,
    required this.date,
    this.quoteId,
    this.workId,
    this.workName,
    required this.emitter,
    required this.receiver,
    required this.items,
    required this.netAmount,
    required this.ivaAmount,
    required this.totalAmount,
    this.isSigned = false,
    this.signedAt,
    this.cancelledAt,
    this.cancelReason,
    this.creditNoteId,
    this.paymentDays = 0,
  });

  /// Nombre legible del tipo de documento.
  String get typeName {
    switch (type) {
      case BillingDocumentType.invoice:
        return 'FACTURA ELECTRÓNICA';
      case BillingDocumentType.receipt:
        return 'BOLETA ELECTRÓNICA';
      case BillingDocumentType.creditNote:
        return 'NOTA DE CRÉDITO ELECTRÓNICA';
    }
  }

  /// Código SII del tipo de documento.
  int get sIICode {
    switch (type) {
      case BillingDocumentType.invoice:
        return 33;
      case BillingDocumentType.receipt:
        return 39;
      case BillingDocumentType.creditNote:
        return 61;
    }
  }

  /// Siempre retorna false.
  ///
  /// En Chile un DTE no se anula; las correcciones son Notas de Crédito (DTE 61)
  /// que son documentos independientes. Para saber si un documento tiene NCs
  /// asociadas, consultar la tabla [credit_notes] por [originalDocumentId].
  bool get isCancelled => false;

  /// Etiqueta de la condición de pago.
  String get paymentConditionLabel {
    if (paymentDays == 0) return 'Contado';
    return '$paymentDays días';
  }

  /// Fecha de vencimiento según condición de pago.
  DateTime get dueDate => date.add(Duration(days: paymentDays));

  /// Crea un [BillingDocument] a partir de un registro de Supabase.
  factory BillingDocument.fromJson(Map<String, dynamic> json) {
    final emitterJson = json['emitter_data'];
    final receiverJson = json['receiver_data'];
    final itemsJson = json['items'] as List<dynamic>? ?? [];

    return BillingDocument(
      id: json['id'] as String?,
      folio: json['folio'] as int,
      type: _parseType(json['type'] as String),
      status: _parseStatus(json['status'] as String? ?? 'active'),
      date: DateTime.parse(json['date'] as String),
      quoteId: json['quote_id'] as String?,
      workId: json['work_id'] as String?,
      workName: json['work_name'] as String?,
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
      isSigned: json['is_signed'] as bool? ?? false,
      signedAt: json['signed_at'] != null
          ? DateTime.parse(json['signed_at'] as String)
          : null,
      cancelledAt: json['cancelled_at'] != null
          ? DateTime.parse(json['cancelled_at'] as String)
          : null,
      cancelReason: json['cancel_reason'] as String?,
      creditNoteId: json['credit_note_id'] as String?,
      paymentDays: json['payment_days'] as int? ?? 0,
    );
  }

  /// Convierte el documento a un [Map] para insertar/actualizar en Supabase.
  Map<String, dynamic> toJson() {
    return {
      'folio': folio,
      'type': type.name,
      'status': status.name,
      'date': date.toIso8601String().split('T').first,
      'quote_id': quoteId,
      'work_id': workId,
      'work_name': workName,
      'emitter_data': emitter.toJson(),
      'receiver_data': receiver.toJson(),
      'items': items.map((e) => e.toMap()).toList(),
      'net_amount': netAmount,
      'iva_amount': ivaAmount,
      'total_amount': totalAmount,
      'is_signed': isSigned,
      'signed_at': signedAt?.toIso8601String(),
      'payment_days': paymentDays,
    };
  }

  /// Crea una copia con campos modificados.
  BillingDocument copyWith({
    String? id,
    int? folio,
    BillingDocumentType? type,
    BillingDocumentStatus? status,
    DateTime? date,
    String? quoteId,
    String? workId,
    String? workName,
    CompanyProfile? emitter,
    Client? receiver,
    List<QuoteItem>? items,
    double? netAmount,
    double? ivaAmount,
    double? totalAmount,
    bool? isSigned,
    DateTime? signedAt,
    DateTime? cancelledAt,
    String? cancelReason,
    String? creditNoteId,
    int? paymentDays,
  }) {
    return BillingDocument(
      id: id ?? this.id,
      folio: folio ?? this.folio,
      type: type ?? this.type,
      status: status ?? this.status,
      date: date ?? this.date,
      quoteId: quoteId ?? this.quoteId,
      workId: workId ?? this.workId,
      workName: workName ?? this.workName,
      emitter: emitter ?? this.emitter,
      receiver: receiver ?? this.receiver,
      items: items ?? this.items,
      netAmount: netAmount ?? this.netAmount,
      ivaAmount: ivaAmount ?? this.ivaAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      isSigned: isSigned ?? this.isSigned,
      signedAt: signedAt ?? this.signedAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      cancelReason: cancelReason ?? this.cancelReason,
      creditNoteId: creditNoteId ?? this.creditNoteId,
      paymentDays: paymentDays ?? this.paymentDays,
    );
  }

  static BillingDocumentType _parseType(String value) {
    switch (value) {
      case 'invoice':
        return BillingDocumentType.invoice;
      case 'receipt':
        return BillingDocumentType.receipt;
      case 'credit_note':
        return BillingDocumentType.creditNote;
      default:
        return BillingDocumentType.invoice;
    }
  }

  static BillingDocumentStatus _parseStatus(String value) {
    // En Chile un DTE nunca está "cancelled": las correcciones son NCs (DTE 61).
    // Mapeamos 'cancelled' → 'active' para retrocompatibilidad con datos antiguos.
    return BillingDocumentStatus.active;
  }
}
