import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opciones de color de acento disponibles para el usuario.
enum AccentColor {
  purple, emerald, orange, pink, cyan, blue,
}

/// Niveles de escala de fuente.
enum FontScale {
  small, normal, large,
}

/// Niveles de densidad visual.
enum AppDensity {
  compact, comfortable,
}

/// Niveles de animacion.
enum AnimationLevel {
  full, reduced, none,
}

/// Extension para obtener el Color de cada opcion de acento.
extension AccentColorExtension on AccentColor {
  Color get color {
    switch (this) {
      case AccentColor.purple:  return const Color(0xFF5B2D8E);
      case AccentColor.emerald: return const Color(0xFF059669);
      case AccentColor.orange:  return const Color(0xFFEA580C);
      case AccentColor.pink:    return const Color(0xFFDB2777);
      case AccentColor.cyan:    return const Color(0xFF0891B2);
      case AccentColor.blue:    return const Color(0xFF2563EB);
    }
  }

  String get label {
    switch (this) {
      case AccentColor.purple:  return 'Purpura';
      case AccentColor.emerald: return 'Esmeralda';
      case AccentColor.orange:  return 'Naranja';
      case AccentColor.pink:    return 'Rosa';
      case AccentColor.cyan:    return 'Cyan';
      case AccentColor.blue:    return 'Azul';
    }
  }
}

/// Extension para obtener el factor de escala y etiqueta de [FontScale].
extension FontScaleExtension on FontScale {
  double get factor {
    switch (this) {
      case FontScale.small:  return 0.85;
      case FontScale.normal: return 1.0;
      case FontScale.large:  return 1.15;
    }
  }

  String get label {
    switch (this) {
      case FontScale.small:  return 'Pequena';
      case FontScale.normal: return 'Normal';
      case FontScale.large:  return 'Grande';
    }
  }

  IconData get icon {
    switch (this) {
      case FontScale.small:  return Icons.text_decrease;
      case FontScale.normal: return Icons.text_fields;
      case FontScale.large:  return Icons.text_increase;
    }
  }
}

/// Extension para obtener la densidad y etiqueta de [AppDensity].
extension AppDensityExtension on AppDensity {
  VisualDensity get visualDensity {
    switch (this) {
      case AppDensity.compact:    return VisualDensity.compact;
      case AppDensity.comfortable: return VisualDensity.comfortable;
    }
  }

  String get label {
    switch (this) {
      case AppDensity.compact:    return 'Compacta';
      case AppDensity.comfortable: return 'Comoda';
    }
  }
}

/// Extension para obtener la etiqueta de [AnimationLevel].
extension AnimationLevelExtension on AnimationLevel {
  String get label {
    switch (this) {
      case AnimationLevel.full:    return 'Completas';
      case AnimationLevel.reduced: return 'Reducidas';
      case AnimationLevel.none:    return 'Sin animaciones';
    }
  }

  bool get isEnabled => this != AnimationLevel.none;
  bool get isReduced => this == AnimationLevel.reduced;
}

/// Proveedor de temas con persistencia en SharedPreferences.
///
/// Gestiona el modo de tema, color de acento, escala de fuente, densidad
/// visual y nivel de animaciones. Los cambios se persisten automaticamente.
/// Se migro desde Hive porque Hive causaba bloqueos de I/O nativa
/// en ciertos dispositivos Android (tablets).
class ThemeProvider extends ChangeNotifier {
  static ThemeProvider? _instance;

  /// Accede a la instancia global del proveedor de temas.
  static ThemeProvider get instance {
    assert(_instance != null, 'ThemeProvider no ha sido inicializado.');
    return _instance!;
  }

  SharedPreferences? _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  AccentColor _accentColor = AccentColor.purple;
  FontScale _fontScale = FontScale.normal;
  AppDensity _density = AppDensity.comfortable;
  AnimationLevel _animationLevel = AnimationLevel.full;

  ThemeMode get themeMode => _themeMode;
  AccentColor get accentColor => _accentColor;
  FontScale get fontScale => _fontScale;
  AppDensity get density => _density;
  AnimationLevel get animationLevel => _animationLevel;

  /// Si las animaciones estan habilitadas (atajo).
  bool get animationsEnabled => _animationLevel.isEnabled;

  /// Duracion reducida para animaciones cuando estan en modo reducido.
  Duration get animationDuration =>
      _animationLevel == AnimationLevel.reduced
          ? const Duration(milliseconds: 150)
          : const Duration(milliseconds: 400);

  Future<void> init() async {
    _instance = this;
    _prefs = await SharedPreferences.getInstance();

    _themeMode = ThemeMode.values[
        _prefs!.getInt('theme_mode') ?? ThemeMode.system.index];
    _accentColor = AccentColor.values[
        _prefs!.getInt('accent_color') ?? AccentColor.purple.index];
    _fontScale = FontScale.values[
        _prefs!.getInt('font_scale') ?? FontScale.normal.index];
    _density = AppDensity.values[
        _prefs!.getInt('density') ?? AppDensity.comfortable.index];
    _animationLevel = AnimationLevel.values[
        _prefs!.getInt('animation_level') ?? AnimationLevel.full.index];

    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _prefs?.setInt('theme_mode', mode.index);
    notifyListeners();
  }

  void setAccentColor(AccentColor color) {
    if (_accentColor == color) return;
    _accentColor = color;
    _prefs?.setInt('accent_color', color.index);
    notifyListeners();
  }

  void setFontScale(FontScale scale) {
    if (_fontScale == scale) return;
    _fontScale = scale;
    _prefs?.setInt('font_scale', scale.index);
    notifyListeners();
  }

  void setDensity(AppDensity density) {
    if (_density == density) return;
    _density = density;
    _prefs?.setInt('density', density.index);
    notifyListeners();
  }

  void setAnimationLevel(AnimationLevel level) {
    if (_animationLevel == level) return;
    _animationLevel = level;
    _prefs?.setInt('animation_level', level.index);
    notifyListeners();
  }
}
