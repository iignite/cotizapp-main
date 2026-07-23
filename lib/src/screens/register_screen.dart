import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/services/supabase_auth_service.dart';
import 'package:cotizapp/src/utils/formatters.dart';
import 'package:cotizapp/src/utils/validators.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pantalla de registro de nuevos usuarios.
///
/// Permite crear una cuenta mediante correo, contraseña, RUT y nombre de empresa.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _rutController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _acceptedTerms = false;
  final SupabaseAuthService _authService = SupabaseAuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _rutController.dispose();
    _businessNameController.dispose();
    super.dispose();
  }

  /// Registra un nuevo usuario con correo, contraseña, RUT y nombre de empresa.
  ///
  /// Valida el formulario, verifica RUT disponible, crea la cuenta en Supabase Auth
  /// e inserta el perfil en la base de datos.
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes aceptar la Política de Privacidad y los Términos de Uso para continuar.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final sanitizedRut = _rutController.text.trim().replaceAll(RegExp(r'[.,\-\s]'), '');
      await _authService.registerWithRut(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        rut: sanitizedRut,
        businessName: _businessNameController.text.trim(),
      );
      if (mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(BootstrapIcons.check_circle_fill, color: Colors.green, size: 48),
            title: const Text('Cuenta creada'),
            content: const Text('Tu cuenta ha sido creada exitosamente. Ahora puedes iniciar sesion.'),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  context.go('/login');
                },
                child: const Text('Ir al inicio de sesion'),
              ),
            ],
          ),
        );
      }
    } on AuthException catch (e) {
      if (mounted) {
        final msg = e.message.toLowerCase();
        String userMessage;
        if (msg.contains('rate limit')) {
          userMessage = 'Has enviado demasiadas solicitudes. Espera unos minutos antes de intentarlo de nuevo.';
        } else if (msg.contains('already registered') || msg.contains('already exists') || msg.contains('user already')) {
          userMessage = 'Este correo ya está registrado. Intenta iniciar sesión o recuperar tu contraseña.';
        } else if (msg.contains('password')) {
          userMessage = 'La contraseña no cumple los requisitos de seguridad. Usa al menos 6 caracteres.';
        } else {
          userMessage = e.message;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userMessage)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ocurrió un error inesperado. Revisa tu conexión e intenta de nuevo.')),
        );
      }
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
          icon: const Icon(BootstrapIcons.arrow_left),
          onPressed: () => context.pop(),
        ),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Crea tu Cuenta',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ).animate().fadeIn().slideY(begin: -0.2),
                const SizedBox(height: 8),
                Text(
                  'Únete a Cotizapp y empieza a cotizar de forma profesional.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                            controller: _emailController,
                            decoration: const InputDecoration(
                              labelText: 'Correo Electrónico',
                              prefixIcon: Icon(BootstrapIcons.envelope),
                            ),
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) => AppValidators.email(value),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _businessNameController,
                            decoration: const InputDecoration(
                              labelText: 'Nombre / Razón Social',
                              prefixIcon: Icon(BootstrapIcons.building),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Ingresa el nombre de tu empresa';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _rutController,
                            decoration: const InputDecoration(
                              labelText: 'RUT (ej: 12.345.678-9)',
                              prefixIcon: Icon(BootstrapIcons.person_vcard),
                              hintText: '12.345.678-9',
                            ),
                            inputFormatters: [AppFormatters.rut],
                            validator: (value) => AppValidators.isValidRut(value),
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(BootstrapIcons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? BootstrapIcons.eye : BootstrapIcons.eye_slash),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.length < 6) {
                                return 'La contraseña debe tener al menos 6 caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscurePassword,
                            decoration: const InputDecoration(
                              labelText: 'Confirmar Contraseña',
                              prefixIcon: Icon(BootstrapIcons.shield_check),
                            ),
                            validator: (value) {
                              if (value != _passwordController.text) {
                                return 'Las contraseñas no coinciden';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          CheckboxListTile(
                            value: _acceptedTerms,
                            onChanged: (value) => setState(() => _acceptedTerms = value ?? false),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Wrap(
                              children: [
                                Text(
                                  'Acepto la ',
                                  style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                GestureDetector(
                                  onTap: () => context.push('/privacy-policy'),
                                  child: Text(
                                    'Política de Privacidad',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  ' y los ',
                                  style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                GestureDetector(
                                  onTap: () => context.push('/terms-of-service'),
                                  child: Text(
                                    'Términos de Uso',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: _isLoading ? null : _register,
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text('Registrarse'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 300.ms).scale(begin: const Offset(0.9, 0.9)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
