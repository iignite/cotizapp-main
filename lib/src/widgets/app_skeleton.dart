import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Esqueleto de carga reutilizable con efecto shimmer.
///
/// Muestra una lista de [itemCount] contenedores redondeados que simulan
/// la forma del contenido mientras se cargan los datos reales.
class AppSkeleton extends StatelessWidget {
  final int itemCount;
  final double height;
  final EdgeInsetsGeometry padding;

  const AppSkeleton({
    super.key,
    this.itemCount = 3,
    this.height = 80,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: List.generate(
        itemCount,
        (index) => Padding(
          padding: padding,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
          ).animate(onPlay: (controller) => controller.repeat()).shimmer(
                duration: 1200.ms,
                color: cs.surfaceContainerHigh,
              ),
        ),
      ),
    );
  }
}

/// Esqueleto de carga en formato de tarjeta individual.
class AppSkeletonCard extends StatelessWidget {
  final double height;

  const AppSkeletonCard({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
        ),
      ).animate(onPlay: (controller) => controller.repeat()).shimmer(
            duration: 1200.ms,
            color: cs.surfaceContainerHigh,
          ),
    );
  }
}
