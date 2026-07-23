import 'dart:io';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/maintenance_log.dart';
import 'package:cotizapp/src/models/notification.dart' as app;
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/maintenance_photo_image.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

/// Formulario para crear o editar una bitácora de mantenimiento.
///
/// Permite registrar visitas técnicas con fotos, descripción y geolocalización.
/// Si se recibe [preselectedWorkId] o el log tiene workId, se preselecciona la obra.
class MaintenanceLogFormScreen extends StatefulWidget {
  final MaintenanceLog? log;
  final String? preselectedWorkId;

  const MaintenanceLogFormScreen({super.key, this.log, this.preselectedWorkId});

  @override
  State<MaintenanceLogFormScreen> createState() => _MaintenanceLogFormScreenState();
}

class _MaintenanceLogFormScreenState extends State<MaintenanceLogFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();
  final _picker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _technicianController;
  late DateTime _selectedDate;

  Work? _selectedWork;

  /// Paths relativos de Storage de las fotos asociadas a la bitácora.
  ///
  /// Antes se almacenaban URLs públicas; ahora se guardan paths relativos
  /// (ej: `userId/logId/timestamp.jpg`) para poder usar signed URLs y no
  /// depender de que el bucket sea público.
  final List<String> _photoPaths = [];

  /// ID de la bitácora que se está editando o creando.
  ///
  /// Se genera desde el inicio del formulario para que las fotos se suban
  /// directamente a la carpeta final del log, eliminando la lógica anterior
  /// de `tempId` que dejaba las imágenes en rutas temporales huérfanas.
  late final String _logId;

  bool _isLoading = false;
  bool _isCapturingLocation = false;
  String? _locationAddress;
  double? _lat;
  double? _lng;
  bool _scheduleReminder = false;
  DateTime? _reminderDate;

  bool get _isEditing => widget.log != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.log?.title);
    _descriptionController = TextEditingController(text: widget.log?.description);
    _technicianController = TextEditingController(text: widget.log?.technicianName);
    _selectedDate = widget.log?.date ?? DateTime.now();
    // Generamos el ID final desde el principio para que todas las fotos se
    // suban directamente a la carpeta definitiva del log, evitando el
    // renombrado posterior desde carpetas temporales.
    _logId = widget.log?.id ?? const Uuid().v4();
    _photoPaths.addAll(widget.log?.photos ?? []);
    _lat = widget.log?.lat;
    _lng = widget.log?.lng;
    _loadWorkIfNeeded();
  }

  Future<void> _loadWorkIfNeeded() async {
    String? workId = widget.log?.workId ?? widget.preselectedWorkId;
    if (workId != null) {
      final work = await _dbService.getWorkById(workId);
      if (mounted) setState(() => _selectedWork = work);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _technicianController.dispose();
    super.dispose();
  }

  /// Captura la ubicación GPS actual.
  Future<void> _captureLocation() async {
    setState(() => _isCapturingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Activa el servicio de ubicación')),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Permiso de ubicación denegado')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permiso denegado permanentemente. Actívalo en configuración.')),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      if (mounted) {
        setState(() {
          _lat = position.latitude;
          _lng = position.longitude;
        });

        // Geocodificación inversa: obtener dirección legible
        try {
          final placemarks = await placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          );
          if (placemarks.isNotEmpty && mounted) {
            final place = placemarks.first;
            final address = [
              place.street,
              place.subLocality,
              place.locality,
              place.administrativeArea,
            ].where((e) => e?.isNotEmpty ?? false).join(', ');
            setState(() => _locationAddress = address.isNotEmpty ? address : 'Dirección no disponible');
          }
        } catch (_) {
          // Si falla la geocodificación, mostramos coordenadas
          if (mounted) {
            setState(() => _locationAddress = '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}');
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al obtener ubicación: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isCapturingLocation = false);
    }
  }

  /// Toma una foto con la cámara y la sube a Supabase Storage.
  Future<void> _takePhoto() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile == null) return;

      setState(() => _isLoading = true);

      Uint8List bytes;
      if (kIsWeb) {
        bytes = await pickedFile.readAsBytes();
      } else {
        bytes = await File(pickedFile.path).readAsBytes();
      }

      // Subimos la foto directamente a la carpeta final del log usando el
      // ID generado en initState, eliminando la necesidad de renombrar
      // archivos temporales después de guardar.
      final path = await _dbService.uploadMaintenancePhoto(_logId, bytes);

      if (path != null && mounted) {
        setState(() => _photoPaths.add(path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir foto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Selecciona una foto desde la galería y la sube a Supabase Storage.
  Future<void> _pickPhotoFromGallery() async {
    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (pickedFile == null) return;

      setState(() => _isLoading = true);

      Uint8List bytes;
      if (kIsWeb) {
        bytes = await pickedFile.readAsBytes();
      } else {
        bytes = await File(pickedFile.path).readAsBytes();
      }

      // Misma lógica que _takePhoto: usamos el ID final del log para que
      // la galería de fotos quede organizada correctamente desde el inicio.
      final path = await _dbService.uploadMaintenancePhoto(_logId, bytes);

      if (path != null && mounted) {
        setState(() => _photoPaths.add(path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir foto: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Abre diálogo para seleccionar una obra.
  Future<void> _selectWork() async {
    final worksStream = _dbService.getWorks();
    final selected = await showDialog<Work>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seleccionar Obra'),
        content: SizedBox(
          width: double.maxFinite,
          child: StreamBuilder<List<Work>>(
            stream: worksStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final works = snapshot.data ?? [];
              if (works.isEmpty) {
                return const Text('No hay obras registradas.');
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: works.length,
                itemBuilder: (context, index) {
                  final work = works[index];
                  return ListTile(
                    title: Text(work.name),
                    subtitle: work.address != null ? Text(work.address!) : null,
                    onTap: () => Navigator.pop(context, work),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (selected != null) {
      setState(() => _selectedWork = selected);
    }
  }

  /// Guarda la bitácora en Supabase.
  Future<void> _saveLog() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final log = MaintenanceLog(
        // Usamos el ID generado en initState para mantener la misma carpeta
        // de Storage que ya contiene las fotos subidas durante la edición.
        id: _logId,
        workId: _selectedWork?.id,
        title: _titleController.text,
        description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
        technicianName: _technicianController.text.isEmpty ? null : _technicianController.text,
        date: _selectedDate,
        photos: _photoPaths,
        lat: _lat,
        lng: _lng,
      );

      if (_isEditing) {
        await _dbService.updateMaintenanceLog(log);
      } else {
        await _dbService.addMaintenanceLog(log);

        // Crear recordatorio si se solicitó
        if (_scheduleReminder && _reminderDate != null) {
          await _dbService.addNotification(
            app.Notification(
              title: 'Próxima visita: ${_titleController.text}',
              description: _descriptionController.text.isEmpty
                  ? 'Recordatorio programado desde bitácora'
                  : _descriptionController.text,
              type: app.NotificationType.visit,
              scheduledAt: _reminderDate!,
              workId: _selectedWork?.id,
            ),
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Bitácora actualizada' : 'Bitácora creada'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Selecciona la fecha de la bitácora.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  /// Selecciona la fecha del recordatorio.
  Future<void> _pickReminderDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _reminderDate ?? _selectedDate.add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _reminderDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFormat = DateFormat.yMMMMd('es_CL');

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: _isLoading ? null : _saveLog,
              icon: const Icon(BootstrapIcons.cloud_upload_fill),
              label: const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _isLoading && _photoPaths.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 36),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'Editar Bitácora' : 'Nueva Bitácora',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: cs.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Documenta la visita técnica con fotos y ubicación.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                        ).animate().fadeIn(delay: 100.ms),
                        const SizedBox(height: 32),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              children: [
                                // Título
                                TextFormField(
                                  controller: _titleController,
                                  validator: (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null,
                                  decoration: const InputDecoration(
                                    labelText: 'Título de la visita',
                                    prefixIcon: Icon(BootstrapIcons.journal_text),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Descripción
                                TextFormField(
                                  controller: _descriptionController,
                                  maxLines: 4,
                                  decoration: const InputDecoration(
                                    labelText: 'Descripción de actividades',
                                    prefixIcon: Icon(BootstrapIcons.card_text),
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Técnico
                                TextFormField(
                                  controller: _technicianController,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombre del técnico',
                                    prefixIcon: Icon(BootstrapIcons.person_badge),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Fecha
                                ListTile(
                                  onTap: _pickDate,
                                  leading: CircleAvatar(
                                    backgroundColor: cs.primary.withValues(alpha: 0.1),
                                    foregroundColor: cs.primary,
                                    child: const Icon(BootstrapIcons.calendar_event),
                                  ),
                                  title: Text(
                                    dateFormat.format(_selectedDate),
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: const Text('Fecha de la visita'),
                                  trailing: const Icon(BootstrapIcons.chevron_right),
                                ),
                                const SizedBox(height: 20),
                                // Obra
                                ListTile(
                                  onTap: _selectWork,
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                    foregroundColor: Theme.of(context).colorScheme.primary,
                                    child: const Icon(BootstrapIcons.building),
                                  ),
                                  title: Text(
                                    _selectedWork?.name ?? 'Asociar a obra (opcional)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: _selectedWork == null ? cs.onSurfaceVariant : cs.onSurface,
                                    ),
                                  ),
                                  subtitle: Text(_selectedWork?.address ?? 'Toca para buscar obras'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (_selectedWork != null)
                                        IconButton(
                                          icon: const Icon(BootstrapIcons.x_lg, size: 18),
                                          onPressed: () => setState(() => _selectedWork = null),
                                          tooltip: 'Quitar obra',
                                        ),
                                      const Icon(BootstrapIcons.chevron_right),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Ubicación GPS
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Geolocalización',
                                            style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                                          ),
                                          if (_lat != null && _lng != null)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(BootstrapIcons.check_circle_fill, color: Theme.of(context).colorScheme.primary, size: 14),
                                                  const SizedBox(width: 4),
                                                  Text('Capturada', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      if (_lat != null && _lng != null) ...[
                                        if (_locationAddress != null) ...[
                                          Text(
                                            _locationAddress!,
                                            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Lat: ${_lat!.toStringAsFixed(6)} | Lng: ${_lng!.toStringAsFixed(6)}',
                                            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant, fontFamily: 'monospace'),
                                          ),
                                        ] else ...[
                                          Text(
                                            'Lat: ${_lat!.toStringAsFixed(6)}\nLng: ${_lng!.toStringAsFixed(6)}',
                                            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontFamily: 'monospace'),
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                      ],
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: _isCapturingLocation ? null : _captureLocation,
                                          icon: _isCapturingLocation
                                              ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary))
                                              : const Icon(BootstrapIcons.geo_fill),
                                          label: Text(_isCapturingLocation ? 'Obteniendo...' : 'Capturar ubicación actual'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

                        const SizedBox(height: 24),

                        // Recordatorio de próxima visita
                        if (!_isEditing)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(BootstrapIcons.alarm, color: cs.primary, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Programar próxima visita',
                                        style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  CheckboxListTile(
                                    title: const Text('Crear recordatorio'),
                                    subtitle: const Text('Se agregará a tu lista de recordatorios'),
                                    value: _scheduleReminder,
                                    onChanged: (value) => setState(() => _scheduleReminder = value ?? false),
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  if (_scheduleReminder) ...[
                                    const SizedBox(height: 8),
                                    ListTile(
                                      onTap: _pickReminderDate,
                                      leading: CircleAvatar(
                                        backgroundColor: cs.primary.withValues(alpha: 0.1),
                                        foregroundColor: cs.primary,
                                        child: const Icon(BootstrapIcons.calendar_event),
                                      ),
                                      title: Text(
                                        _reminderDate != null
                                            ? dateFormat.format(_reminderDate!)
                                            : 'Seleccionar fecha',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: _reminderDate == null ? cs.onSurfaceVariant : cs.onSurface,
                                        ),
                                      ),
                                      subtitle: const Text('Fecha de la próxima visita'),
                                      trailing: const Icon(BootstrapIcons.chevron_right),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.1),

                        const SizedBox(height: 24),

                        // Fotos
                        Text(
                          'Fotos (${_photoPaths.length})',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        if (_photoPaths.isEmpty)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Row(
                                children: [
                                  Icon(BootstrapIcons.camera, color: cs.onSurfaceVariant),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Aún no hay fotos. Toma una foto desde el botón de abajo.',
                                      style: TextStyle(color: cs.onSurfaceVariant),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          SizedBox(
                            height: 120,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              itemCount: _photoPaths.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final path = _photoPaths[index];
                                return Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      // Usamos MaintenancePhotoImage para soportar tanto URLs
                                      // antiguas como paths nuevos con signed URLs.
                                      child: MaintenancePhotoImage(
                                        photo: path,
                                        width: 120,
                                        height: 120,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: GestureDetector(
                                        onTap: () => setState(() => _photoPaths.removeAt(index)),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.6),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(BootstrapIcons.x_lg, color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Tooltip(
            message: 'Seleccionar de galería',
            child: FloatingActionButton.small(
              heroTag: 'maintenance_log_gallery',
              onPressed: _isLoading ? null : _pickPhotoFromGallery,
              backgroundColor: cs.surfaceContainerHighest,
              foregroundColor: cs.primary,
              child: const Icon(BootstrapIcons.image_fill),
            ),
          ),
          const SizedBox(height: 8),
          Tooltip(
            message: 'Tomar foto',
            child: FloatingActionButton(
              heroTag: 'maintenance_log_camera',
              onPressed: _isLoading ? null : _takePhoto,
              backgroundColor: cs.primary,
              foregroundColor: Colors.white,
              child: const Icon(BootstrapIcons.camera_fill),
            ),
          ),
        ],
      ),
    );
  }
}
