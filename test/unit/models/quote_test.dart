import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_section.dart';
import 'package:cotizapp/src/models/quote_subsection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Quote', () {
    test('debe calcular totales correctamente en modo simple', () {
      final quote = Quote(
        folio: 1,
        clientId: 'client-1',
        clientName: 'Cliente Test',
        date: DateTime(2024, 1, 15),
        sections: [
          QuoteSection(
            name: 'General',
            items: [
              QuoteItem(
                description: 'Item 1',
                unitOfMeasure: 'UN',
                quantity: 2,
                unitPrice: 5000,
              ),
              QuoteItem(
                description: 'Item 2',
                unitOfMeasure: 'UN',
                quantity: 1,
                unitPrice: 10000,
              ),
            ],
          ),
        ],
      );

      // Subtotal: (2*5000) + (1*10000) = 20000
      expect(quote.subtotal, 20000);
      // IVA 19%: 20000 * 0.19 = 3800
      expect(quote.tax, 3800);
      // Total: 20000 + 3800 = 23800
      expect(quote.total, 23800);
    });

    test('debe calcular totales con descuento global', () {
      final quote = Quote(
        folio: 1,
        clientId: 'client-1',
        clientName: 'Cliente Test',
        date: DateTime(2024, 1, 15),
        sections: [
          QuoteSection(
            name: 'General',
            items: [
              QuoteItem(
                description: 'Item 1',
                unitOfMeasure: 'UN',
                quantity: 10,
                unitPrice: 1000,
              ),
            ],
          ),
        ],
        globalDiscountPercent: 10, // 10% descuento global
      );

      // Subtotal bruto: 10 * 1000 = 10000
      // Con 10% descuento: 10000 * 0.9 = 9000
      expect(quote.subtotal, 9000);
      // IVA: 9000 * 0.19 = 1710
      expect(quote.tax, 1710);
      // Total: 9000 + 1710 = 10710
      expect(quote.total, 10710);
    });

    test('debe convertir items a seccion General cuando se usa modo simple', () {
      final quote = Quote(
        folio: 1,
        clientId: 'client-1',
        clientName: 'Cliente Test',
        date: DateTime(2024, 1, 15),
        items: [
          QuoteItem(
            description: 'Item 1',
            unitOfMeasure: 'UN',
            quantity: 1,
            unitPrice: 5000,
          ),
        ],
      );

      expect(quote.sections.length, 1);
      expect(quote.sections.first.name, 'General');
      expect(quote.sections.first.items.length, 1);
    });

    test('QuoteStatus.fromString debe retornar valores correctos', () {
      expect(QuoteStatus.fromString('draft'), QuoteStatus.draft);
      expect(QuoteStatus.fromString('sent'), QuoteStatus.sent);
      expect(QuoteStatus.fromString('accepted'), QuoteStatus.accepted);
      expect(QuoteStatus.fromString('rejected'), QuoteStatus.rejected);
      expect(QuoteStatus.fromString('expired'), QuoteStatus.expired);
      expect(QuoteStatus.fromString(null), QuoteStatus.draft);
      expect(QuoteStatus.fromString('unknown'), QuoteStatus.draft);
    });

    test('debe calcular items planos correctamente', () {
      final quote = Quote(
        folio: 1,
        clientId: 'client-1',
        clientName: 'Cliente Test',
        date: DateTime(2024, 1, 15),
        sections: [
          QuoteSection(
            name: 'Sección 1',
            items: [
              QuoteItem(
                description: 'Item 1',
                unitOfMeasure: 'UN',
                quantity: 1,
                unitPrice: 1000,
              ),
            ],
            subsections: [
              QuoteSubsection(
                name: 'Subsección 1',
                items: [
                  QuoteItem(
                    description: 'Item 2',
                    unitOfMeasure: 'UN',
                    quantity: 2,
                    unitPrice: 2000,
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      // Debe tener 2 items: 1 de sección + 1 de subsección
      expect(quote.items.length, 2);
    });
  });
}
