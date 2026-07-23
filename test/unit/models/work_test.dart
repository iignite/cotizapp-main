import 'package:cotizapp/src/models/work.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Work', () {
    test('debe crear una obra con coordenadas GPS', () {
      final work = Work(
        name: 'Obra Test',
        description: 'Descripción de la obra',
        address: 'Av. Siempre Viva 742',
        lat: -33.4489,
        lng: -70.6693,
      );

      expect(work.name, 'Obra Test');
      expect(work.lat, -33.4489);
      expect(work.lng, -70.6693);
      expect(work.id, isNull);
      expect(work.createdAt, isNotNull);
    });

    test('debe serializar y deserializar correctamente', () {
      final work = Work(
        id: 'work-1',
        userId: 'user-1',
        clientId: 'client-1',
        name: 'Obra Test',
        description: 'Descripción',
        address: 'Dirección 123',
        lat: -33.4489,
        lng: -70.6693,
      );

      final json = work.toJson();
      expect(json['name'], 'Obra Test');
      expect(json['latitude'], -33.4489);
      expect(json['longitude'], -70.6693);

      final restored = Work.fromJson({
        'id': 'work-1',
        'user_id': 'user-1',
        'client_id': 'client-1',
        'name': 'Obra Test',
        'description': 'Descripción',
        'address': 'Dirección 123',
        'latitude': -33.4489,
        'longitude': -70.6693,
        'created_at': '2024-01-15T10:00:00Z',
      });

      expect(restored.id, 'work-1');
      expect(restored.name, 'Obra Test');
      expect(restored.lat, -33.4489);
    });

    test('copyWith debe modificar campos específicos', () {
      final work = Work(
        name: 'Obra Original',
        address: 'Dirección Original',
      );

      final updated = work.copyWith(name: 'Obra Actualizada');

      expect(updated.name, 'Obra Actualizada');
      expect(updated.address, 'Dirección Original');
    });
  });
}
