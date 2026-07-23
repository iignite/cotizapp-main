import 'package:cotizapp/src/models/product.dart';

/// Representa una línea o ítem individual dentro de una cotización.
class QuoteItem {
  /// ID del producto original (opcional, puede ser un ítem personalizado).
  final String? productId;

  /// Descripción del ítem.
  final String description;

  /// Unidad de medida (ej. 'Unidad', 'Global').
  final String unitOfMeasure;

  /// Cantidad de unidades.
  final int quantity;

  /// Precio unitario neto.
  final double unitPrice;

  /// Porcentaje de descuento aplicado a este ítem (0-100).
  final double discountPercent;

  /// Crea una nueva instancia de [QuoteItem].
  QuoteItem({
    this.productId,
    required this.description,
    required this.unitOfMeasure,
    required this.quantity,
    required this.unitPrice,
    this.discountPercent = 0.0,
  });

  /// Calcula el subtotal de este ítem aplicando el descuento por línea.
  double get total {
    final rawTotal = quantity * unitPrice;
    return rawTotal * (1 - discountPercent / 100);
  }

  /// Crea un [QuoteItem] a partir de un objeto [Product].
  ///
  /// El [quantity] por defecto es 1. Se utiliza el precio neto del producto.
  factory QuoteItem.fromProduct(Product product, {int quantity = 1, double discountPercent = 0.0}) {
    return QuoteItem(
      productId: product.id,
      description: product.description,
      unitOfMeasure: product.unitOfMeasure,
      quantity: quantity,
      unitPrice: product.netPrice,
      discountPercent: discountPercent,
    );
  }

  /// Crea una instancia de [QuoteItem] a partir de un [Map] (JSON).
  ///
  /// Maneja múltiples variantes de nombres de claves para mayor robustez.
  factory QuoteItem.fromMap(Map<String, dynamic> map) {
    final rawMap = map.map((key, value) => MapEntry(key, value));
    return QuoteItem(
      productId: rawMap['productId'] as String?,
      description: _stringValue(
        rawMap['description'] ?? rawMap['name'] ?? rawMap['title'],
        fallback: '',
      ),
      unitOfMeasure: _stringValue(
        rawMap['unitOfMeasure'] ?? rawMap['unit'] ?? rawMap['measure'],
        fallback: '',
      ),
      quantity: _intValue(rawMap['quantity'], fallback: 1),
      unitPrice: _doubleValue(
        rawMap['unitPrice'] ?? rawMap['price'] ?? rawMap['netPrice'],
      ),
      discountPercent: _doubleValue(
        rawMap['discountPercent'] ?? rawMap['discount_percent'] ?? rawMap['discount'],
        fallback: 0.0,
      ),
    );
  }

  /// Convierte la instancia de [QuoteItem] a un [Map] para serialización.
  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'description': description,
      'unitOfMeasure': unitOfMeasure,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discountPercent': discountPercent,
    };
  }

  /// Crea una copia del ítem con algunos campos modificados.
  QuoteItem copyWith({
    String? productId,
    String? description,
    String? unitOfMeasure,
    int? quantity,
    double? unitPrice,
    double? discountPercent,
  }) {
    return QuoteItem(
      productId: productId ?? this.productId,
      description: description ?? this.description,
      unitOfMeasure: unitOfMeasure ?? this.unitOfMeasure,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      discountPercent: discountPercent ?? this.discountPercent,
    );
  }
}

/// Convierte un valor a [String] de forma segura.
String _stringValue(Object? value, {required String fallback}) {
  if (value == null) return fallback;
  if (value is String) return value;
  return value.toString();
}

/// Convierte un valor a [int] de forma segura, manejando diferentes tipos y formatos de texto.
int _intValue(Object? value, {required int fallback}) {
  if (value == null) return fallback;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = int.tryParse(value);
    if (parsed != null) return parsed;
    final parsedDouble = double.tryParse(value.replaceAll(',', '.'));
    if (parsedDouble != null) return parsedDouble.round();
  }
  return fallback;
}

/// Convierte un valor a [double] de forma segura, manejando diferentes tipos y formatos de texto.
double _doubleValue(Object? value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) {
    final sanitized = value.replaceAll(',', '.');
    final parsed = double.tryParse(sanitized);
    if (parsed != null) return parsed;
  }
  return fallback;
}
