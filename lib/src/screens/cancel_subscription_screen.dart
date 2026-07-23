import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Walkthrough profesional de cancelación de suscripción.
///
/// Sigue el patrón de apps como Netflix/Spotify: múltiples pasos
/// para confirmar la intención, recopilar feedback y ofrecer retención
/// antes de procesar la cancelación.
class CancelSubscriptionScreen extends StatefulWidget {
  const CancelSubscriptionScreen({super.key});

  @override
  State<CancelSubscriptionScreen> createState() => _CancelSubscriptionScreenState();
}

class _CancelSubscriptionScreenState extends State<CancelSubscriptionScreen> {
  final _dbService = SupabaseDatabaseService();
  int _currentStep = 0;
  bool _isLoading = false;
  String? _selectedReason;
  String _customReason = '';

  static const _reasons = [
    'No la uso lo suficiente',
    'Es muy cara para lo que necesito',
    'Encontré una alternativa mejor',
    'No me gusta la app',
    'Problemas técnicos',
    'Solo necesitaba probar',
    'Otra razón',
  ];

  void _nextStep() {
    if (_currentStep == 1 && _selectedReason == null) return;
    setState(() => _currentStep++);
  }

  void _previousStep() {
    setState(() => _currentStep--);
  }

  Future<void> _confirmCancellation() async {
    setState(() => _isLoading = true);
    try {
      await _dbService.cancelSubscription();
      if (mounted) {
        setState(() => _currentStep = 4);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cancelar: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: _currentStep > 0 && _currentStep < 4
            ? IconButton(
                onPressed: _isLoading ? null : _previousStep,
                icon: const Icon(BootstrapIcons.arrow_left),
              )
            : IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(BootstrapIcons.x_lg),
              ),
        title: Text(_getTitle()),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: _buildStep(cs),
          ),
        ),
      ),
    );
  }

  String _getTitle() {
    switch (_currentStep) {
      case 0:
        return 'Cancelar suscripción';
      case 1:
        return 'Tu opinión importa';
      case 2:
        return 'Antes de irte...';
      case 3:
        return 'Confirmar cancelación';
      case 4:
        return 'Suscripción cancelada';
      default:
        return '';
    }
  }

  Widget _buildStep(ColorScheme cs) {
    switch (_currentStep) {
      case 0:
        return _buildStepConfirmIntent(cs);
      case 1:
        return _buildStepReason(cs);
      case 2:
        return _buildStepRetention(cs);
      case 3:
        return _buildStepFinalConfirm(cs);
      case 4:
        return _buildStepDone(cs);
      default:
        return const SizedBox.shrink();
    }
  }

  /// Paso 0: Confirmar intención inicial
  Widget _buildStepConfirmIntent(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(flex: 2),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              BootstrapIcons.x_circle,
              size: 64,
              color: cs.error,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          '¿Quieres cancelar tu suscripcion?',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Lamentamos que te vayas. Te haremos un par de preguntas '
          'para mejorar Cotizapp.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
          textAlign: TextAlign.center,
        ),
        const Spacer(flex: 3),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Continuar',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => context.pop(),
            child: Text(
              'No, quiero mantener mi plan',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Paso 1: Seleccionar razón
  Widget _buildStepReason(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          '¿Por qué cancelas?',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tu feedback nos ayuda a mejorar la app para todos.',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: ListView.separated(
            itemCount: _reasons.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final reason = _reasons[index];
              final isSelected = _selectedReason == reason;
              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => setState(() => _selectedReason = reason),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? cs.primaryContainer.withValues(alpha: 0.4)
                          : cs.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? cs.primary : cs.outline.withValues(alpha: 0.2),
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? BootstrapIcons.check_circle_fill
                              : BootstrapIcons.circle,
                          color: isSelected ? cs.primary : cs.onSurfaceVariant,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            reason,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                              color: isSelected ? cs.onSurface : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_selectedReason == 'Otra razón') ...[
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => _customReason = v),
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Cuéntanos más...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: cs.surface,
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _selectedReason != null ? _nextStep : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Siguiente',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Paso 2: Retención - mostrar lo que pierde
  Widget _buildStepRetention(ColorScheme cs) {
    final losses = [
      ('Cotizaciones ilimitadas', 'Volveras a 10 por mes', BootstrapIcons.file_earmark_text),
      ('Clientes ilimitados', 'Maximo 20 clientes', BootstrapIcons.people),
      ('Productos ilimitados', 'Maximo 30 productos', BootstrapIcons.box_seam),
      ('Obras y bitacoras', 'No disponibles', BootstrapIcons.folder2),
      ('Cotizaciones por partidas', 'No disponibles', BootstrapIcons.layers),
      ('Descuentos', 'No disponibles', BootstrapIcons.percent),
      ('Plantillas de cotizacion', 'No podras crear nuevas', BootstrapIcons.bookmark),
      ('Facturacion DTE', 'No disponible', BootstrapIcons.receipt),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.tertiaryContainer.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.tertiary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(BootstrapIcons.info_circle, color: cs.tertiary, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Si cancelas, perderás acceso a estas funcionalidades Pro:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: ListView.separated(
            itemCount: losses.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final (feature, fallback, icon) = losses[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: cs.errorContainer.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 18, color: cs.error),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            feature,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: cs.error.withValues(alpha: 0.5),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            fallback,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _nextStep,
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Entiendo, quiero cancelar',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => context.push('/plans'),
            icon: const Icon(BootstrapIcons.arrow_up_right),
            label: const Text('Ver planes'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Paso 3: Confirmación final
  Widget _buildStepFinalConfirm(ColorScheme cs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(flex: 2),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.errorContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              BootstrapIcons.exclamation_triangle,
              size: 64,
              color: cs.error,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Última oportunidad',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Al confirmar, tu cuenta volverá al plan Gratis de inmediato. '
          'Podrás volver a activar Pro o Enterprise cuando quieras.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              _infoRow('Razón', _selectedReason == 'Otra razón' ? (_customReason.isNotEmpty ? _customReason : 'No especificada') : (_selectedReason ?? 'No especificada'), cs),
              const Divider(),
              _infoRow('Nuevo plan', 'Gratis (10 cotizaciones/mes)', cs),
              const Divider(),
              _infoRow('Reactivación', 'Disponible en cualquier momento', cs),
            ],
          ),
        ),
        const Spacer(flex: 3),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _isLoading ? null : _confirmCancellation,
            style: FilledButton.styleFrom(
              backgroundColor: cs.error,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Sí, cancelar mi suscripción',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () => context.pop(),
            child: Text(
              'No, quiero mantener mi plan',
              style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  /// Paso 4: Cancelación exitosa
  Widget _buildStepDone(ColorScheme cs) {
    return Column(
      children: [
        const Spacer(flex: 2),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              BootstrapIcons.check_circle,
              size: 64,
              color: cs.primary,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Suscripción cancelada',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Tu cuenta ha vuelto al plan Gratis. '
          'Siempre serás bienvenido/a de vuelta.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 48),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              context.go('/');
            },
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              'Volver al inicio',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextButton.icon(
          onPressed: () => context.push('/checkout'),
          icon: const Icon(BootstrapIcons.arrow_up_right, size: 18),
          label: const Text('Reactivar Pro más adelante'),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _infoRow(String label, String value, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                color: cs.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
