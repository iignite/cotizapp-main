/// Representa un producto o servicio disponible para cotizar.
class Product {
  /// Identificador único del producto en la base de datos.
  final String? id;

  /// Código interno o de referencia del producto (opcional).
  final String? code;

  /// Descripción detallada del producto o servicio.
  final String description;

  /// Unidad de medida (ej. 'Unidad', 'Metro', 'Kg').
  final String unitOfMeasure;

  /// Precio de venta incluyendo el Impuesto al Valor Agregado (IVA).
  final double priceWithVat;

  /// Precio neto del producto (sin IVA).
  final double netPrice;

  /// Crea una nueva instancia de [Product].
  Product({
    this.id,
    this.code,
    required this.description,
    required this.unitOfMeasure,
    required this.priceWithVat,
    required this.netPrice,
  });

  /// Alias de compatibilidad para código que usa `fromFirestore`.
  factory Product.fromFirestore(Map<String, dynamic> json, String documentId) {
    return Product(
      id: documentId,
      code: json['code'] as String?,
      description: json['description'] as String,
      unitOfMeasure: json['unitOfMeasure'] as String? ?? '',
      priceWithVat: (json['priceWithVat'] as num? ?? 0).toDouble(),
      netPrice: (json['netPrice'] as num? ?? 0).toDouble(),
    );
  }

  /// Alias de compatibilidad para código que usa `toFirestore`.
  Map<String, dynamic> toFirestore() {
    return {
      'code': code,
      'description': description,
      'unitOfMeasure': unitOfMeasure,
      'priceWithVat': priceWithVat,
      'netPrice': netPrice,
    };
  }

  /// Crea una instancia de [Product] a partir de un [Map] JSON (formato Supabase).
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as String?,
      code: json['code'] as String?,
      description: json['description'] as String? ?? '',
      unitOfMeasure: json['unit_of_measure'] as String? ?? json['unitOfMeasure'] as String? ?? '',
      priceWithVat: (json['price_with_vat'] as num? ?? json['priceWithVat'] as num? ?? 0).toDouble(),
      netPrice: (json['net_price'] as num? ?? json['netPrice'] as num? ?? 0).toDouble(),
    );
  }

  /// Convierte la instancia de [Product] a un [Map] JSON (formato Supabase).
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'description': description,
      'unit_of_measure': unitOfMeasure,
      'price_with_vat': priceWithVat,
      'net_price': netPrice,
    };
  }
}
