import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_section.dart';

/// Estados posibles de una cotización en su ciclo de vida.
enum QuoteStatus {
  draft('draft'),
  sent('sent'),
  accepted('accepted'),
  rejected('rejected'),
  expired('expired');

  final String value;
  const QuoteStatus(this.value);

  factory QuoteStatus.fromString(String? s) {
    return QuoteStatus.values.firstWhere(
      (e) => e.value == s,
      orElse: () => QuoteStatus.draft,
    );
  }
}

/// Representa una cotización completa en el sistema.
///
/// Contiene la información del cliente, fecha, secciones, ítems y totales calculados.
class Quote {
  /// Identificador único de la cotización.
  final String? id;

  /// Número correlativo de la cotización.
  final int folio;

  /// ID de la obra asociada (opcional).
  final String? workId;

  /// ID del cliente asociado.
  final String clientId;

  /// Nombre del cliente (denormalizado para visualización rápida).
  final String clientName;

  /// Fecha de emisión de la cotización.
  final DateTime date;

  /// Fecha de vencimiento de la cotización.
  final DateTime? validUntil;

  /// Estado actual de la cotización.
  final QuoteStatus status;

  /// Lista de secciones que componen la cotización.
  final List<QuoteSection> sections;

  /// Condiciones de pago acordadas (opcional).
  final String? paymentConditions;

  /// Observaciones o notas adicionales (opcional).
  final String? notes;

  /// Ruta interna de la firma en Storage.
  String? signatureStoragePath;

  /// URL firmada de la firma.
  final String? signaturePublicUrl;

  /// Fecha y hora en la que se firmó el contrato.
  final DateTime? signedAt;

  /// Fecha y hora en que se envió la cotización.
  final DateTime? sentAt;

  /// Canal por el que se envió: 'email', 'whatsapp', 'link'.
  final String? sentVia;

  /// Si ya fue facturada.
  final bool isInvoiced;

  /// ID del documento de facturación asociado.
  final String? invoiceId;

  /// Porcentaje de descuento global aplicado al subtotal.
  final double globalDiscountPercent;

  /// Crea una nueva instancia de [Quote].
  ///
  /// Soporta una lista de [sections] o una lista de [items] (para compatibilidad heredada,
  /// los cuales se envolverán en una sección 'General').
  Quote({
    this.id,
    required this.folio,
    this.workId,
    required this.clientId,
    required this.clientName,
    required this.date,
    this.validUntil,
    this.status = QuoteStatus.draft,
    List<QuoteSection>? sections,
    List<QuoteItem>? items,
    this.paymentConditions,
    this.notes,
    String? signatureUrl,
    this.signatureStoragePath,
    this.signaturePublicUrl,
    this.signedAt,
    this.sentAt,
    this.sentVia,
    this.isInvoiced = false,
    this.invoiceId,
    this.globalDiscountPercent = 0.0,
  }) : sections = sections ??
            (items != null
                ? [QuoteSection(name: 'General', items: items)]
                : []) {
    // Compatibilidad: si pasan signatureUrl pero no signatureStoragePath,
    // usar signatureUrl como signatureStoragePath
    if (signatureUrl != null && signatureStoragePath == null) {
      signatureStoragePath = signatureUrl;
    }
  }

  /// Obtiene una lista plana de todos los [QuoteItem] contenidos en todas las secciones y subsecciones.
  List<QuoteItem> get items {
    final sectionItems = sections.expand((section) => section.items);
    final subsectionItems = sections.expand(
      (section) => section.subsections.expand((sub) => sub.items),
    );
    return [...sectionItems, ...subsectionItems];
  }

  /// Calcula el subtotal neto de la cotización sumando el subtotal de todas las secciones
  /// y aplicando el descuento global si existe.
  double get subtotal {
    final rawSubtotal = sections.fold(
        0.0, (accumulator, section) => accumulator + section.subtotal);
    return rawSubtotal * (1 - globalDiscountPercent / 100);
  }

  /// Calcula el impuesto (IVA 19%) sobre el subtotal.
  double get tax {
    // Asumiendo IVA fijo de 19% (Chile)
    return subtotal * 0.19;
  }

  /// Calcula el monto total de la cotización (subtotal + impuestos).
  double get total {
    return subtotal + tax;
  }

  /// Crea una instancia de [Quote] a partir de un mapa JSON (Supabase/Postgres).
  ///
  /// Maneja la transición desde el formato antiguo (lista simple de items) al nuevo (secciones).
  factory Quote.fromJson(Map<String, dynamic> json) {
    final List<QuoteSection> sections = [];
    
    // Verifica si existe la estructura nueva de secciones
    if (json['sections'] != null) {
      final rawSections = json['sections'];
      if (rawSections is Iterable) {
        for (final section in rawSections) {
          if (section is Map) {
            sections.add(
              QuoteSection.fromMap(Map<String, dynamic>.from(section)),
            );
          }
        }
      }
    } 
    // Compatibilidad con estructura antigua de items
    else {
      final rawItems = json['items'];
      final List<QuoteItem> items = [];
      if (rawItems is Iterable) {
        for (final item in rawItems) {
          if (item is Map) {
            items.add(QuoteItem.fromMap(Map<String, dynamic>.from(item)));
          }
        }
      }
      if (items.isNotEmpty) {
        sections.add(QuoteSection(name: 'General', items: items));
      }
    }

    final paymentRaw = json['paymentConditions'] ?? json['condicionesPago'];
    final payment = _stringValue(paymentRaw, fallback: '').trim();
    final notesRaw = json['notes'] ?? json['observaciones'];
    final notes = _stringValue(notesRaw, fallback: '').trim();

    return Quote(
      id: json['id'] as String?,
      folio: (json['folio'] as num?)?.toInt() ?? 0,
      workId: json['work_id'] as String?,
      clientId: _stringValue(json['client_id'] ?? json['clientId']),
      clientName: _stringValue(
        json['client_name_snapshot'] ?? json['clientName'] ?? json['clienteNombre'] ?? json['cliente'] ?? '',
      ),
      date: _parseDate(json['date']),
      validUntil: json['valid_until'] != null ? _parseDate(json['valid_until']) : null,
      status: QuoteStatus.fromString(json['status'] as String?),
      sections: sections,
      paymentConditions: payment.isEmpty ? null : payment,
      notes: notes.isEmpty ? null : notes,
      signatureStoragePath: json['signature_storage_path'] as String? ?? json['signatureUrl'] as String?,
      signaturePublicUrl: json['signature_public_url'] as String?,
      signedAt: json['signed_at'] != null ? _parseDate(json['signed_at']) : null,
      sentAt: json['sent_at'] != null ? _parseDate(json['sent_at']) : null,
      sentVia: json['sent_via'] as String?,
      isInvoiced: json['is_invoiced'] as bool? ?? false,
      invoiceId: json['invoice_id'] as String?,
      globalDiscountPercent: (json['global_discount_percent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Crea una copia de la instancia actual con algunos campos modificados.
  Quote copyWith({
    String? id,
    int? folio,
    String? workId,
    String? clientId,
    String? clientName,
    DateTime? date,
    DateTime? validUntil,
    QuoteStatus? status,
    List<QuoteSection>? sections,
    String? paymentConditions,
    String? notes,
    String? signatureStoragePath,
    String? signaturePublicUrl,
    DateTime? signedAt,
    DateTime? sentAt,
    String? sentVia,
    bool? isInvoiced,
    String? invoiceId,
    double? globalDiscountPercent,
  }) {
    return Quote(
      id: id ?? this.id,
      folio: folio ?? this.folio,
      workId: workId ?? this.workId,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      date: date ?? this.date,
      validUntil: validUntil ?? this.validUntil,
      status: status ?? this.status,
      sections: sections ?? this.sections,
      paymentConditions: paymentConditions ?? this.paymentConditions,
      notes: notes ?? this.notes,
      signatureStoragePath: signatureStoragePath ?? this.signatureStoragePath,
      signaturePublicUrl: signaturePublicUrl ?? this.signaturePublicUrl,
      signedAt: signedAt ?? this.signedAt,
      sentAt: sentAt ?? this.sentAt,
      sentVia: sentVia ?? this.sentVia,
      isInvoiced: isInvoiced ?? this.isInvoiced,
      invoiceId: invoiceId ?? this.invoiceId,
      globalDiscountPercent: globalDiscountPercent ?? this.globalDiscountPercent,
    );
  }

  /// Convierte la instancia de [Quote] a un [Map] para ser guardado en Supabase.
  ///
  /// Incluye campos calculados (subtotal, tax, total) para facilitar consultas y reportes.
  Map<String, dynamic> toJson() {
    return {
      'folio': folio,
      'work_id': workId,
      'client_id': clientId,
      'client_name_snapshot': clientName,
      'date': date.toIso8601String().split('T').first,
      'valid_until': validUntil?.toIso8601String().split('T').first,
      'status': status.value,
      'sections': sections.map((section) => section.toMap()).toList(),
      'payment_conditions': paymentConditions,
      'notes': notes,
      'signature_storage_path': signatureStoragePath,
      'signature_public_url': signaturePublicUrl,
      'signed_at': signedAt?.toIso8601String(),
      'sent_at': sentAt?.toIso8601String(),
      'sent_via': sentVia,
      'is_invoiced': isInvoiced,
      'invoice_id': invoiceId,
      'global_discount_percent': globalDiscountPercent,
      // Totales calculados
      'subtotal': subtotal,
      'tax': tax,
      'total': total,
    };
  }

  // ==========================================================================
  // COMPATIBILIDAD HACIA ATRÁS (mientras se migra el resto de la app)
  // ==========================================================================

  /// Alias de compatibilidad para código que usa `signatureUrl`.
  String? get signatureUrl => signatureStoragePath ?? signaturePublicUrl;

  /// Alias de compatibilidad para código que usa `fromFirestore`.
  factory Quote.fromFirestore(Map<String, dynamic> json, String documentId) {
    return Quote.fromJson({...json, 'id': documentId});
  }

  /// Alias de compatibilidad para código que usa `toFirestore`.
  Map<String, dynamic> toFirestore() => toJson();
}

/// Convierte un valor a [String] de forma segura.
String _stringValue(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

/// Intenta parsear una fecha desde un [String] ISO de Postgres o un objeto [DateTime].
DateTime _parseDate(dynamic value) {
  if (value is DateTime) return value;
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return parsed;
  }
  return DateTime.now();
}
