import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:flutter/material.dart';

/// Widget de estado de error reutilizable.
///
/// Muestra un ícono de error, mensaje y un botón de reintento opcional.
class AppErrorState extends StatelessWidget {
  final String message;
  final String? retryLabel;
  final VoidCallback? onRetry;

  const AppErrorState({
    super.key,
    required this.message,
    this.retryLabel,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                BootstrapIcons.exclamation_triangle_fill,
                color: cs.error,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              message,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            if (retryLabel != null && onRetry != null) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(BootstrapIcons.arrow_repeat, size: 18),
                label: Text(retryLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
