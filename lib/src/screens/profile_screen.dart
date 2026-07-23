import 'dart:io';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/services/app_lock_service.dart';
import 'package:cotizapp/src/services/secure_storage_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/theme/theme_provider.dart';
import 'package:cotizapp/src/utils/formatters.dart';
import 'package:cotizapp/src/utils/validators.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:cotizapp/src/widgets/usage_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Formatea un RUT almacenado como digitos (ej: 123456789) a formato de
/// visualizacion (ej: 12.345.678-9).
String formatRutForDisplay(String? rut) {
  if (rut == null || rut.isEmpty) return '';
  final digits = rut.replaceAll(RegExp(r'[^0-9K]'), '').toUpperCase();
  if (digits.isEmpty) return '';
  if (digits.length == 1) return digits;

  final dvIndex = digits.length - 1;
  final body = digits.substring(0, dvIndex);
  final dv = digits[dvIndex];

  final buffer = StringBuffer();
  for (var i = 0; i < body.length; i++) {
    if (i > 0 && (body.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(body[i]);
  }
  buffer.write('-$dv');
  return buffer.toString();
}

/// Pantalla de configuración del perfil de empresa.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();

  late TextEditingController _nameController;
  late TextEditingController _rutController;
  late TextEditingController _addressController;
  late TextEditingController _giroController;
  late TextEditingController _comunaController;
  late TextEditingController _cityController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _signaturePasswordController;

  Uint8List? _selectedLogoBytes;
  String? _currentLogoUrl;
  String? _localLogoPath;
  String? _digitalSignaturePath;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _rutController = TextEditingController();
    _addressController = TextEditingController();
    _giroController = TextEditingController();
    _comunaController = TextEditingController();
    _cityController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _signaturePasswordController = TextEditingController();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _dbService.getProfile();

      if (mounted) {
        Uint8List? logoBytes;
        if (profile?.localLogoPath != null && !kIsWeb) {
          final localFile = File(profile!.localLogoPath!);
          if (await localFile.exists()) {
            logoBytes = await localFile.readAsBytes();
          }
        }

        setState(() {
          if (profile != null) {
            _nameController.text = profile.name;
            _rutController.text = formatRutForDisplay(profile.rut);
            _addressController.text = profile.address;
            _giroController.text = profile.giro;
            _comunaController.text = profile.comuna;
            _cityController.text = profile.city;
            // Quita prefijo 56 si fue guardado con el (la UI lo muestra via prefixText)
            final rawPhone = profile.phone.replaceAll(RegExp(r'[^0-9]'), '');
            _phoneController.text = rawPhone.startsWith('56') ? rawPhone.substring(2) : rawPhone;
            _emailController.text = profile.email;
            _currentLogoUrl = profile.logoUrl;
            _localLogoPath = profile.localLogoPath;
            _digitalSignaturePath = profile.digitalSignaturePath;
            _signaturePasswordController.text = profile.digitalSignaturePassword ?? '';
            _selectedLogoBytes = logoBytes;
          }
        });
      }
    } catch (e) {
      debugPrint('Error cargando perfil: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _rutController.dispose();
    _addressController.dispose();
    _giroController.dispose();
    _comunaController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _signaturePasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      
      if (kIsWeb) {
        setState(() {
          _selectedLogoBytes = bytes;
          _currentLogoUrl = null;
          _localLogoPath = null;
        });
        return;
      }

      final appDocDir = await getApplicationDocumentsDirectory();
      final fileName = 'logo_${DateTime.now().millisecondsSinceEpoch}.${pickedFile.name.split('.').last.toLowerCase()}';
      final localFile = File(p.join(appDocDir.path, fileName));
      await localFile.writeAsBytes(bytes);

      setState(() {
        _selectedLogoBytes = bytes;
        _currentLogoUrl = null;
        _localLogoPath = localFile.path;
      });
    }
  }

  Future<void> _pickSignature() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['p12', 'pfx'],
    );

    if (result != null) {
      setState(() {
        _digitalSignaturePath = kIsWeb ? result.files.single.name : result.files.single.path;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      String? logoUrl = _currentLogoUrl;

      if (kIsWeb && _selectedLogoBytes != null && _currentLogoUrl == null) {
        final uploadedUrl = await _dbService.uploadLogo(_selectedLogoBytes!);
        if (uploadedUrl != null) logoUrl = uploadedUrl;
      } else if (!kIsWeb && _localLogoPath != null) {
        final file = File(_localLogoPath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final uploadedUrl = await _dbService.uploadLogo(bytes);
          if (uploadedUrl != null) logoUrl = uploadedUrl;
        }
      }

      // Sanitiza RUT y teléfono antes de persistir para almacenar solo valores limpios.
      final sanitizedRut = _rutController.text.replaceAll(RegExp(r'[.\-\s]'), '');
      // Guarda solo dígitos sin prefijo 56 (la UI ya lo muestra con prefixText)
      final sanitizedPhone = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');

      final newProfile = CompanyProfile(
        name: _nameController.text,
        rut: sanitizedRut,
        address: _addressController.text,
        giro: _giroController.text,
        comuna: _comunaController.text,
        city: _cityController.text,
        phone: sanitizedPhone,
        email: _emailController.text,
        logoUrl: logoUrl,
        localLogoPath: _localLogoPath,
        hasDigitalSignature: _digitalSignaturePath != null,
        digitalSignaturePath: _digitalSignaturePath,
        digitalSignaturePassword: _signaturePasswordController.text,
      );

      await _dbService.saveProfile(newProfile);
      
      if (!mounted) return;
      
      setState(() {
        _currentLogoUrl = logoUrl;
        _selectedLogoBytes = null;
        _localLogoPath = null;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil guardado con éxito.')),
      );
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ModernBackground(
      constrainWidth: true,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Perfil de Empresa',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onSurface,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Personaliza tu marca para que tus cotizaciones destaquen.',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
              ),
              const SizedBox(height: 24),
              
              // Card de Logo
              _buildCard(
                child: Row(
                  children: [
                    _LogoPreview(
                      logoBytes: _selectedLogoBytes,
                      logoUrl: _currentLogoUrl,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Logo Corporativo',
                            style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Formatos PNG o JPG.',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _isSaving ? null : _pickImage,
                            icon: const Icon(BootstrapIcons.upload, size: 18),
                            label: const Text('Subir Logo'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Card de Información de Empresa
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Datos de Facturación',
                      style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                    const SizedBox(height: 20),
                    _buildTextField(
                      controller: _nameController,
                      label: 'Nombre o Razón Social',
                      icon: BootstrapIcons.building_fill,
                      validator: (value) => (value == null || value.isEmpty) ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _rutController,
                      label: 'RUT de la Empresa',
                      icon: BootstrapIcons.card_heading,
                      inputFormatters: [AppFormatters.rut],
                      validator: (value) => AppValidators.isValidRut(value),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _giroController,
                      label: 'Giro (Actividad Económica)',
                      icon: BootstrapIcons.briefcase_fill,
                      validator: (value) => (value == null || value.isEmpty) ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _addressController,
                      label: 'Dirección Comercial',
                      icon: BootstrapIcons.geo_alt_fill,
                      validator: (value) => (value == null || value.isEmpty) ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _comunaController,
                            label: 'Comuna',
                            icon: BootstrapIcons.map_fill,
                            validator: (value) => (value == null || value.isEmpty) ? 'Requerido' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _cityController,
                            label: 'Ciudad',
                            icon: BootstrapIcons.globe,
                            validator: (value) => (value == null || value.isEmpty) ? 'Requerido' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _phoneController,
                            label: 'Teléfono',
                            icon: BootstrapIcons.telephone_fill,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [AppFormatters.chilePhone],
                            validator: (value) => AppValidators.isValidChilePhone(value),
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            prefixText: '+56 ',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            controller: _emailController,
                            label: 'Email Corporativo',
                            icon: BootstrapIcons.envelope_fill,
                            keyboardType: TextInputType.emailAddress,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Card de Firma Digital
              _buildCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Certificado Digital (Firma)',
                      style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Necesario para emitir Facturas y Boletas Electrónicas.',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (_digitalSignaturePath != null) 
                            ? cs.primary.withValues(alpha: 0.2)
                            : cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          BootstrapIcons.patch_check_fill,
                          color: (_digitalSignaturePath != null) ? cs.primary : cs.onSurfaceVariant,
                        ),
                      ),
                      title: Text(
                        (_digitalSignaturePath != null) ? 'Certificado Cargado' : 'Sin Certificado',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        (_digitalSignaturePath != null)
                          ? (kIsWeb ? _digitalSignaturePath! : p.basename(_digitalSignaturePath!))
                          : 'Sube tu archivo .p12 o .pfx',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: SizedBox(
                        width: 100,
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : _pickSignature,
                          child: const Text('Cargar'),
                        ),
                      ),
                    ),
                    if (_digitalSignaturePath != null) ...[
                      const SizedBox(height: 12),
                      _buildTextField(
                        controller: _signaturePasswordController,
                        label: 'Contraseña del Certificado',
                        icon: BootstrapIcons.key_fill,
                        obscureText: true,
                      ),
                    ],
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Botón Guardar
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
                  icon: _isSaving 
                      ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: cs.onPrimary))
                      : const Icon(BootstrapIcons.save_fill),
                  label: Text(_isSaving ? 'Guardando...' : 'Guardar Todos los Cambios'),
                ),
              ),

              const SizedBox(height: 16),
              
              // Card de Apariencia
              _buildAppearanceCard(context),
              
              const SizedBox(height: 16),
              
              // Card de Suscripción
              _buildSubscriptionCard(context),
              
              const SizedBox(height: 16),
              
              // Panel de consumo de recursos
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
                ),
                child: const UsageDashboard(),
              ),
              
              const SizedBox(height: 16),
              
              // Card de Seguridad
              _buildSecurityCard(context),
              
              const SizedBox(height: 16),
              
              // Card de Privacidad
              _buildPrivacyCard(context),
              
              const SizedBox(height: 32),
          ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline, width: 1),
      ),
      child: child,
    );
  }

  Widget _buildAppearanceCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = _safeThemeProvider;
    
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Apariencia', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 8),
          Text('Personaliza colores, tema y texto.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          const SizedBox(height: 20),
          
          // Tema
          Text('Tema', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: cs.onSurface)),
          const SizedBox(height: 8),
          if (provider != null)
            _buildChoiceRow(
              values: ThemeMode.values,
              current: provider.themeMode,
              labels: const {ThemeMode.system: 'Sistema', ThemeMode.light: 'Claro', ThemeMode.dark: 'Oscuro'},
              onSelect: (v) => provider.setThemeMode(v),
            ),
          
          const Divider(height: 24),
          
          // Color de acento
          Text('Color de acento', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: cs.onSurface)),
          const SizedBox(height: 8),
          if (provider != null)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: AccentColor.values.map((accent) {
                final isSelected = provider.accentColor == accent;
                return GestureDetector(
                  onTap: () => provider.setAccentColor(accent),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? cs.onSurface : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: isSelected ? Icon(BootstrapIcons.check, color: Colors.white, size: 18) : null,
                  ),
                );
              }).toList(),
            ),
          
          const Divider(height: 24),
          
          // Tamaño de fuente
          Text('Tamaño de fuente', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: cs.onSurface)),
          const SizedBox(height: 8),
          if (provider != null)
            _buildChoiceRow(
              values: FontScale.values,
              current: provider.fontScale,
              labels: const {FontScale.small: 'Pequeña', FontScale.normal: 'Normal', FontScale.large: 'Grande'},
              onSelect: (v) => provider.setFontScale(v),
            ),
        ],
      ),
    );
  }

  Widget _buildChoiceRow<T>({
    required List<T> values,
    required T current,
    required Map<T, String> labels,
    required void Function(T) onSelect,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values.map((value) {
        final isSelected = current == value;
        return GestureDetector(
          onTap: () => onSelect(value),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? cs.primary : cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? cs.primary : cs.outline,
                width: 1,
              ),
            ),
            child: Text(
              labels[value] ?? value.toString(),
              style: TextStyle(
                color: isSelected ? cs.onPrimary : cs.onSurface,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  ThemeProvider? get _safeThemeProvider {
    try {
      return ThemeProvider.instance;
    } catch (_) {
      return null;
    }
  }

  Widget _buildSubscriptionCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ValueListenableBuilder<CompanyProfile?>(
      valueListenable: _dbService.profileNotifier,
      builder: (context, profile, _) {
        final isPaid = profile?.isPaid ?? false;
        final isEnterprise = profile?.isEnterprise ?? false;
        final planName = isEnterprise
            ? 'Enterprise'
            : (isPaid ? 'Profesional' : 'Gratis');
        final limitText = isPaid
            ? 'Ilimitado'
            : '${profile?.quotesLimit ?? 10} cotizaciones/mes';

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                onTap: () => context.push('/plans'),
                leading: CircleAvatar(
                  backgroundColor: isEnterprise
                      ? const Color(0xFF8B5CF6).withValues(alpha: 0.12)
                      : cs.primary.withValues(alpha: 0.12),
                  foregroundColor: isPaid
                      ? (isEnterprise ? const Color(0xFF8B5CF6) : cs.primary)
                      : cs.onSurfaceVariant,
                  child: Icon(BootstrapIcons.gem),
                ),
                title: Text(
                  'Tu plan',
                  style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                ),
                subtitle: Text(
                  '$planName · $limitText',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                trailing: const Icon(BootstrapIcons.chevron_right),
              ),
              if (isPaid) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/cancel-subscription'),
                      icon: Icon(BootstrapIcons.x_circle, size: 18, color: cs.error),
                      label: Text(
                        'Cancelar suscripción',
                        style: TextStyle(color: cs.error, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: cs.error.withValues(alpha: 0.3)),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSecurityCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final lockService = AppLockService();
    final storage = SecureStorageService();

    return StatefulBuilder(
      builder: (context, setModalState) {
        return FutureBuilder<bool>(
          future: storage.isLockEnabled(),
          builder: (context, snapshot) {
            final lockEnabled = snapshot.data ?? false;

            return _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Seguridad', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
                  const SizedBox(height: 8),
                  Text('Protege el acceso a tu app con PIN o biometría.', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 20),

                  // Toggle de bloqueo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bloqueo al salir de la app', style: TextStyle(fontWeight: FontWeight.w500, color: cs.onSurface)),
                          Text('Requiere autenticación al volver a la app', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ],
                      ),
                  Switch(
                    value: lockEnabled,
                    onChanged: (value) async {
                      await storage.setLockEnabled(value);
                      if (value) {
                        final existingPin = await storage.hasPin();
                        if (!existingPin) {
                          if (context.mounted) {
                            await _showCreatePinDialog(context, storage);
                          }
                        }
                      }
                      setModalState(() {});
                      setState(() {});
                    },
                  ),
                    ],
                  ),

                  if (lockEnabled) ...[
                    const Divider(height: 24),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(BootstrapIcons.key_fill, color: cs.primary),
                      ),
                      title: Text('Cambiar PIN', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Actualiza tu código de acceso', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                      trailing: Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant),
                      onTap: () => _showChangePinDialog(context, storage),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(BootstrapIcons.trash, color: Theme.of(context).colorScheme.error),
                      ),
                      title: Text('Eliminar PIN', style: TextStyle(fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.error)),
                      subtitle: Text('Desactiva el bloqueo por PIN', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                      trailing: Icon(BootstrapIcons.chevron_right, color: Theme.of(context).colorScheme.error),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Eliminar PIN'),
                            content: const Text('¿Estás seguro de que deseas eliminar tu PIN? El bloqueo de la app se desactivará.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await storage.clearAll();
                          lockService.isLocked.value = false;
                          setModalState(() {});
                          setState(() {});
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('PIN eliminado y bloqueo desactivado')),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCreatePinDialog(BuildContext context, SecureStorageService storage) async {
    String pin = '';
    String confirmPin = '';
    bool isConfirming = false;
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(isConfirming ? 'Confirma tu PIN' : 'Crea un PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isConfirming ? 'Ingresa el mismo PIN nuevamente' : 'Elige un código de 4 a 6 dígitos',
                  style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(6, (index) {
                    final filled = index < (isConfirming ? confirmPin.length : pin.length);
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: filled ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (int i = 1; i <= 9; i++)
                      _buildPinButton('$i', (digit) {
                        final currentPin = isConfirming ? confirmPin : pin;
                        if (currentPin.length < 6) {
                          setDialogState(() {
                            if (isConfirming) {
                              confirmPin += digit;
                            } else {
                              pin += digit;
                            }
                            error = null;
                          });
                        }
                      }),
                    _buildPinButton('←', (_) {
                      setDialogState(() {
                        if (isConfirming) {
                          if (confirmPin.isNotEmpty) confirmPin = confirmPin.substring(0, confirmPin.length - 1);
                        } else {
                          if (pin.isNotEmpty) pin = pin.substring(0, pin.length - 1);
                        }
                        error = null;
                      });
                    }, isBackspace: true),
                    _buildPinButton('0', (digit) {
                      final currentPin = isConfirming ? confirmPin : pin;
                      if (currentPin.length < 6) {
                        setDialogState(() {
                          if (isConfirming) {
                            confirmPin += digit;
                          } else {
                            pin += digit;
                          }
                          error = null;
                        });
                      }
                    }),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  AppLockService().isLocked.value = false;
                },
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  final currentPin = isConfirming ? confirmPin : pin;
                  if (currentPin.length < 4) {
                    setDialogState(() => error = 'El PIN debe tener al menos 4 dígitos');
                    return;
                  }
                  if (!isConfirming) {
                    setDialogState(() {
                      isConfirming = true;
                      confirmPin = '';
                      error = null;
                    });
                  } else {
                    if (pin != confirmPin) {
                      setDialogState(() {
                        error = 'Los PIN no coinciden';
                        confirmPin = '';
                      });
                      return;
                    }
                    storage.savePin(pin);
                    Navigator.pop(dialogContext);
                  }
                },
                child: Text(isConfirming ? 'Confirmar' : 'Siguiente'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showChangePinDialog(BuildContext context, SecureStorageService storage) async {
    await storage.clearAll();
    if (context.mounted) {
      await _showCreatePinDialog(context, storage);
    }
  }

  Widget _buildPinButton(String label, Function(String) onTap, {bool isBackspace = false}) {
    return GestureDetector(
      onTap: () => onTap(label),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isBackspace ? Theme.of(context).colorScheme.error.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: isBackspace ? Theme.of(context).colorScheme.error : null,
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
    bool obscureText = false,
    List<TextInputFormatter>? inputFormatters,
    AutovalidateMode? autovalidateMode,
    String? prefixText,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      inputFormatters: inputFormatters,
      autovalidateMode: autovalidateMode,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        prefixText: prefixText,
      ),
    );
  }

  /// Card de privacidad y derechos ARCO según Ley 21.719.
  Widget _buildPrivacyCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Privacidad', style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface)),
          const SizedBox(height: 8),
          Text(
            'Conoce y ejerce tus derechos sobre tus datos personales.',
            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              foregroundColor: cs.primary,
              child: const Icon(BootstrapIcons.shield_lock),
            ),
            title: const Text('Política de Privacidad', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('Cómo tratamos tus datos personales', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            trailing: Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant),
            onTap: () => context.push('/privacy-policy'),
          ),
          const Divider(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              foregroundColor: cs.primary,
              child: const Icon(BootstrapIcons.file_text),
            ),
            title: const Text('Términos de Uso', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('Condiciones del servicio', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            trailing: Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant),
            onTap: () => context.push('/terms-of-service'),
          ),
          const Divider(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: cs.primary.withValues(alpha: 0.12),
              foregroundColor: cs.primary,
              child: const Icon(BootstrapIcons.person_check),
            ),
            title: const Text('Mis derechos ARCO', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('Acceso, rectificación, cancelación y oposición', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            trailing: Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant),
            onTap: () => context.push('/privacy-request'),
          ),
        ],
      ),
    );
  }
}

class _LogoPreview extends StatelessWidget {
  final Uint8List? logoBytes;
  final String? logoUrl;

  const _LogoPreview({required this.logoBytes, required this.logoUrl});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget avatarChild;

    if (logoBytes != null) {
      // Logo seleccionado recientemente (en memoria)
      avatarChild = Image.memory(logoBytes!, fit: BoxFit.cover);
    } else if (logoUrl != null && logoUrl!.isNotEmpty) {
      // Logo desde URL (Supabase Storage) - prioridad alta
      avatarChild = Image.network(
        logoUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: CircularProgressIndicator(
              value: progress.expectedTotalBytes != null
                  ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                  : null,
              strokeWidth: 2,
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(BootstrapIcons.image, color: cs.onSurfaceVariant, size: 24),
              const SizedBox(height: 4),
              Text('Error al cargar', style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
            ],
          );
        },
      );
    } else {
      // Sin logo disponible - placeholder corporativo
      avatarChild = Icon(BootstrapIcons.building, color: cs.onSurfaceVariant, size: 32);
    }

    return Container(
      height: 100,
      width: 100,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: ClipRRect(borderRadius: BorderRadius.circular(14), child: avatarChild),
      ),
    );
  }
}
