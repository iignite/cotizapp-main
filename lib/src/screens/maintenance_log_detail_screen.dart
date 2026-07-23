import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/maintenance_log.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/maintenance_photo_image.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

/// Obtiene una dirección legible a partir de coordenadas GPS.
Future<String?> _getAddress(double lat, double lng) async {
  try {
    final placemarks = await placemarkFromCoordinates(lat, lng);
    if (placemarks.isNotEmpty) {
      final place = placemarks.first;
      final parts = [
        place.street,
        place.subLocality,
        place.locality,
        place.administrativeArea,
      ].where((e) => e?.isNotEmpty ?? false);
      return parts.join(', ');
    }
  } catch (_) {
    // Si falla la geocodificación, retornamos null para usar coordenadas
  }
  return null;
}

/// Pantalla de detalle de una bitácora de mantenimiento.
///
/// Muestra la información completa de la visita técnica, incluyendo galería de fotos
/// y mapa con ubicación GPS si está disponible.
class MaintenanceLogDetailScreen extends StatelessWidget {
  final String logId;

  const MaintenanceLogDetailScreen({super.key, required this.logId});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFormat = DateFormat.yMMMMd('es_CL');
    final dbService = SupabaseDatabaseService();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        actions: [
          IconButton(
            icon: const Icon(BootstrapIcons.pencil),
            tooltip: 'Editar bitácora',
            onPressed: () async {
              final log = await dbService.getMaintenanceLogById(logId);
              if (log != null && context.mounted) {
                context.push('/maintenance/${log.id}/edit', extra: log);
              }
            },
          ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: FutureBuilder<MaintenanceLog?>(
          future: dbService.getMaintenanceLogById(logId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final log = snapshot.data;
            if (log == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(BootstrapIcons.exclamation_circle, size: 48, color: cs.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text('Bitácora no encontrada', style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              );
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.title,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dateFormat.format(log.date),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  const SizedBox(height: 32),

                  // Info card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(
                            context,
                            icon: BootstrapIcons.journal_check,
                            label: 'Título',
                            value: log.title,
                          ),
                          if (log.technicianName != null && log.technicianName!.isNotEmpty) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              context,
                              icon: BootstrapIcons.person_badge,
                              label: 'Técnico',
                              value: log.technicianName!,
                            ),
                          ],
                          if (log.description != null && log.description!.isNotEmpty) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              context,
                              icon: BootstrapIcons.card_text,
                              label: 'Descripción',
                              value: log.description!,
                            ),
                          ],
                          const Divider(height: 24),
                          _buildInfoRow(
                            context,
                            icon: BootstrapIcons.calendar_event,
                            label: 'Fecha de visita',
                            value: dateFormat.format(log.date),
                          ),
                          if (log.lat != null && log.lng != null) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              context,
                              icon: BootstrapIcons.geo_alt_fill,
                              label: 'Coordenadas GPS',
                              value: '${log.lat!.toStringAsFixed(6)}, ${log.lng!.toStringAsFixed(6)}',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // Galería de fotos
                  if (log.photos.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Galería de Fotos (${log.photos.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1,
                      ),
                      itemCount: log.photos.length,
                      itemBuilder: (context, index) {
                        final photo = log.photos[index];
                        return GestureDetector(
                          onTap: () => _showFullScreenImage(context, photo),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            // Renderizamos con signed URL, manteniendo soporte
                            // para registros antiguos que aún guarden URLs públicas.
                            child: MaintenancePhotoImage(
                              photo: photo,
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ],

                  // Mapa
                  if (log.lat != null && log.lng != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Ubicación',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                    ),
                    const SizedBox(height: 12),
                    // Dirección obtenida por geocodificación inversa
                    FutureBuilder<String?>(
                      future: _getAddress(log.lat!, log.lng!),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Obteniendo dirección...',
                              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontStyle: FontStyle.italic),
                            ),
                          );
                        }
                        if (snapshot.hasData && snapshot.data != null) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              snapshot.data!,
                              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
                            ),
                          );
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Lat: ${log.lat!.toStringAsFixed(6)} | Lng: ${log.lng!.toStringAsFixed(6)}',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, fontFamily: 'monospace'),
                          ),
                        );
                      },
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 300,
                        decoration: BoxDecoration(
                          border: Border.all(color: cs.outline),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(log.lat!, log.lng!),
                            initialZoom: 15,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.cotizapp',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(log.lat!, log.lng!),
                                  width: 40,
                                  height: 40,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: cs.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.3),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      BootstrapIcons.geo_alt_fill,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Row(
                          children: [
                            Icon(BootstrapIcons.geo, color: cs.onSurfaceVariant),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No hay coordenadas GPS registradas para esta bitácora.',
                                style: TextStyle(color: cs.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: cs.primary, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Muestra la imagen en pantalla completa usando el mismo widget
  /// [MaintenancePhotoImage] para aprovechar las signed URLs y la
  /// compatibilidad con URLs públicas antiguas.
  void _showFullScreenImage(BuildContext context, String photo) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: InteractiveViewer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MaintenancePhotoImage(
                photo: photo,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
