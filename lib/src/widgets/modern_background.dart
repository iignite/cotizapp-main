import 'package:flutter/material.dart';

/// Fondo minimalista oscuro y estático.
///
/// - Fondo plano del color del tema
/// - Sin esferas, sin gradientes, sin animaciones
/// - Opcionalmente limita el ancho en pantallas grandes
class ModernBackground extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool constrainWidth;

  const ModernBackground({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    this.constrainWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final content = constrainWidth
        ? Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: child,
            ),
          )
        : child;

    return Container(
      color: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF2F2F7),
      child: SafeArea(
        child: Padding(
          padding: padding,
          child: content,
        ),
      ),
    );
  }
}
