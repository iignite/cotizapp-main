import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/utils/formatters.dart';
import 'package:cotizapp/src/utils/validators.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Formulario para crear o editar un cliente.
///
/// Si se recibe un cliente existente, lo edita; de lo contrario, crea uno nuevo.
class ClientFormScreen extends StatefulWidget {
  final Client? client;

  const ClientFormScreen({super.key, this.client});

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();
  bool _isLoading = false;

  late final TextEditingController _nameController;
  late final TextEditingController _rutController;
  late final TextEditingController _giroController;
  late final TextEditingController _addressController;
  late final TextEditingController _comunaController;
  late final TextEditingController _cityController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  bool get _isEditing => widget.client != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.client?.name);
    _rutController = TextEditingController(text: widget.client?.rut);
    _giroController = TextEditingController(text: widget.client?.giro);
    _addressController = TextEditingController(text: widget.client?.address);
    _comunaController = TextEditingController(text: widget.client?.comuna);
    _cityController = TextEditingController(text: widget.client?.city);
    _phoneController = TextEditingController(text: widget.client?.phone);
    _emailController = TextEditingController(text: widget.client?.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rutController.dispose();
    _giroController.dispose();
    _addressController.dispose();
    _comunaController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// Guarda el cliente en Supabase (crear o actualizar).
  Future<void> _saveClient() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Sanitiza RUT y teléfono antes de persistir para almacenar solo valores limpios.
      final sanitizedRut = _rutController.text.replaceAll(RegExp(r'[.,\-\s]'), '');
      final nationalPhone = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
      final sanitizedPhone = nationalPhone.startsWith('56') ? nationalPhone : '56$nationalPhone';

      final client = Client(
        id: widget.client?.id,
        name: _nameController.text,
        rut: sanitizedRut,
        giro: _giroController.text,
        address: _addressController.text,
        comuna: _comunaController.text,
        city: _cityController.text,
        phone: sanitizedPhone,
        email: _emailController.text,
      );

      if (_isEditing) {
        await _dbService.updateClient(client);
      } else {
        await _dbService.addClient(client);
      }

      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar cliente: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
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
                          _isEditing ? 'Editar Cliente' : 'Nuevo Cliente',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: -0.5,
                              ),
                        ).animate().fadeIn().slideX(begin: -0.1),
                        const SizedBox(height: 6),
                        Text(
                          'Completa los datos para mantener tu cartera al día.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
                                  label: 'Nombre o Razón Social',
                                  icon: BootstrapIcons.person_fill,
                                  validator: (value) =>
                                      (value == null || value.isEmpty) ? 'Campo requerido' : null,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _rutController,
                                  label: 'RUT (ej: 12.345.678-9)',
                                  icon: BootstrapIcons.card_heading,
                                  inputFormatters: [AppFormatters.rut],
                                  validator: (value) => AppValidators.isValidRut(value),
                                  autovalidateMode: AutovalidateMode.onUserInteraction,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _giroController,
                                  label: 'Giro o Actividad Económica',
                                  icon: BootstrapIcons.briefcase_fill,
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _addressController,
                                  label: 'Dirección Comercial',
                                  icon: BootstrapIcons.geo_alt_fill,
                                  validator: (value) =>
                                      (value == null || value.isEmpty) ? 'Campo requerido' : null,
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _comunaController,
                                        label: 'Comuna',
                                        icon: BootstrapIcons.map_fill,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _cityController,
                                        label: 'Ciudad',
                                        icon: BootstrapIcons.globe,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _phoneController,
                                  label: 'Teléfono de Contacto',
                                  icon: BootstrapIcons.telephone_fill,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [AppFormatters.chilePhone],
                                  validator: (value) => AppValidators.isValidChilePhone(value),
                                  autovalidateMode: AutovalidateMode.onUserInteraction,
                                  prefixText: '+56 ',
                                ),
                                const SizedBox(height: 20),
                                _buildTextField(
                                  controller: _emailController,
                                  label: 'Correo Electrónico',
                                  icon: BootstrapIcons.envelope_fill,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                const SizedBox(height: 32),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    icon: Icon(_isEditing
                                        ? BootstrapIcons.check2_all
                                        : BootstrapIcons.person_plus_fill),
                                    label: Text(
                                      _isEditing ? 'Guardar Cambios' : 'Registrar Cliente',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    onPressed: _saveClient,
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
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    AutovalidateMode? autovalidateMode,
    String? prefixText,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      autovalidateMode: autovalidateMode,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        prefixText: prefixText,
      ),
    );
  }
}
