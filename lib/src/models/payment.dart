/// Representa un pago registrado contra un documento de facturación.
///
/// Permite llevar control histórico de pagos parciales o totales realizados
/// por los clientes sobre facturas o boletas emitidas.
class Payment {
  /// ID único en Supabase.
  final String? id;

  /// ID del billing_document asociado a este pago.
  final String billingDocumentId;

  /// ID de la cotización asociada (opcional).
  final String? quoteId;

  /// ID de la obra asociada (opcional).
  final String? workId;

  /// Monto del pago en CLP.
  final double amount;

  /// Fecha en que se registró el pago.
  final DateTime date;

  /// Método de pago utilizado.
  final String method;

  /// Referencia o número de comprobante.
  final String? reference;

  /// Notas adicionales del pago.
  final String? notes;

  /// Fecha de creación en Supabase.
  final DateTime? createdAt;

  /// Crea un nuevo registro de pago.
  Payment({
    this.id,
    required this.billingDocumentId,
    this.quoteId,
    this.workId,
    required this.amount,
    required this.date,
    required this.method,
    this.reference,
    this.notes,
    this.createdAt,
  });

  /// Métodos de pago disponibles.
  static const paymentMethods = [
    'Transferencia',
    'Efectivo',
    'Débito',
    'Crédito',
    'Cheque',
    'Depósito',
    'Otro',
  ];

  /// Crea un [Payment] a partir de un registro de Supabase.
  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      id: json['id'] as String?,
      billingDocumentId: json['billing_document_id'] as String,
      quoteId: json['quote_id'] as String?,
      workId: json['work_id'] as String?,
      amount: (json['amount'] as num).toDouble(),
      date: DateTime.parse(json['date'] as String),
      method: json['method'] as String? ?? '',
      reference: json['reference'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convierte el pago a un [Map] para insertar/actualizar en Supabase.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'billing_document_id': billingDocumentId,
      'quote_id': quoteId,
      'work_id': workId,
      'amount': amount,
      'date': date.toIso8601String(),
      'method': method,
      'reference': reference,
      'notes': notes,
    };
  }
}
