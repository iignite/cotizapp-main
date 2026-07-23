import 'package:flutter/material.dart';

/// Pantalla de carga inicial con diseño coherente al tema dark-first.
///
/// Se removieron las animaciones de flutter_animate porque causan
/// errores de BLASTBufferQueue en ciertas tablets Android.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF2F2F7);
    final textPrimary = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1C1C1E);
    final textSecondary = isDark ? const Color(0xFF8E8E93) : const Color(0xFF636366);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  size: 48,
                  color: accent,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Cotizapp',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Cotizaciones profesionales',
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
