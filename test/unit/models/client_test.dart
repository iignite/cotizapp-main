import 'package:cotizapp/src/models/client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Client', () {
    test('debe crear una instancia con valores requeridos', () {
      final client = Client(
        name: 'Empresa Test',
        address: 'Av. Siempre Viva 123',
        phone: '+56912345678',
      );

      expect(client.name, 'Empresa Test');
      expect(client.address, 'Av. Siempre Viva 123');
      expect(client.phone, '+56912345678');
      expect(client.id, isNull);
      expect(client.rut, isNull);
      expect(client.email, isNull);
    });

    test('debe serializar a JSON correctamente', () {
      final client = Client(
        id: 'uuid-test',
        name: 'Empresa Test',
        rut: '12345678-9',
        address: 'Av. Siempre Viva 123',
        comuna: 'Santiago',
        city: 'Santiago',
        phone: '+56912345678',
        email: 'test@empresa.cl',
      );

      final json = client.toJson();

      expect(json['name'], 'Empresa Test');
      expect(json['rut'], '12345678-9');
      expect(json['address'], 'Av. Siempre Viva 123');
      expect(json['phone'], '+56912345678');
      expect(json['email'], 'test@empresa.cl');
    });

    test('debe deserializar desde JSON correctamente', () {
      final json = {
        'id': 'uuid-test',
        'name': 'Empresa Test',
        'rut': '12345678-9',
        'address': 'Av. Siempre Viva 123',
        'comuna': 'Santiago',
        'city': 'Santiago',
        'phone': '+56912345678',
        'email': 'test@empresa.cl',
      };

      final client = Client.fromJson(json);

      expect(client.id, 'uuid-test');
      expect(client.name, 'Empresa Test');
      expect(client.rut, '12345678-9');
      expect(client.comuna, 'Santiago');
      expect(client.city, 'Santiago');
    });

    test('debe deserializar desde Firestore correctamente', () {
      final json = {
        'name': 'Empresa Test',
        'rut': '12345678-9',
        'address': 'Av. Siempre Viva 123',
        'phone': '+56912345678',
      };

      final client = Client.fromFirestore(json, 'doc-id');

      expect(client.id, 'doc-id');
      expect(client.name, 'Empresa Test');
    });
  });
}
