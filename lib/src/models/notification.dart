/// Tipos de notificación en el sistema.
enum NotificationType {
  reminder('reminder'),
  visit('visit'),
  quote('quote'),
  maintenance('maintenance');

  final String value;
  const NotificationType(this.value);

  factory NotificationType.fromString(String? s) {
    return NotificationType.values.firstWhere(
      (e) => e.value == s,
      orElse: () => NotificationType.reminder,
    );
  }
}

/// Representa una notificación o recordatorio programado por el usuario.
///
/// Permite agendar próximas visitas de mantenimiento, recordatorios de seguimiento
/// de cotizaciones o cualquier evento futuro relacionado con obras o clientes.
class Notification {
  /// Identificador único de la notificación.
  final String? id;

  /// ID del usuario propietario.
  final String? userId;

  /// ID de la obra asociada (opcional).
  final String? workId;

  /// ID de la cotización asociada (opcional).
  final String? quoteId;

  /// Título del recordatorio.
  final String title;

  /// Descripción detallada (opcional).
  final String? description;

  /// Tipo de notificación.
  final NotificationType type;

  /// Fecha y hora programada para la notificación.
  final DateTime scheduledAt;

  /// Indica si la notificación ya fue leída o atendida.
  final bool isRead;

  /// Fecha de creación del registro.
  final DateTime createdAt;

  /// Crea una nueva instancia de [Notification].
  Notification({
    this.id,
    this.userId,
    this.workId,
    this.quoteId,
    required this.title,
    this.description,
    this.type = NotificationType.reminder,
    DateTime? scheduledAt,
    this.isRead = false,
    DateTime? createdAt,
  })  : scheduledAt = scheduledAt ?? DateTime.now(),
        createdAt = createdAt ?? DateTime.now();

  /// Crea una instancia a partir de un mapa JSON (Supabase/Postgres).
  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      workId: json['work_id'] as String?,
      quoteId: json['quote_id'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      type: NotificationType.fromString(json['type'] as String?),
      scheduledAt: json['scheduled_at'] != null
          ? DateTime.parse(json['scheduled_at'] as String)
          : DateTime.now(),
      isRead: json['is_read'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convierte la instancia a un [Map] para ser guardado en Supabase.
  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'work_id': workId,
      'quote_id': quoteId,
      'title': title,
      'description': description,
      'type': type.value,
      'scheduled_at': scheduledAt.toIso8601String(),
      'is_read': isRead,
    };
  }

  /// Crea una copia con algunos campos modificados.
  Notification copyWith({
    String? id,
    String? userId,
    String? workId,
    String? quoteId,
    String? title,
    String? description,
    NotificationType? type,
    DateTime? scheduledAt,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return Notification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      workId: workId ?? this.workId,
      quoteId: quoteId ?? this.quoteId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Retorna un icono representativo según el tipo de notificación.
  String get iconForType {
    switch (type) {
      case NotificationType.reminder:
        return 'alarm';
      case NotificationType.visit:
        return 'building';
      case NotificationType.quote:
        return 'file_earmark_text';
      case NotificationType.maintenance:
        return 'tools';
    }
  }

  /// Retorna un color representativo según el tipo.
  int get colorForType {
    switch (type) {
      case NotificationType.reminder:
        return 0xFF4A90D9;
      case NotificationType.visit:
        return 0xFF50C878;
      case NotificationType.quote:
        return 0xFFFF8C00;
      case NotificationType.maintenance:
        return 0xFF9B59B6;
    }
  }
}
