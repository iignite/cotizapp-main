import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla de confirmacion tras un pago exitoso.
///
/// Muestra un check animado, resumen de la suscripcion activada
/// y un boton para volver al dashboard.
class PaymentSuccessScreen extends StatelessWidget {
  final String plan;

  const PaymentSuccessScreen({super.key, this.plan = 'pro'});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final expiresAt = DateTime.now().add(const Duration(days: 30));
    final dateFormat = DateFormat.yMMMMd('es_CL');

    final isEnterprise = plan == 'enterprise';
    final planName = isEnterprise ? 'Enterprise' : 'Profesional';
    final amount = isEnterprise ? '\$49.990' : '\$12.990';

    return Scaffold(
      body: ModernBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Check animado
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    BootstrapIcons.check_circle_fill,
                    color: Theme.of(context).colorScheme.primary,
                    size: 56,
                  ),
                )
                    .animate()
                    .scale(duration: 600.ms, curve: Curves.easeOutBack)
                    .fadeIn(duration: 400.ms),

                const SizedBox(height: 32),

                Text(
                  'Suscripcion activada!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),

                const SizedBox(height: 12),

                Text(
                  isEnterprise
                      ? 'Ahora tienes acceso ilimitado a todas las funciones, incluyendo el dashboard avanzado y soporte prioritario.'
                      : 'Ahora tienes acceso a todas las funciones avanzadas de Cotizapp.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1),

                const SizedBox(height: 32),

                // Resumen de suscripcion
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow(context, 'Plan', planName),

                      const SizedBox(height: 8),

                      _buildSummaryRow(context, 'Monto', '$amount CLP/mes'),

                      const SizedBox(height: 8),

                      _buildSummaryRow(context, 'Vigente hasta', dateFormat.format(expiresAt)),

                      const SizedBox(height: 8),

                      _buildSummaryRow(context, 'Estado', 'Activo', isActive: true),
                    ],
                  ),
                ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),

                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => context.go('/home'),
                    icon: const Icon(BootstrapIcons.house_door_fill),
                    label: const Text('Volver al dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.1),

                const SizedBox(height: 12),

                TextButton(
                  onPressed: () => context.push('/plans'),
                  child: const Text('Ver detalles del plan'),
                ).animate().fadeIn(delay: 700.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(BuildContext context, String label, String value, {bool isActive = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isActive ? Theme.of(context).colorScheme.primary : null,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: isActive ? Theme.of(context).colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}
