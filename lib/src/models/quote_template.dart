import 'package:cotizapp/src/models/quote_section.dart';

/// Representa una plantilla de cotización guardada por el usuario.
///
/// Permite reutilizar estructuras de cotización frecuentes para agilizar
/// la creación de nuevas propuestas. Las plantillas almacenan secciones,
/// condiciones de pago y observaciones, pero no datos de cliente específico.
class QuoteTemplate {
  /// Identificador único de la plantilla.
  final String? id;

  /// ID del usuario propietario.
  final String? userId;

  /// Nombre descriptivo de la plantilla.
  final String name;

  /// Secciones predefinidas de la cotización.
  final List<QuoteSection> sections;

  /// Condiciones de pago predeterminadas.
  final String? paymentConditions;

  /// Observaciones predeterminadas.
  final String? notes;

  /// Fecha de creación de la plantilla.
  final DateTime createdAt;

  /// Crea una nueva instancia de [QuoteTemplate].
  QuoteTemplate({
    this.id,
    this.userId,
    required this.name,
    required this.sections,
    this.paymentConditions,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Crea una instancia a partir de un mapa JSON (Supabase/Postgres).
  factory QuoteTemplate.fromJson(Map<String, dynamic> json) {
    final List<QuoteSection> sections = [];
    final rawSections = json['sections'];
    if (rawSections is Iterable) {
      for (final section in rawSections) {
        if (section is Map) {
          sections.add(QuoteSection.fromMap(Map<String, dynamic>.from(section)));
        }
      }
    }

    return QuoteTemplate(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      name: json['name'] as String? ?? 'Sin nombre',
      sections: sections,
      paymentConditions: json['payment_conditions'] as String?,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convierte la instancia a un [Map] para ser guardado en Supabase.
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'sections': sections.map((s) => s.toMap()).toList(),
      'payment_conditions': paymentConditions,
    };
  }

  /// Crea una copia con algunos campos modificados.
  QuoteTemplate copyWith({
    String? id,
    String? userId,
    String? name,
    List<QuoteSection>? sections,
    String? paymentConditions,
    String? notes,
    DateTime? createdAt,
  }) {
    return QuoteTemplate(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      sections: sections ?? this.sections,
      paymentConditions: paymentConditions ?? this.paymentConditions,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
