import 'package:cotizapp/src/models/company_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CompanyProfile - Freemium', () {
    test('debe crear perfil con plan free por defecto', () {
      final profile = CompanyProfile(
        name: 'Empresa Test',
        rut: '12345678-9',
        address: 'Av. Test 123',
        giro: 'Servicios',
        comuna: 'Santiago',
        city: 'Santiago',
        phone: '+56912345678',
        email: 'test@empresa.cl',
      );

      expect(profile.plan, 'free');
      expect(profile.quotesLimit, 10);
      expect(profile.clientsLimit, 20);
      expect(profile.productsLimit, 30);
      expect(profile.worksLimit, 0);
      expect(profile.maintenanceLogsLimit, 0);
      expect(profile.quotesUsedThisMonth, 0);
      expect(profile.planExpiresAt, isNull);
    });

    test('debe crear perfil con plan pro', () {
      final profile = CompanyProfile(
        name: 'Empresa Pro',
        rut: '98765432-1',
        address: 'Av. Pro 456',
        giro: 'Construcción',
        comuna: 'Valparaíso',
        city: 'Valparaíso',
        phone: '+56987654321',
        email: 'pro@empresa.cl',
        plan: 'pro',
        quotesLimit: 999999,
        clientsLimit: 999999,
        productsLimit: 999999,
        worksLimit: 999999,
      );

      expect(profile.plan, 'pro');
      expect(profile.quotesLimit, 999999);
      expect(profile.clientsLimit, 999999);
    });

    test('debe calcular porcentaje de uso de cotizaciones', () {
      final profile = CompanyProfile(
        name: 'Empresa',
        rut: '12345678-9',
        address: 'Av. Test',
        giro: 'Servicios',
        comuna: 'Santiago',
        city: 'Santiago',
        phone: '+56912345678',
        email: 'test@test.cl',
        quotesUsedThisMonth: 5,
        quotesLimit: 10,
      );

      final percentage = profile.quotesLimit > 0
          ? (profile.quotesUsedThisMonth / profile.quotesLimit)
          : 0.0;

      expect(percentage, 0.5);
    });

    test('copyWith debe actualizar plan y límites', () {
      final profile = CompanyProfile(
        name: 'Empresa',
        rut: '12345678-9',
        address: 'Av. Test',
        giro: 'Servicios',
        comuna: 'Santiago',
        city: 'Santiago',
        phone: '+56912345678',
        email: 'test@test.cl',
        plan: 'free',
        quotesLimit: 5,
      );

      final upgraded = profile.copyWith(
        plan: 'pro',
        quotesLimit: 999999,
        planExpiresAt: DateTime(2024, 12, 31),
      );

      expect(upgraded.plan, 'pro');
      expect(upgraded.quotesLimit, 999999);
      expect(upgraded.planExpiresAt, DateTime(2024, 12, 31));
      expect(upgraded.name, 'Empresa'); // Sin cambio
    });

    test('debe deserializar desde JSON con todos los campos de freemium', () {
      final json = {
        'name': 'Empresa Test',
        'rut': '12345678-9',
        'address': 'Av. Test 123',
        'giro': 'Servicios',
        'comuna': 'Santiago',
        'city': 'Santiago',
        'phone': '+56912345678',
        'email': 'test@empresa.cl',
        'plan': 'pro',
        'plan_expires_at': '2024-12-31T23:59:59Z',
        'quotes_used_this_month': 3,
        'quotes_limit': 5,
        'clients_limit': 10,
        'products_limit': 15,
        'works_limit': 5,
        'maintenance_logs_limit': 10,
      };

      final profile = CompanyProfile.fromJson(json);

      expect(profile.plan, 'pro');
      expect(profile.planExpiresAt?.year, 2024);
      expect(profile.planExpiresAt?.month, 12);
      expect(profile.planExpiresAt?.day, 31);
      expect(profile.quotesUsedThisMonth, 3);
      expect(profile.quotesLimit, 5);
      expect(profile.clientsLimit, 10);
      expect(profile.productsLimit, 15);
      expect(profile.worksLimit, 5);
      expect(profile.maintenanceLogsLimit, 10);
    });
  });
}
