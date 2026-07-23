import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Tipos de solicitudes de derechos ARCO reconocidos por la Ley 21.719.
enum ArcoType { access, rectification, cancellation, opposition }

/// Extensión para obtener etiquetas legibles de cada tipo ARCO.
extension ArcoTypeLabel on ArcoType {
  String get label {
    switch (this) {
      case ArcoType.access:
        return 'Acceso';
      case ArcoType.rectification:
        return 'Rectificación';
      case ArcoType.cancellation:
        return 'Cancelación';
      case ArcoType.opposition:
        return 'Oposición';
    }
  }

  String get description {
    switch (this) {
      case ArcoType.access:
        return 'Solicitar una copia de tus datos personales.';
      case ArcoType.rectification:
        return 'Solicitar la corrección de datos incorrectos.';
      case ArcoType.cancellation:
        return 'Solicitar la eliminación de tus datos personales.';
      case ArcoType.opposition:
        return 'Oponerte al tratamiento de tus datos para fines específicos.';
    }
  }
}

/// Pantalla para ejercer derechos ARCO de privacidad.
///
/// En una implementación productiva, esta solicitud se enviaría a un backend
/// y se registraría formalmente. En esta versión académica se muestra una
/// confirmación al usuario simulando el envío exitoso.
class PrivacyRequestScreen extends StatefulWidget {
  /// Crea una instancia de la pantalla.
  const PrivacyRequestScreen({super.key});

  @override
  State<PrivacyRequestScreen> createState() => _PrivacyRequestScreenState();
}

class _PrivacyRequestScreenState extends State<PrivacyRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailsController = TextEditingController();
  ArcoType _selectedType = ArcoType.access;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    // Simulamos el envío de la solicitud. En producción aquí se llamaría
    // a un servicio que persista la solicitud en la base de datos.
    await Future.delayed(const Duration(seconds: 1));

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Solicitud de ${_selectedType.label} registrada. Te contactaremos en un plazo de 10 días hábiles.',
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );

    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(BootstrapIcons.arrow_left),
          onPressed: () => context.pop(),
        ),
        title: const Text('Mis derechos de privacidad'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 36),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ejercer derechos ARCO',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'La Ley 21.719 te permite ejercer los derechos de Acceso, Rectificación, Cancelación y Oposición sobre tus datos personales.',
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.5),
                ),
                const SizedBox(height: 24),
                Text(
                  'Tipo de solicitud',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                ),
                const SizedBox(height: 12),
                ...ArcoType.values.map((type) {
                  final isSelected = _selectedType == type;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isSelected ? BootstrapIcons.check_circle_fill : BootstrapIcons.circle,
                      color: isSelected ? cs.primary : cs.onSurfaceVariant,
                    ),
                    title: Text(type.label),
                    subtitle: Text(
                      type.description,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                    onTap: () => setState(() => _selectedType = type),
                  );
                }),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _detailsController,
                  maxLines: 4,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Describe tu solicitud';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'Detalle de la solicitud',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(BootstrapIcons.pencil),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submitRequest,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(BootstrapIcons.send),
                    label: const Text('Enviar solicitud'),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () => context.push('/privacy-policy'),
                    child: const Text('Ver Política de Privacidad'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
