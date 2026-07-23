/// Representa un registro de bitácora de mantenimiento o visita técnica.
///
/// Permite documentar actividades realizadas en terreno, asociarlas a una obra
/// específica o dejarlas como registros independientes, e incluir fotos y
/// coordenadas GPS como evidencia georreferenciada.
class MaintenanceLog {
  /// Identificador único de la bitácora.
  final String? id;

  /// ID del usuario propietario.
  final String? userId;

  /// ID de la obra asociada (opcional).
  final String? workId;

  /// Título o motivo de la visita.
  final String title;

  /// Descripción detallada de las actividades realizadas.
  final String? description;

  /// Nombre del técnico que realizó la visita.
  final String? technicianName;

  /// Fecha de la visita técnica.
  final DateTime date;

  /// Lista de fotos asociadas a la bitácora.
  ///
  /// Históricamente se almacenaban URLs públicas de Supabase Storage. A partir
  /// del cambio a signed URLs se guardan paths relativos del bucket
  /// `maintenance_photos` (por ejemplo: `userId/logId/timestamp.jpg`). Se
  /// mantiene compatibilidad con registros antiguos que aún contengan URLs
  /// públicas completas; el widget [MaintenancePhotoImage] se encarga de
  /// distinguir ambos formatos al renderizar.
  final List<String> photos;

  /// Latitud de la ubicación GPS al momento del registro.
  final double? lat;

  /// Longitud de la ubicación GPS al momento del registro.
  final double? lng;

  /// Fecha de creación del registro.
  final DateTime createdAt;

  /// Crea una nueva instancia de [MaintenanceLog].
  MaintenanceLog({
    this.id,
    this.userId,
    this.workId,
    required this.title,
    this.description,
    this.technicianName,
    DateTime? date,
    List<String>? photos,
    this.lat,
    this.lng,
    DateTime? createdAt,
  })  : date = date ?? DateTime.now(),
        photos = photos ?? [],
        createdAt = createdAt ?? DateTime.now();

  /// Crea una instancia de [MaintenanceLog] a partir de un mapa JSON (Supabase/Postgres).
  ///
  /// El esquema de la base de datos usa 'description' para almacenar el título
  /// y la descripción combinados (separados por '\n\n'), 'performed_by' para
  /// el técnico, y 'geostamp_lat'/'geostamp_lng' para las coordenadas GPS.
  factory MaintenanceLog.fromJson(Map<String, dynamic> json) {
    final rawDescription = json['description'] as String?;
    String parsedTitle;
    String? parsedDescription;
    if (rawDescription != null && rawDescription.isNotEmpty) {
      const separator = '\n\n';
      final idx = rawDescription.indexOf(separator);
      if (idx != -1) {
        parsedTitle = rawDescription.substring(0, idx);
        parsedDescription = rawDescription.substring(idx + separator.length);
      } else {
        parsedTitle = rawDescription;
        parsedDescription = null;
      }
    } else {
      parsedTitle = '';
      parsedDescription = null;
    }

    return MaintenanceLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String?,
      workId: json['work_id'] as String?,
      title: parsedTitle,
      description: parsedDescription,
      technicianName: json['performed_by'] as String?,
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : null,
      photos: (json['photos'] as List<dynamic>?)?.cast<String>() ?? [],
      lat: (json['geostamp_lat'] as num?)?.toDouble(),
      lng: (json['geostamp_lng'] as num?)?.toDouble(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  /// Convierte la instancia a un [Map] para ser guardado en Supabase.
  ///
  /// Mapea las propiedades del modelo a los nombres reales de columnas en
  /// PostgreSQL: 'description' almacena título + descripción, 'performed_by'
  /// guarda el técnico, y 'geostamp_lat'/'geostamp_lng' las coordenadas GPS.
  Map<String, dynamic> toJson() {
    final combinedDescription =
        (description != null && description!.isNotEmpty)
            ? '$title\n\n$description'
            : title;

    return {
      'user_id': userId,
      'work_id': workId,
      'description': combinedDescription,
      'performed_by': technicianName,
      'date': date.toIso8601String().split('T').first,
      'photos': photos,
      'geostamp_lat': lat,
      'geostamp_lng': lng,
    };
  }

  /// Crea una copia de la instancia actual con algunos campos modificados.
  MaintenanceLog copyWith({
    String? id,
    String? userId,
    String? workId,
    String? title,
    String? description,
    String? technicianName,
    DateTime? date,
    List<String>? photos,
    double? lat,
    double? lng,
    DateTime? createdAt,
  }) {
    return MaintenanceLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      workId: workId ?? this.workId,
      title: title ?? this.title,
      description: description ?? this.description,
      technicianName: technicianName ?? this.technicianName,
      date: date ?? this.date,
      photos: photos ?? this.photos,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
