import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sistema de estilos tipográficos consistente para Cotizapp.
///
/// Proporciona una escala tipográfica semántica basada en Inter,
/// con variantes de peso y color adaptadas al tema actual.
///
/// Uso recomendado:
/// ```dart
/// Text('Título', style: AppTextStyles.title(context))
/// Text('Subtítulo', style: AppTextStyles.headline(context))
/// Text('Cuerpo', style: AppTextStyles.body(context))
/// ```
///
/// Cada método acepta un [BuildContext] para acceder al colorScheme
/// y aplicar los colores correctos según el modo dark/light.
abstract final class AppTextStyles {
  /// Display — para números grandes, estadísticas, montos totales
  static TextStyle display(BuildContext context) => GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        height: 1.1,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Display secondary — variante más sutil para display
  static TextStyle displaySecondary(BuildContext context) => GoogleFonts.inter(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        height: 1.1,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Title — para títulos de pantalla y secciones principales
  static TextStyle title(BuildContext context) => GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Title small — para subsecciones dentro de una pantalla
  static TextStyle titleSmall(BuildContext context) => GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        height: 1.2,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Headline — para encabezados de cards y elementos destacados
  static TextStyle headline(BuildContext context) => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Headline secondary — variante sutil para headlines
  static TextStyle headlineSecondary(BuildContext context) => GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        height: 1.3,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Body — texto principal de lectura
  static TextStyle body(BuildContext context) => GoogleFonts.inter(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Body secondary — texto descriptivo, subtítulos, hints
  static TextStyle bodySecondary(BuildContext context) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Body small — texto auxiliar, notas al pie
  static TextStyle bodySmall(BuildContext context) => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Label — para botones, chips, badges
  static TextStyle label(BuildContext context) => GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        height: 1.2,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Label small — para captions de iconos, tabs
  static TextStyle labelSmall(BuildContext context) => GoogleFonts.inter(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.2,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Caption — para metadata, timestamps, folios
  static TextStyle caption(BuildContext context) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        height: 1.3,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// Amount — para montos monetarios (formato $XX.XXX)
  static TextStyle amount(BuildContext context) => GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        height: 1.2,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Amount large — para totales destacados
  static TextStyle amountLarge(BuildContext context) => GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.1,
        color: Theme.of(context).colorScheme.onSurface,
      );

  /// Status badge — para estados (activo, pendiente, pagado)
  static TextStyle statusBadge(BuildContext context) => GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        height: 1.2,
      );

  /// Helper para crear un estilo con color semántico
  static TextStyle withColor(TextStyle base, Color color) =>
      base.copyWith(color: color);

  /// Helper para crear un estilo con color del colorScheme
  static TextStyle withSemanticColor(
    BuildContext context,
    TextStyle base, {
    required SemanticColor semantic,
  }) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (semantic) {
      SemanticColor.primary => cs.onSurface,
      SemanticColor.secondary => cs.onSurfaceVariant,
      SemanticColor.accent => cs.primary,
      SemanticColor.success => const Color(0xFF34C759),
      SemanticColor.warning => const Color(0xFFFF9500),
      SemanticColor.error => const Color(0xFFFF3B30),
    };
    return base.copyWith(color: color);
  }
}

/// Colores semánticos para uso con [AppTextStyles.withSemanticColor].
enum SemanticColor {
  /// Color de texto principal (onSurface)
  primary,

  /// Color de texto secundario (onSurfaceVariant)
  secondary,

  /// Color de acento del tema (primary)
  accent,

  /// Verde para estados exitosos
  success,

  /// Naranja para advertencias
  warning,

  /// Rojo para errores
  error,
}
