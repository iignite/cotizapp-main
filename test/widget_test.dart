import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cotizapp/src/theme/app_theme.dart';
import 'package:cotizapp/src/theme/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppColors', () {
    test('Colores del tema dark-first definidos', () {
      expect(AppColors.background, const Color(0xFF0A0A0A));
      expect(AppColors.surface, const Color(0xFF1C1C1E));
      expect(AppColors.surfaceElevated, const Color(0xFF2C2C2E));
      expect(AppColors.textPrimary, const Color(0xFFFFFFFF));
      expect(AppColors.textSecondary, const Color(0xFF8E8E93));
      expect(AppColors.success, const Color(0xFF34C759));
      expect(AppColors.error, const Color(0xFFFF3B30));
    });
  });

  group('ThemeProvider', () {
    test('AccentColorExtension retorna colores correctos', () {
      expect(AccentColor.purple.color, const Color(0xFF5B2D8E));
      expect(AccentColor.emerald.color, const Color(0xFF059669));
      expect(AccentColor.orange.color, const Color(0xFFEA580C));
      expect(AccentColor.pink.color, const Color(0xFFDB2777));
      expect(AccentColor.cyan.color, const Color(0xFF0891B2));
      expect(AccentColor.blue.color, const Color(0xFF2563EB));
    });

    test('FontScaleExtension retorna factores correctos', () {
      expect(FontScale.small.factor, 0.85);
      expect(FontScale.normal.factor, 1.0);
      expect(FontScale.large.factor, 1.15);
    });

    test('AppDensityExtension retorna VisualDensity correcta', () {
      expect(AppDensity.compact.visualDensity, VisualDensity.compact);
      expect(AppDensity.comfortable.visualDensity, VisualDensity.comfortable);
    });

    test('AnimationLevelExtension retorna estados correctos', () {
      expect(AnimationLevel.full.isEnabled, true);
      expect(AnimationLevel.reduced.isEnabled, true);
      expect(AnimationLevel.none.isEnabled, false);
      expect(AnimationLevel.reduced.isReduced, true);
      expect(AnimationLevel.full.isReduced, false);
    });
  });
}
