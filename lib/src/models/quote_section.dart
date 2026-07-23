import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/models/quote_subsection.dart';
import 'package:uuid/uuid.dart';

/// Representa una sección principal dentro de una cotización.
///
/// Una sección puede contener ítems directos y/o subsecciones para organizar mejor el presupuesto.
class QuoteSection {
  /// Identificador único de la sección (generado automáticamente con UUID si no se provee).
  final String id;

  /// Nombre o título de la sección.
  String name;

  /// Lista de ítems directos pertenecientes a esta sección.
  final List<QuoteItem> items;

  /// Lista de subsecciones anidadas en esta sección.
  final List<QuoteSubsection> subsections;

  /// Crea una nueva instancia de [QuoteSection].
  QuoteSection({
    String? id,
    required this.name,
    List<QuoteItem>? items,
    List<QuoteSubsection>? subsections,
  })  : id = id ?? const Uuid().v4(),
        items = items ?? [],
        subsections = subsections ?? [];

  /// Calcula el subtotal de la sección sumando los totales de sus ítems y subsecciones.
  double get subtotal {
    final itemsTotal = items.fold(0.0, (acc, item) => acc + item.total);
    final subsectionsTotal = subsections.fold(
      0.0,
      (acc, subsection) => acc + subsection.subtotal,
    );
    return itemsTotal + subsectionsTotal;
  }

  /// Crea una instancia de [QuoteSection] a partir de un [Map] (JSON).
  factory QuoteSection.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final List<QuoteItem> items = [];
    if (rawItems is Iterable) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(QuoteItem.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    final rawSubsections = map['subsections'];
    final List<QuoteSubsection> subsections = [];
    if (rawSubsections is Iterable) {
      for (final sub in rawSubsections) {
        if (sub is Map) {
          subsections.add(
            QuoteSubsection.fromMap(Map<String, dynamic>.from(sub)),
          );
        }
      }
    }

    return QuoteSection(
      id: map['id'] as String?,
      name: map['name'] as String? ?? 'General',
      items: items,
      subsections: subsections,
    );
  }

  /// Convierte la instancia de [QuoteSection] a un [Map] para serialización.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'items': items.map((item) => item.toMap()).toList(),
      'subsections': subsections.map((sub) => sub.toMap()).toList(),
    };
  }
}
