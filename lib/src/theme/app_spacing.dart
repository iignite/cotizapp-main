import 'package:flutter/material.dart';

/// Sistema de spacing tokens basado en una grilla de 4px.
///
/// Proporciona constantes predefinidas para márgenes, paddings y gaps
/// que garantizan consistencia visual en toda la aplicación.
///
/// Uso recomendado:
/// ```dart
/// SizedBox(height: AppSpacing.lg)
/// Padding(padding: AppSpacing.all.md)
/// Gap(AppSpacing.sm)
/// ```
abstract final class AppSpacing {
  /// 0px — sin espacio
  static const double none = 0;

  /// 4px — espacio mínimo (iconos inline, separadores sutiles)
  static const double xs = 4;

  /// 8px — espacio compacto (items de lista densos)
  static const double sm = 8;

  /// 12px — espacio estándar pequeño (formularios, cards)
  static const double md = 12;

  /// 16px — espacio estándar (padding de secciones)
  static const double lg = 16;

  /// 20px — espacio intermedio (separación de bloques)
  static const double xl = 20;

  /// 24px — espacio grande (secciones principales)
  static const double xxl = 24;

  /// 32px — espacio extra grande (entre pantallas o secciones mayores)
  static const double xxxl = 32;

  /// 40px — espacio de separación de bloques visuales
  static const double huge = 40;

  /// 48px — espacio máximo (separación de páginas)
  static const double massive = 48;
}

/// Presets de EdgeInsets para uso directo en Padding y Container.
abstract final class AppPaddings {
  /// Padding uniforme: `EdgeInsets.all(value)`
  static EdgeInsets all(double value) => EdgeInsets.all(value);

  /// Padding horizontal: `EdgeInsets.symmetric(horizontal: value)`
  static EdgeInsets horizontal(double value) => EdgeInsets.symmetric(horizontal: value);

  /// Padding vertical: `EdgeInsets.symmetric(vertical: value)`
  static EdgeInsets vertical(double value) => EdgeInsets.symmetric(vertical: value);

  /// Padding solo arriba: `EdgeInsets.only(top: value)`
  static EdgeInsets top(double value) => EdgeInsets.only(top: value);

  /// Padding solo abajo: `EdgeInsets.only(bottom: value)`
  static EdgeInsets bottom(double value) => EdgeInsets.only(bottom: value);

  /// Padding solo izquierda: `EdgeInsets.only(left: value)`
  static EdgeInsets left(double value) => EdgeInsets.only(left: value);

  /// Padding solo derecha: `EdgeInsets.only(right: value)`
  static EdgeInsets right(double value) => EdgeInsets.only(right: value);

  /// Padding horizontal + vertical: `EdgeInsets.symmetric(...)`
  static EdgeInsets symmetric({double horizontal = 0, double vertical = 0}) =>
      EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);

  /// Padding por lados: `EdgeInsets.only(...)`
  static EdgeInsets only({
    double top = 0,
    double right = 0,
    double bottom = 0,
    double left = 0,
  }) => EdgeInsets.only(top: top, right: right, bottom: bottom, left: left);
}

/// Presets comunes de padding listos para usar.
abstract final class AppPaddingPresets {
  /// Padding de card estándar: 16px en todos los lados
  static const card = EdgeInsets.all(16);

  /// Padding de sección: 16px horizontal, 20px vertical
  static const section = EdgeInsets.symmetric(horizontal: 16, vertical: 20);

  /// Padding de formulario: 16px horizontal, 24px vertical
  static const form = EdgeInsets.symmetric(horizontal: 16, vertical: 24);

  /// Padding de pantalla: 16px horizontal, 20px vertical
  static const screen = EdgeInsets.symmetric(horizontal: 16, vertical: 20);

  /// Padding de lista: 16px horizontal, 8px vertical
  static const list = EdgeInsets.symmetric(horizontal: 16, vertical: 8);

  /// Padding de input: 16px horizontal, 12px vertical
  static const input = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

  /// Padding de botón: 24px horizontal, 16px vertical
  static const button = EdgeInsets.symmetric(horizontal: 24, vertical: 16);

  /// Padding inline (texto con icono): 8px horizontal, 4px vertical
  static const inline = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
}
