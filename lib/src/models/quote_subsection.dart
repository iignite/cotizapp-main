import 'package:cotizapp/src/models/quote_item.dart';
import 'package:uuid/uuid.dart';

/// Representa una subsección dentro de una sección de la cotización.
///
/// Permite un segundo nivel de organización, agrupando ítems específicos.
class QuoteSubsection {
  /// Identificador único de la subsección (generado automáticamente con UUID si no se provee).
  final String id;

  /// Nombre o título de la subsección.
  String name;

  /// Lista de ítems pertenecientes a esta subsección.
  final List<QuoteItem> items;

  /// Crea una nueva instancia de [QuoteSubsection].
  QuoteSubsection({
    String? id,
    required this.name,
    List<QuoteItem>? items,
  })  : id = id ?? const Uuid().v4(),
        items = items ?? [];

  /// Calcula el subtotal de la subsección sumando los totales de sus ítems.
  double get subtotal {
    return items.fold(0.0, (accumulator, item) => accumulator + item.total);
  }

  /// Crea una instancia de [QuoteSubsection] a partir de un [Map] (JSON).
  factory QuoteSubsection.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final List<QuoteItem> items = [];
    if (rawItems is Iterable) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(QuoteItem.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return QuoteSubsection(
      id: map['id'] as String?,
      name: map['name'] as String? ?? 'Subsección',
      items: items,
    );
  }

  /// Convierte la instancia de [QuoteSubsection] a un [Map] para serialización.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'items': items.map((item) => item.toMap()).toList(),
    };
  }
}
