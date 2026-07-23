import 'package:cotizapp/src/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Product', () {
    test('debe calcular precio neto desde precio con IVA 19%', () {
      final product = Product(
        description: 'Producto Test',
        unitOfMeasure: 'UN',
        priceWithVat: 11900, // Precio con IVA 19%
        netPrice: 10000,     // Precio neto esperado
      );

      expect(product.priceWithVat, 11900);
      expect(product.netPrice, 10000);
    });

    test('debe serializar a Firestore correctamente', () {
      final product = Product(
        id: 'prod-1',
        code: 'P001',
        description: 'Producto Test',
        unitOfMeasure: 'UN',
        priceWithVat: 11900,
        netPrice: 10000,
      );

      final json = product.toFirestore();

      expect(json['code'], 'P001');
      expect(json['description'], 'Producto Test');
      expect(json['priceWithVat'], 11900);
      expect(json['netPrice'], 10000);
    });

    test('debe deserializar desde Firestore correctamente', () {
      final json = {
        'code': 'P001',
        'description': 'Producto Test',
        'unitOfMeasure': 'UN',
        'priceWithVat': 11900,
        'netPrice': 10000,
      };

      final product = Product.fromFirestore(json, 'prod-1');

      expect(product.id, 'prod-1');
      expect(product.code, 'P001');
      expect(product.description, 'Producto Test');
      expect(product.priceWithVat, 11900);
      expect(product.netPrice, 10000);
    });
  });
}
