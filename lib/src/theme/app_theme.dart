import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_provider.dart';

/// Tema dark-first inspirado en diseños modernos de alta contraste.
///
/// Características:
/// - Fondo muy oscuro (casi negro)
/// - Tarjetas con superficie elevada ligeramente más clara
/// - Un solo acento vibrante (elegible por usuario)
/// - Texto blanco/gris claro sobre oscuro
/// - Inputs oscuros con bordes sutiles
/// - Botones redondeados, full-width, color acento sólido
/// - Cero gradientes, cero decoraciones innecesarias
class AppColors {
  // --- Fondos ---
  static const Color background = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF1C1C1E);
  static const Color surfaceElevated = Color(0xFF2C2C2E);

  // --- Texto ---
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color textTertiary = Color(0xFF636366);

  // --- Bordes y divisores ---
  static const Color border = Color(0xFF38383A);
  static const Color divider = Color(0xFF38383A);

  // --- Semánticos ---
  static const Color success = Color(0xFF34C759);
  static const Color error = Color(0xFFFF3B30);
  static const Color warning = Color(0xFFFF9500);

  // --- Compatibilidad código heredado (obsoleto) ---
  static const Color primaryBlue = textPrimary;
  static const Color secondaryBlue = Color(0xFF5B2D8E);
  static const Color accentSky = Color(0xFF7C3AED);
  static const Color darkGrey = textPrimary;
  static const Color mediumGrey = textSecondary;
  static const Color lightGrey = border;
  static const Color ultraLightGrey = surface;
}

/// Devuelve el color de acento actual según el ThemeProvider.
///
/// En modo oscuro, los acentos se aclaran automáticamente para
/// mantener vibrancia y legibilidad.
Color get _accentColor {
  try {
    final base = ThemeProvider.instance.accentColor.color;
    return _brightenForDark(base);
  } catch (_) {
    return const Color(0xFF34C759); // Verde default
  }
}

/// Aclara un color para que brille sobre fondos oscuros.
Color _brightenForDark(Color color) {
  final hsl = HSLColor.fromColor(color);
  // Aumentar luminosidad mínimo a 55% y saturación a 80%
  final newLightness = hsl.lightness < 0.55 ? 0.55 : hsl.lightness;
  final newSaturation = hsl.saturation < 0.7 ? 0.7 : hsl.saturation;
  return hsl.withLightness(newLightness).withSaturation(newSaturation).toColor();
}

/// Construye tema oscuro (principal y recomendado).
ThemeData buildDarkTheme() {
  final accent = _accentColor;

  final colorScheme = ColorScheme.dark(
    primary: accent,
    onPrimary: Colors.black,
    primaryContainer: accent.withValues(alpha: 0.15),
    onPrimaryContainer: accent,
    secondary: accent,
    onSecondary: Colors.black,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    surfaceContainerHighest: AppColors.surfaceElevated,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    error: AppColors.error,
    onError: Colors.white,
  );

  return _buildTheme(colorScheme, Brightness.dark);
}

/// Construye tema claro (alternativa para quienes prefieran luz).
ThemeData buildLightTheme() {
  final accent = _accentColor;

  final colorScheme = ColorScheme.light(
    primary: accent,
    onPrimary: Colors.white,
    primaryContainer: accent.withValues(alpha: 0.12),
    onPrimaryContainer: accent,
    secondary: accent,
    onSecondary: Colors.white,
    surface: Color(0xFFF2F2F7),
    onSurface: Color(0xFF1C1C1E),
    surfaceContainerHighest: Colors.white,
    onSurfaceVariant: Color(0xFF636366),
    outline: Color(0xFFE5E5EA),
    error: AppColors.error,
    onError: Colors.white,
  );

  return _buildTheme(colorScheme, Brightness.light);
}

ThemeData _buildTheme(ColorScheme colorScheme, Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final fontScale = _fontScale;

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    brightness: brightness,
    scaffoldBackgroundColor: isDark ? AppColors.background : Color(0xFFF2F2F7),

    textTheme: _applyFontScale(
      GoogleFonts.interTextTheme(
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
      ),
      fontScale,
      colorScheme.onSurface,
    ),

    appBarTheme: AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: isDark ? AppColors.background : Color(0xFFF2F2F7),
      foregroundColor: colorScheme.onSurface,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 18 * fontScale,
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark
            ? BorderSide(color: AppColors.border, width: 1)
            : BorderSide(color: Color(0xFFE5E5EA), width: 1),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 0,
        textStyle: GoogleFonts.inter(
          fontSize: 16 * fontScale,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.inter(
          fontSize: 16 * fontScale,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        side: BorderSide(color: colorScheme.primary, width: 1.5),
        minimumSize: const Size(0, 56),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.inter(
          fontSize: 16 * fontScale,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colorScheme.primary,
        textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
      ),
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? AppColors.surface : Colors.white,
      hintStyle: GoogleFonts.inter(
        color: colorScheme.onSurfaceVariant,
        fontSize: 15 * fontScale,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),

    dividerTheme: DividerThemeData(
      color: colorScheme.outline,
      thickness: 1,
    ),

    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? AppColors.background : Colors.white,
      indicatorColor: colorScheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.all(
        GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500),
      ),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: colorScheme.surfaceContainerHighest,
      selectedColor: colorScheme.primaryContainer,
      labelStyle: GoogleFonts.inter(color: colorScheme.onSurface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),

    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),

    listTileTheme: ListTileThemeData(
      iconColor: colorScheme.onSurfaceVariant,
      textColor: colorScheme.onSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),

    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

double get _fontScale {
  try {
    return ThemeProvider.instance.fontScale.factor;
  } catch (_) {
    return 1.0;
  }
}

/// Escala un [TextTheme] de forma segura, evitando errores de aserción 
/// cuando el tamaño de fuente es nulo.
TextTheme _applyFontScale(TextTheme base, double scale, Color color) {
  return base.copyWith(
    displayLarge: base.displayLarge?.copyWith(fontSize: (base.displayLarge?.fontSize ?? 57) * scale),
    displayMedium: base.displayMedium?.copyWith(fontSize: (base.displayMedium?.fontSize ?? 45) * scale),
    displaySmall: base.displaySmall?.copyWith(fontSize: (base.displaySmall?.fontSize ?? 36) * scale),
    headlineLarge: base.headlineLarge?.copyWith(fontSize: (base.headlineLarge?.fontSize ?? 32) * scale),
    headlineMedium: base.headlineMedium?.copyWith(fontSize: (base.headlineMedium?.fontSize ?? 28) * scale),
    headlineSmall: base.headlineSmall?.copyWith(fontSize: (base.headlineSmall?.fontSize ?? 24) * scale),
    titleLarge: base.titleLarge?.copyWith(fontSize: (base.titleLarge?.fontSize ?? 22) * scale),
    titleMedium: base.titleMedium?.copyWith(fontSize: (base.titleMedium?.fontSize ?? 16) * scale),
    titleSmall: base.titleSmall?.copyWith(fontSize: (base.titleSmall?.fontSize ?? 14) * scale),
    bodyLarge: base.bodyLarge?.copyWith(fontSize: (base.bodyLarge?.fontSize ?? 16) * scale),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: (base.bodyMedium?.fontSize ?? 14) * scale),
    bodySmall: base.bodySmall?.copyWith(fontSize: (base.bodySmall?.fontSize ?? 12) * scale),
    labelLarge: base.labelLarge?.copyWith(fontSize: (base.labelLarge?.fontSize ?? 14) * scale),
    labelMedium: base.labelMedium?.copyWith(fontSize: (base.labelMedium?.fontSize ?? 12) * scale),
    labelSmall: base.labelSmall?.copyWith(fontSize: (base.labelSmall?.fontSize ?? 11) * scale),
  ).apply(
    bodyColor: color,
    displayColor: color,
  );
}
