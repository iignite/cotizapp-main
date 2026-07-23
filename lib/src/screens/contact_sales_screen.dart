import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Formulario de contacto para empresas con necesidades especiales.
///
/// Es solo UI mock. Al enviar muestra un snackbar de confirmación.
class ContactSalesScreen extends StatefulWidget {
  const ContactSalesScreen({super.key});

  @override
  State<ContactSalesScreen> createState() => _ContactSalesScreenState();
}

class _ContactSalesScreenState extends State<ContactSalesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();

  bool _isSending = false;

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSending = true);

    // Simula envío (2 segundos).
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    setState(() => _isSending = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Mensaje enviado. Te contactaremos pronto.'),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );

    // Limpia el formulario.
    _nameController.clear();
    _emailController.clear();
    _companyController.clear();
    _phoneController.clear();
    _messageController.clear();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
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
        title: const Text('Hablemos de tu negocio'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contáctanos',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                      letterSpacing: -0.5,
                    ),
              ).animate().fadeIn().slideX(begin: -0.1),
              const SizedBox(height: 6),
              Text(
                'Cuéntanos qué necesitas y te contactaremos a la brevedad.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 32),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo',
                            prefixIcon: Icon(BootstrapIcons.person),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(BootstrapIcons.envelope),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Campo requerido';
                            if (!v.contains('@')) return 'Correo inválido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _companyController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de la empresa',
                            prefixIcon: Icon(BootstrapIcons.building),
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Teléfono',
                            prefixIcon: Icon(BootstrapIcons.telephone),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _messageController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: '¿Qué necesitas?',
                            prefixIcon: Icon(BootstrapIcons.chat_left_text),
                            alignLabelWithHint: true,
                          ),
                          validator: (v) => (v == null || v.isEmpty) ? 'Campo requerido' : null,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _isSending ? null : _sendMessage,
                            icon: _isSending
                                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(BootstrapIcons.send_fill),
                            label: Text(
                              _isSending ? 'Enviando...' : 'Enviar mensaje',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

              const SizedBox(height: 24),

              Center(
                child: TextButton.icon(
                  onPressed: () => context.push('/plans'),
                  icon: const Icon(BootstrapIcons.arrow_left),
                  label: const Text('Volver a planes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
