import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:flutter/material.dart';

/// Widget reutilizable para mostrar fotos de bitácoras de mantenimiento.
///
/// Este widget encapsula la lógica necesaria para soportar dos formatos de
/// datos coexistiendo en la base de datos:
///
/// 1. **URLs públicas antiguas**: registros creados antes del cambio a signed
///    URLs que almacenan la URL completa de Supabase Storage.
/// 2. **Storage paths nuevos**: registros actuales que guardan solo la ruta
///    relativa dentro del bucket `maintenance_photos` y generan una signed URL
///    al momento de renderizar.
///
/// El bucket ya no necesita ser público porque las imágenes se acceden mediante
/// URLs firmadas con tiempo de expiración configurado.
class MaintenancePhotoImage extends StatelessWidget {
  /// Valor almacenado en [MaintenanceLog.photos]: puede ser una URL pública
  /// antigua o un path relativo de Storage.
  final String photo;

  /// Ancho opcional del contenedor de la imagen.
  final double? width;

  /// Alto opcional del contenedor de la imagen.
  final double? height;

  /// Modo de ajuste de la imagen dentro del contenedor.
  final BoxFit fit;

  /// Crea una instancia del widget.
  const MaintenancePhotoImage({
    super.key,
    required this.photo,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  /// Indica si el valor corresponde a una URL pública antigua.
  ///
  /// Los paths de Storage nunca empiezan con `http`, mientras que las URLs
  /// antiguas sí. Esta heurística permite mantener compatibilidad hacia atrás
  /// sin necesidad de migrar datos manualmente.
  static bool isLegacyUrl(String value) => value.startsWith('http');

  @override
  Widget build(BuildContext context) {
    // Caso 1: registro antiguo que guarda la URL pública completa.
    // Se usa directamente para no romper fotos subidas con la lógica anterior.
    if (isLegacyUrl(photo)) {
      return Image.network(
        photo,
        width: width,
        height: height,
        fit: fit,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(context),
      );
    }

    // Caso 2: registro actual que guarda un path relativo de Storage.
    // Se genera una signed URL dinámicamente para permitir buckets privados.
    return FutureBuilder<String>(
      future: SupabaseDatabaseService().getMaintenancePhotoUrl(photo),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildPlaceholder(
            context,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return _buildPlaceholder(context);
        }

        return Image.network(
          snapshot.data!,
          width: width,
          height: height,
          fit: fit,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(context),
        );
      },
    );
  }

  /// Construye el placeholder que se muestra mientras carga la imagen o si
  /// ocurre un error al obtenerla.
  Widget _buildPlaceholder(BuildContext context, {Widget? child}) {
    return Container(
      width: width,
      height: height,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: child ?? Icon(BootstrapIcons.image, size: 32, color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
