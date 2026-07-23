import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

/// Formulario para crear o editar una obra/proyecto.
///
/// Si se recibe una obra existente, la edita; de lo contrario, crea una nueva.
/// Incluye captura de coordenadas GPS para geolocalización.
class WorkFormScreen extends StatefulWidget {
  final Work? work;

  const WorkFormScreen({super.key, this.work});

  @override
  State<WorkFormScreen> createState() => _WorkFormScreenState();
}

class _WorkFormScreenState extends State<WorkFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _addressController;

  Client? _selectedClient;
  double? _lat;
  double? _lng;
  bool _isLoading = false;
  bool _isGettingLocation = false;

  bool get _isEditing => widget.work != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.work?.name);
    _descriptionController = TextEditingController(text: widget.work?.description);
    _addressController = TextEditingController(text: widget.work?.address);
    _lat = widget.work?.lat;
    _lng = widget.work?.lng;
    _loadClientIfEditing();
  }

  Future<void> _loadClientIfEditing() async {
    if (widget.work?.clientId != null) {
      final client = await _dbService.getClientById(widget.work!.clientId!);
      if (mounted) {
        setState(() => _selectedClient = client);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  /// Solicita permisos de ubicación y obtiene las coordenadas GPS actuales.
  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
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
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (mounted) {
        setState(() {
          _lat = position.latitude;
          _lng = position.longitude;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ubicación capturada: ${_lat!.toStringAsFixed(6)}, ${_lng!.toStringAsFixed(6)}'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al obtener ubicación: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  /// Guarda la obra en Supabase (crear o actualizar).
  Future<void> _saveWork() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final work = Work(
        id: widget.work?.id,
        clientId: _selectedClient?.id,
        name: _nameController.text,
        description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
        address: _addressController.text.isEmpty ? null : _addressController.text,
        lat: _lat,
        lng: _lng,
      );

      if (_isEditing) {
        await _dbService.updateWork(work);
      } else {
        await _dbService.addWork(work);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Obra actualizada' : 'Obra creada'),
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

  /// Abre el selector de clientes.
  Future<void> _selectClient() async {
    final client = await showDialog<Client>(
      context: context,
      builder: (context) => _ClientPickerDialog(dbService: _dbService),
    );
    if (client != null) {
      setState(() => _selectedClient = client);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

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
              onPressed: _isLoading ? null : _saveWork,
              icon: const Icon(BootstrapIcons.cloud_upload_fill),
              label: Text('Guardar', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _isLoading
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
                          _isEditing ? 'Editar Obra' : 'Nueva Obra',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: cs.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Registra el proyecto o visita técnica.',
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
                                _buildTextField(
                                  controller: _nameController,
                                  label: 'Nombre de la Obra',
                                  icon: BootstrapIcons.building_fill,
                                  validator: (value) =>
                                      (value == null || value.isEmpty) ? 'Campo requerido' : null,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _descriptionController,
                                  label: 'Descripción (opcional)',
                                  icon: BootstrapIcons.journal_text,
                                  maxLines: 3,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _addressController,
                                  label: 'Dirección',
                                  icon: BootstrapIcons.geo_alt_fill,
                                ),
                                const SizedBox(height: 20),
                                // Selector de cliente
                                ListTile(
                                  onTap: _selectClient,
                                  leading: CircleAvatar(
                                    backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                    foregroundColor: Theme.of(context).colorScheme.primary,
                                    child: const Icon(BootstrapIcons.person_check_fill),
                                  ),
                                  title: Text(
                                    _selectedClient?.name ?? 'Selecciona un cliente (opcional)',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: _selectedClient == null
                                              ? cs.onSurfaceVariant
                                              : cs.onSurface,
                                        ),
                                  ),
                                  subtitle: Text(_selectedClient?.rut ?? 'Toca para buscar'),
                                  trailing: const Icon(BootstrapIcons.chevron_right),
                                ),
                                const SizedBox(height: 20),
                                // Sección de GPS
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
                                            'Ubicación GPS',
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
                                        Text(
                                          'Lat: ${_lat!.toStringAsFixed(6)}\nLng: ${_lng!.toStringAsFixed(6)}',
                                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, fontFamily: 'monospace'),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          onPressed: _isGettingLocation ? null : _getCurrentLocation,
                                          icon: _isGettingLocation
                                              ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary))
                                              : const Icon(BootstrapIcons.geo_fill),
                                          label: Text(_isGettingLocation ? 'Obteniendo...' : 'Capturar ubicación actual'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }
}

/// Diálogo para seleccionar un cliente desde la lista existente.
class _ClientPickerDialog extends StatelessWidget {
  final SupabaseDatabaseService dbService;

  const _ClientPickerDialog({required this.dbService});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 500),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Seleccionar Cliente',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<Client>>(
                stream: dbService.getClients(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final clients = snapshot.data ?? [];
                  if (clients.isEmpty) {
                    return const Center(child: Text('No hay clientes registrados'));
                  }
                  return ListView.separated(
                    itemCount: clients.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final client = clients[index];
                      return ListTile(
                        title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(client.rut ?? ''),
                        onTap: () => Navigator.pop(context, client),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
