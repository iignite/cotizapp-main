import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/theme/app_spacing.dart';
import 'package:cotizapp/src/theme/app_text_styles.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pantalla de onboarding para usuarios nuevos.
///
/// Muestra 3 pasos guiados: crear cliente, crear cotización, exportar PDF.
/// Se muestra solo la primera vez después del registro.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 0;
  final PageController _pageController = PageController();

  static const _steps = [
    _OnboardingStepData(
      icon: BootstrapIcons.person_plus_fill,
      title: 'Agrega tu primer cliente',
      description: 'Guarda la información de tus clientes para reutilizarla en cada cotización. RUT, dirección, datos de contacto... todo organizado.',
      actionLabel: 'Agregar cliente',
    ),
    _OnboardingStepData(
      icon: BootstrapIcons.file_earmark_plus_fill,
      title: 'Crea tu primera cotización',
      description: 'Selecciona productos del catálogo o agrega ítems manuales. Define condiciones de pago, descuentos y observaciones profesionales.',
      actionLabel: 'Crear cotización',
    ),
    _OnboardingStepData(
      icon: BootstrapIcons.file_pdf_fill,
      title: 'Exporta y comparte',
      description: 'Genera un PDF profesional listo para enviar por WhatsApp o email. Tu marca, tu logo, tu estilo. Cotizaciones que cierran ventas.',
      actionLabel: '¡Empezar ahora!',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_completed', true);
    if (mounted) {
      context.go('/home');
    }
  }

  void _goToStep(int step) {
    setState(() => _currentStep = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: ModernBackground(
        padding: AppPaddingPresets.screen,
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _completeOnboarding,
                child: Text(
                  'Omitir',
                  style: AppTextStyles.bodySecondary(context),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // Page view
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentStep = index),
                itemCount: _steps.length,
                itemBuilder: (context, index) {
                  final step = _steps[index];
                  return _StepContent(
                    icon: step.icon,
                    title: step.title,
                    description: step.description,
                    stepNumber: index + 1,
                    totalSteps: _steps.length,
                  );
                },
              ),
            ),

            // Step indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _steps.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentStep == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentStep == index
                        ? cs.primary
                        : cs.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            // Action button
            FilledButton.icon(
              onPressed: () {
                if (_currentStep < _steps.length - 1) {
                  _goToStep(_currentStep + 1);
                } else {
                  _completeOnboarding();
                }
              },
              icon: Icon(
                _currentStep < _steps.length - 1
                    ? BootstrapIcons.arrow_right
                    : BootstrapIcons.check_circle_fill,
              ),
              label: Text(_steps[_currentStep].actionLabel),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 56),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _OnboardingStepData {
  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;

  const _OnboardingStepData({
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
  });
}

class _StepContent extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final int stepNumber;
  final int totalSteps;

  const _StepContent({
    required this.icon,
    required this.title,
    required this.description,
    required this.stepNumber,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Step number badge
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Icon(
            icon,
            size: 56,
            color: cs.primary,
          ),
        ),

        const SizedBox(height: AppSpacing.xxl),

        // Step indicator
        Text(
          'Paso $stepNumber de $totalSteps',
          style: AppTextStyles.labelSmall(context).copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w600,
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Title
        Text(
          title,
          style: AppTextStyles.title(context).copyWith(
            fontSize: 24,
          ),
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: AppSpacing.lg),

        // Description
        Text(
          description,
          style: AppTextStyles.bodySecondary(context).copyWith(
            fontSize: 15,
            height: 1.6,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Verifica si el onboarding debe mostrarse.
///
/// Retorna true si es la primera vez que el usuario abre la app.
Future<bool> shouldShowOnboarding() async {
  final prefs = await SharedPreferences.getInstance();
  return !(prefs.getBool('onboarding_completed') ?? false);
}

/// Marca el onboarding como completado sin mostrar la pantalla.
Future<void> skipOnboarding() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('onboarding_completed', true);
}
