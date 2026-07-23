import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Pantalla informativa de Términos de Uso del servicio.
///
/// Establece las condiciones bajo las cuales el usuario puede utilizar
/// Cotizapp, incluyendo limitaciones de responsabilidad y uso permitido.
class TermsOfServiceScreen extends StatelessWidget {
  /// Crea una instancia de la pantalla.
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(BootstrapIcons.arrow_left),
          onPressed: () => context.pop(),
        ),
        title: const Text('Términos de Uso'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Términos de Uso',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Última actualización: 18 de junio de 2026',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 24),
              _buildSection(
                context,
                title: '1. Aceptación de los términos',
                content:
                    'Al registrarte y utilizar Cotizapp, aceptas estos términos de uso. Si no estás de acuerdo, no debes utilizar la aplicación.',
              ),
              _buildSection(
                context,
                title: '2. Uso permitido',
                content:
                    'La aplicación está destinada a la creación y gestión de cotizaciones comerciales, facturación electrónica de prueba, bitácoras de mantenimiento y administración de clientes y obras. Queda prohibido usar el servicio para fines ilegales o no autorizados.',
              ),
              _buildSection(
                context,
                title: '3. Cuenta de usuario',
                content:
                    'Eres responsable de mantener la confidencialidad de tus credenciales. Cotizapp no se hace responsable por el acceso no autorizado derivado del mal manejo de la contraseña o PIN por parte del usuario.',
              ),
              _buildSection(
                context,
                title: '4. Facturación electrónica',
                content:
                    'Los documentos tributarios generados dentro de la aplicación son de carácter académico y de prueba, salvo que se configure una integración oficial con el SII. El usuario es responsable de validar la validez legal de los documentos emitidos.',
              ),
              _buildSection(
                context,
                title: '5. Limitación de responsabilidad',
                content:
                    'Cotizapp se entrega "tal cual" sin garantías expresas o implícitas. No nos hacemos responsables por pérdidas directas o indirectas derivadas del uso de la aplicación.',
              ),
              _buildSection(
                context,
                title: '6. Modificaciones',
                content:
                    'Nos reservamos el derecho de modificar estos términos en cualquier momento. Los cambios serán notificados dentro de la aplicación.',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(BuildContext context, {required String title, required String content}) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: TextStyle(color: cs.onSurfaceVariant, height: 1.5),
          ),
        ],
      ),
    );
  }
}
