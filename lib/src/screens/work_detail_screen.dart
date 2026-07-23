import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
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
  } catch (_) {}
  return null;
}

/// Pantalla de detalle de una obra/proyecto.
///
/// Muestra la información completa de la obra, incluyendo ubicación en mapa
/// si tiene coordenadas GPS registradas.
class WorkDetailScreen extends StatelessWidget {
  final String workId;

  const WorkDetailScreen({super.key, required this.workId});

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
            tooltip: 'Editar obra',
            onPressed: () async {
              final work = await dbService.getWorkById(workId);
              if (work != null && context.mounted) {
                context.push('/works/${work.id}/edit', extra: work);
              }
            },
          ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: FutureBuilder<Work?>(
          future: dbService.getWorkById(workId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final work = snapshot.data;
            if (work == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(BootstrapIcons.exclamation_circle, size: 48, color: cs.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text('Obra no encontrada', style: Theme.of(context).textTheme.titleMedium),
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
                    work.name,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                          letterSpacing: -0.5,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Creada el ${dateFormat.format(work.createdAt)}',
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
                            icon: BootstrapIcons.building_fill,
                            label: 'Nombre',
                            value: work.name,
                          ),
                          if (work.description != null && work.description!.isNotEmpty) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              context,
                              icon: BootstrapIcons.journal_text,
                              label: 'Descripción',
                              value: work.description!,
                            ),
                          ],
                          if (work.address != null && work.address!.isNotEmpty) ...[
                            const Divider(height: 24),
                            _buildInfoRow(
                              context,
                              icon: BootstrapIcons.geo_alt_fill,
                              label: 'Dirección',
                              value: work.address!,
                            ),
                          ],
                          const Divider(height: 24),
                          _buildInfoRow(
                            context,
                            icon: BootstrapIcons.clock,
                            label: 'Fecha de creación',
                            value: dateFormat.format(work.createdAt),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Acciones rápidas
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => context.push('/maintenance', extra: work.id),
                          icon: const Icon(BootstrapIcons.journal_bookmark_fill),
                          label: const Text('Ver Bitácoras'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ValueListenableBuilder<CompanyProfile?>(
                          valueListenable: SupabaseDatabaseService().profileNotifier,
                          builder: (context, profile, _) {
                            final isPro = profile?.plan == 'pro';
                            final logsLimit = profile?.maintenanceLogsLimit ?? 10;
                            return OutlinedButton.icon(
                              onPressed: () async {
                                if (isPro) {
                                  context.push('/maintenance/new', extra: work.id);
                                  return;
                                }
                                final canCreate = await SupabaseDatabaseService().canCreateMaintenanceLog();
                                if (!context.mounted) return;
                                if (!canCreate) {
                                  await showLimitReachedDialog(
                                    context,
                                    resourceName: 'bitácora',
                                    resourceNamePlural: 'bitácoras',
                                    limit: logsLimit,
                                  );
                                  return;
                                }
                                context.push('/maintenance/new', extra: work.id);
                              },
                              icon: const Icon(BootstrapIcons.plus_lg),
                              label: const Text('Nueva Bitácora'),
                            );
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Mapa si tiene coordenadas
                  if (work.lat != null && work.lng != null) ...[
                    Text(
                      'Ubicación',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<String?>(
                      future: _getAddress(work.lat!, work.lng!),
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data != null) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              snapshot.data!,
                              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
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
                            initialCenter: LatLng(work.lat!, work.lng!),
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
                                  point: LatLng(work.lat!, work.lng!),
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
                    const SizedBox(height: 12),
                    Text(
                      'Lat: ${work.lat!.toStringAsFixed(6)}  ·  Lng: ${work.lng!.toStringAsFixed(6)}',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, fontFamily: 'monospace'),
                    ),
                  ] else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Row(
                          children: [
                            Icon(BootstrapIcons.geo, color: cs.onSurfaceVariant),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No hay coordenadas GPS registradas para esta obra.',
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
}
