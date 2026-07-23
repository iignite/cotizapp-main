import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:flutter/material.dart';

/// Indicador visual de pasos con círculos numerados y líneas conectoras.
///
/// Usado en los formularios de cotización simple y por partidas.
class StepIndicator extends StatelessWidget {
  final int currentStep;
  final List<String> steps;
  final ColorScheme colorScheme;

  const StepIndicator({
    super.key,
    required this.currentStep,
    required this.steps,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (index) {
          final isStep = index.isEven;
          final stepIndex = index ~/ 2;
          if (isStep) {
            final isActive = stepIndex <= currentStep;
            final isCurrent = stepIndex == currentStep;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isActive ? colorScheme.primary : colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: isCurrent ? Border.all(color: colorScheme.primary, width: 3) : null,
                  ),
                  child: Center(
                    child: isActive && stepIndex < currentStep
                        ? Icon(BootstrapIcons.check, color: colorScheme.onPrimary, size: 16)
                        : Text('${stepIndex + 1}',
                            style: TextStyle(
                                color: isActive ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                fontSize: 13)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(steps[stepIndex],
                    style: TextStyle(
                        color: isCurrent ? colorScheme.primary : colorScheme.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400)),
              ],
            );
          }
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.only(bottom: 20),
              color: stepIndex < currentStep ? colorScheme.primary : colorScheme.surfaceContainerHighest,
            ),
          );
        }),
      ),
    );
  }
}

/// Botones de navegación entre pasos del formulario.
class StepNavigation extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final bool canAdvance;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSave;
  final bool isLoading;

  const StepNavigation({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.canAdvance,
    required this.onBack,
    required this.onNext,
    required this.onSave,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: cs.outline, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: onBack,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  child: const Text('Anterior'),
                ),
              ),
            if (currentStep > 0) const SizedBox(width: 12),
            Expanded(
              child: currentStep < totalSteps - 1
                  ? FilledButton(
                      onPressed: canAdvance ? onNext : null,
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      child: const Text('Siguiente'),
                    )
                  : FilledButton.icon(
                      onPressed: isLoading ? null : onSave,
                      icon: isLoading
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(BootstrapIcons.cloud_upload_fill, size: 18),
                      label: Text(isLoading ? 'Guardando...' : 'Guardar cotización'),
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
