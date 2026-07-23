import 'package:cotizapp/src/models/product.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuoteItem', () {
    test('debe calcular total correctamente sin descuento', () {
      final item = QuoteItem(
        description: 'Item Test',
        unitOfMeasure: 'UN',
        quantity: 5,
        unitPrice: 1000,
      );

      expect(item.total, 5000);
    });

    test('debe calcular total con descuento por línea', () {
      final item = QuoteItem(
        description: 'Item Test',
        unitOfMeasure: 'UN',
        quantity: 10,
        unitPrice: 1000,
        discountPercent: 10, // 10% de descuento
      );

      // Total: 10 * 1000 = 10000
      // Con 10% descuento: 10000 * 0.9 = 9000
      expect(item.total, 9000);
    });

    test('debe crear desde Product con cantidad especificada', () {
      final product = Product(
        id: 'prod-1',
        description: 'Producto Test',
        unitOfMeasure: 'UN',
        priceWithVat: 11900,
        netPrice: 10000,
      );

      final item = QuoteItem.fromProduct(product, quantity: 3);

      expect(item.productId, 'prod-1');
      expect(item.description, 'Producto Test');
      expect(item.quantity, 3);
      expect(item.unitPrice, 10000);
    });

    test('debe serializar a Map correctamente', () {
      final item = QuoteItem(
        description: 'Item Test',
        unitOfMeasure: 'UN',
        quantity: 2,
        unitPrice: 5000,
        discountPercent: 20,
      );

      final map = item.toMap();
      expect(map['description'], 'Item Test');
      expect(map['quantity'], 2);
      expect(map['unitPrice'], 5000);
      expect(map['discountPercent'], 20);
    });

    test('debe deserializar desde Map correctamente', () {
      final map = {
        'description': 'Item Test',
        'unitOfMeasure': 'UN',
        'quantity': 3,
        'unitPrice': 1000.0,
        'discountPercent': 5.0,
      };

      final item = QuoteItem.fromMap(map);
      expect(item.description, 'Item Test');
      expect(item.quantity, 3);
      expect(item.unitPrice, 1000);
      expect(item.discountPercent, 5);
    });

    test('copyWith debe modificar solo campos especificados', () {
      final item = QuoteItem(
        description: 'Item Original',
        unitOfMeasure: 'UN',
        quantity: 1,
        unitPrice: 1000,
      );

      final updated = item.copyWith(quantity: 5);

      expect(updated.description, 'Item Original');
      expect(updated.quantity, 5);
      expect(updated.unitPrice, 1000);
    });
  });
}
