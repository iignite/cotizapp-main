import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Muestra un diálogo modal para seleccionar el tipo de cotización a crear.
///
/// Verifica primero si el usuario puede crear cotizaciones según su plan.
/// Las cotizaciones por partidas (zonas) solo están disponibles en planes
/// Pro o Enterprise.
///
/// [extra] son datos adicionales que se pasan a la pantalla de creación
/// (por ejemplo, datos de una plantilla).
Future<void> showQuoteCreationModal(BuildContext context, {Map<String, dynamic>? extra}) async {
  final dbService = SupabaseDatabaseService();

  CompanyProfile? profile;
  try {
    profile = await dbService.getProfile();
  } catch (_) {
    profile = null;
  }

  try {
    final canCreate = await dbService.canCreateQuote();
    if (!canCreate) {
      if (!context.mounted) return;
      await showLimitReachedDialog(
        context,
        resourceName: 'cotización',
        resourceNamePlural: 'cotizaciones',
        limit: profile?.quotesLimit ?? 10,
      );
      return;
    }
  } catch (_) {
    // Si falla la verificación, permitir crear (fallback)
  }

  if (!context.mounted) return;

  final isFree = profile?.isFree ?? true;

  showDialog(
    context: context,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      surfaceTintColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selecciona el formato',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.primary,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Elige cómo deseas estructurar tu nueva propuesta comercial.',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 24),
            _ModalOption(
              onTap: () {
                Navigator.pop(context);
                context.push('/quotes/new', extra: extra);
              },
              icon: BootstrapIcons.file_earmark_text_fill,
              color: Theme.of(context).colorScheme.primary,
              title: 'Cotización Simple',
              subtitle: 'Ideal para ventas rápidas de productos unitarios.',
            ),
            const SizedBox(height: 12),
            _ModalOption(
              onTap: isFree
                  ? () => _showProRequired(context)
                  : () {
                      Navigator.pop(context);
                      context.push('/new-project-quote', extra: extra);
                    },
              icon: BootstrapIcons.layers_fill,
              color: isFree ? Colors.grey : Theme.of(context).colorScheme.primary,
              title: 'Cotización por Partidas',
              subtitle: isFree
                  ? 'Disponible en Plan Pro o Enterprise.'
                  : 'Estructurada en secciones para proyectos complejos.',
              locked: isFree,
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void _showProRequired(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Función Pro'),
      content: const Text(
        'Las cotizaciones por partidas están disponibles en el Plan Pro o Enterprise.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(context);
            context.push('/plans');
          },
          child: const Text('Ver planes'),
        ),
      ],
    ),
  );
}

/// Widget que representa una opción seleccionable dentro del modal de creación.
class _ModalOption extends StatelessWidget {
  /// Acción a ejecutar al presionar la opción.
  final VoidCallback onTap;

  /// Icono Bootstrap a mostrar.
  final IconData icon;

  /// Color del ícono y acento visual.
  final Color color;

  /// Título de la opción.
  final String title;

  /// Descripción breve de la opción.
  final String subtitle;

  /// Indica si la opción está bloqueada para planes gratuitos.
  final bool locked;

  const _ModalOption({
    required this.onTap,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Theme.of(context).colorScheme.onSurface),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (locked)
              Icon(BootstrapIcons.lock_fill, size: 18, color: Theme.of(context).colorScheme.outline)
            else
              Icon(BootstrapIcons.chevron_right, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
