import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Pantalla informativa de Política de Privacidad.
///
/// Cumple con la Ley 21.719 de Chile informando al usuario sobre el
/// tratamiento de sus datos personales, finalidades, derechos ARCO y
/// transferencia internacional de datos a Supabase.
class PrivacyPolicyScreen extends StatelessWidget {
  /// Crea una instancia de la pantalla.
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(BootstrapIcons.arrow_left),
          onPressed: () => context.pop(),
        ),
        title: const Text('Política de Privacidad'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Política de Privacidad',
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
                title: '1. Responsable del tratamiento',
                content:
                    'Cotizapp es responsable del tratamiento de los datos personales que se ingresan en la aplicación. Los datos se almacenan de forma segura en Supabase, un servicio de backend en la nube.',
              ),
              _buildSection(
                context,
                title: '2. Datos personales que recolectamos',
                content:
                    'Recolectamos datos de identificación (nombre, RUT, giro), contacto (teléfono, correo, dirección), datos financieros asociados a cotizaciones y documentos tributarios, geolocalización de obras y bitácoras, firmas digitales de clientes e imágenes de bitácoras.',
              ),
              _buildSection(
                context,
                title: '3. Finalidad del tratamiento',
                content:
                    'Los datos se utilizan exclusivamente para permitir la creación, gestión y exportación de cotizaciones, facturas, boletas y bitácoras de mantenimiento; así como para la administración de clientes, productos y obras.',
              ),
              _buildSection(
                context,
                title: '4. Transferencia internacional de datos',
                content:
                    'Los datos se almacenan en servidores de Supabase que pueden estar ubicados fuera de Chile. Al utilizar la aplicación, el usuario acepta esta transferencia internacional con el fin de operar el servicio.',
              ),
              _buildSection(
                context,
                title: '5. Derechos ARCO',
                content:
                    'El usuario puede ejercer sus derechos de Acceso, Rectificación, Cancelación y Oposición (ARCO) desde la sección "Mis derechos de privacidad" dentro del perfil de usuario.',
              ),
              _buildSection(
                context,
                title: '6. Seguridad de la información',
                content:
                    'Aplicamos medidas técnicas como autenticación segura, almacenamiento encriptado del PIN, Row Level Security (RLS) en la base de datos y URLs firmadas para el acceso a archivos.',
              ),
              _buildSection(
                context,
                title: '7. Contacto',
                content:
                    'Para consultas sobre privacidad o ejercer tus derechos ARCO, utiliza el formulario disponible en tu perfil de usuario.',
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
