import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Diálogo que se muestra cuando el usuario alcanza el límite de su plan
/// o intenta acceder a una funcionalidad exclusiva de Pro.
class LimitReachedDialog extends StatelessWidget {
  /// Nombre del recurso limitado (ej: 'cotizaciones', 'clientes').
  final String resourceName;

  /// Nombre plural del recurso para el texto.
  final String resourceNamePlural;

  /// Cantidad incluida en el plan actual.
  final int limit;

  /// Si es true, la funcionalidad es exclusiva de Pro (no hay límite, está bloqueada).
  final bool isProFeature;

  const LimitReachedDialog({
    super.key,
    required this.resourceName,
    required this.resourceNamePlural,
    this.limit = 0,
    this.isProFeature = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Icon(
            isProFeature ? BootstrapIcons.lock_fill : BootstrapIcons.exclamation_triangle_fill,
            color: isProFeature ? cs.primary : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isProFeature
                  ? 'Función exclusiva de Pro'
                  : 'Límite alcanzado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isProFeature
                ? '$resourceNamePlural está disponible solo en el plan Profesional.'
                : 'Alcanzaste el límite de $limit $resourceNamePlural de tu plan Gratis.',
            style: TextStyle(color: cs.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  cs.primary.withValues(alpha: 0.12),
                  cs.primary.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(BootstrapIcons.lightning_charge_fill, color: cs.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Actualiza tu plan',
                      style: TextStyle(
                        color: cs.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Desbloquea $resourceNamePlural ilimitados, obras, bitácoras, plantillas y más.',
                  style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w500, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Ahora no'),
        ),
        FilledButton.icon(
          onPressed: () {
            Navigator.pop(context);
            context.push('/plans');
          },
          icon: const Icon(BootstrapIcons.gem),
          label: const Text('Suscríbete a Pro'),
        ),
      ],
    );
  }
}

/// Muestra el diálogo de límite alcanzado de forma asíncrona.
Future<void> showLimitReachedDialog(
  BuildContext context, {
  required String resourceName,
  required String resourceNamePlural,
  int limit = 0,
  bool isProFeature = false,
}) async {
  return showDialog(
    context: context,
    builder: (context) => LimitReachedDialog(
      resourceName: resourceName,
      resourceNamePlural: resourceNamePlural,
      limit: limit,
      isProFeature: isProFeature,
    ),
  );
}
