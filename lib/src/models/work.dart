/// Representa una obra o proyecto en el sistema.
///
/// Las obras permiten agrupar cotizaciones y bitácoras de mantenimiento
/// asociadas a un cliente específico y una ubicación geográfica.
class Work {
  /// Identificador único de la obra.
  final String? id;

  /// ID del usuario propietario.
  final String? userId;

  /// ID del cliente asociado (opcional).
  final String? clientId;

  /// Nombre de la obra.
  final String name;

  /// Descripción detallada de la obra.
  final String? description;

  /// Dirección física de la obra.
  final String? address;

  /// Latitud de la ubicación GPS.
  final double? lat;

  /// Longitud de la ubicación GPS.
  final double? lng;

  /// Fecha de creación de la obra.
  final DateTime createdAt;

  /// Crea una nueva instancia de [Work].
  Work({
    this.id,
    this.userId,
    this.clientId,
    required this.name,
    this.description,
    this.address,
    this.lat,
    this.lng,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Crea una instancia de [Work] a partir de un mapa JSON (Supabase/Postgres).
  factory Work.fromJson(Map<String, dynamic> json) {
    return Work(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      clientId: json['client_id'] as String?,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      address: json['address'] as String?,
      lat: (json['latitude'] as num?)?.toDouble() ?? (json['lat'] as num?)?.toDouble(),
      lng: (json['longitude'] as num?)?.toDouble() ?? (json['lng'] as num?)?.toDouble(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convierte la instancia de [Work] a un [Map] para ser guardado en Supabase.
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'user_id': userId,
      'client_id': clientId,
      'name': name,
      'description': description,
      'address': address,
    };
    if (lat != null) map['latitude'] = lat;
    if (lng != null) map['longitude'] = lng;
    return map;
  }

  /// Convierte la instancia de [Work] a un [Map] JSON para cache local.
  Map<String, dynamic> toCacheJson() {
    return {
      'id': id,
      'user_id': userId,
      'client_id': clientId,
      'name': name,
      'description': description,
      'address': address,
      'latitude': lat,
      'longitude': lng,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Crea una copia de la instancia actual con algunos campos modificados.
  Work copyWith({
    String? id,
    String? userId,
    String? clientId,
    String? name,
    String? description,
    String? address,
    double? lat,
    double? lng,
    DateTime? createdAt,
  }) {
    return Work(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      clientId: clientId ?? this.clientId,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
