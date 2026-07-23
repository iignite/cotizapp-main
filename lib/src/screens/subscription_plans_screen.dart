import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla de planes y suscripcion.
///
/// Muestra los planes disponibles: Gratis, Pro y Enterprise.
/// Detecta automaticamente el plan actual del usuario y permite cambiar.
class SubscriptionPlansScreen extends StatefulWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  State<SubscriptionPlansScreen> createState() => _SubscriptionPlansScreenState();
}

class _SubscriptionPlansScreenState extends State<SubscriptionPlansScreen> {
  final _dbService = SupabaseDatabaseService();
  CompanyProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _dbService.getProfile();
    if (mounted) {
      setState(() => _profile = profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final plan = _profile?.effectivePlan ?? 'free';
    final isFree = plan == 'free';
    final isPro = plan == 'pro';
    final isEnterprise = plan == 'enterprise';
    final planExpiresAt = _profile?.planExpiresAt;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        title: const Text('Planes'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Elige tu plan',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                      letterSpacing: -0.5,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Desbloquea todo el potencial de Cotizapp.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 32),

              // Plan Gratis
              _PlanCard(
                name: 'Gratis',
                price: '\$0',
                period: '/mes',
                description: 'Perfecto para comenzar y probar.',
                features: const [
                  '10 cotizaciones/mes',
                  '20 clientes',
                  '30 productos',
                  'Cotizacion simple',
                  'PDF basico con logo',
                  'Firma digital',
                  'Soporte por email',
                ],
                isCurrent: isFree,
                buttonText: isFree ? 'Plan actual' : 'Cambiar a Gratis',
                buttonColor: cs.surfaceContainerHighest,
                buttonTextColor: cs.onSurface,
                accentColor: Colors.grey,
                onSelect: !isFree ? () => context.push('/cancel-subscription') : null,
              ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1),

              const SizedBox(height: 16),

              // Plan Pro
              _PlanCard(
                name: 'Profesional',
                price: '\$12.990',
                period: '/mes',
                description: 'Para tecnicos y emprendedores en crecimiento.',
                features: const [
                  '100 cotizaciones/mes',
                  '200 clientes',
                  '500 productos',
                  'Cotizaciones por partidas',
                  'Descuentos por linea y global',
                  'Obras con geolocalizacion',
                  'Bitacora de mantenciones',
                  'Plantillas de cotizacion',
                  'PDF con logo y firma digital',
                  'Facturacion DTE (mock)',
                  'Exportar datos',
                  'Soporte prioritario',
                ],
                isRecommended: true,
                isCurrent: isPro,
                buttonText: isPro ? 'Plan activo' : 'Elegir Pro',
                buttonColor: isPro ? cs.tertiaryContainer : cs.primary,
                buttonTextColor: isPro ? cs.onTertiaryContainer : Colors.white,
                accentColor: cs.primary,
                onSelect: isPro ? null : () => context.push('/checkout'),
              ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

              const SizedBox(height: 16),

              // Plan Enterprise
              _PlanCard(
                name: 'Enterprise',
                price: '\$49.990',
                period: '/mes',
                description: 'Para empresas con equipos de ventas multiples.',
                features: const [
                  'Todo lo del plan Pro',
                  'Cotizaciones ilimitadas',
                  'Clientes ilimitados',
                  'Productos ilimitados',
                  'Dashboard con graficos avanzados',
                  'Multiples perfiles de empresa',
                  'Acceso a API/webhooks',
                  'Soporte prioritario',
                ],
                isCurrent: isEnterprise,
                buttonText: isEnterprise ? 'Plan activo' : 'Elegir Enterprise',
                buttonColor: isEnterprise ? cs.tertiaryContainer : const Color(0xFF8B5CF6),
                buttonTextColor: isEnterprise ? cs.onTertiaryContainer : Colors.white,
                accentColor: const Color(0xFF8B5CF6),
                onSelect: isEnterprise ? null : () => context.push('/checkout-enterprise'),
              ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.1),

              // Badge de vigencia si es Pro o Enterprise
              if (!isFree && planExpiresAt != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      Icon(BootstrapIcons.calendar_check, color: cs.primary, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Plan vigente hasta',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              DateFormat.yMMMMd('es_CL').format(planExpiresAt),
                              style: TextStyle(
                                fontSize: 14,
                                color: cs.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 300.ms),
              ],

              const SizedBox(height: 32),

              // Ayuda para elegir
              Center(
                child: TextButton.icon(
                  onPressed: () => context.push('/plan-help'),
                  icon: const Icon(BootstrapIcons.question_circle),
                  label: const Text('Necesitas ayuda para elegir?'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final String name;
  final String price;
  final String period;
  final String description;
  final List<String> features;
  final bool isCurrent;
  final bool isRecommended;
  final String buttonText;
  final Color buttonColor;
  final Color buttonTextColor;
  final Color accentColor;
  final VoidCallback? onSelect;

  const _PlanCard({
    required this.name,
    required this.price,
    required this.period,
    required this.description,
    required this.features,
    this.isCurrent = false,
    this.isRecommended = false,
    required this.buttonText,
    required this.buttonColor,
    required this.buttonTextColor,
    required this.accentColor,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isRecommended ? accentColor.withValues(alpha: 0.5) : cs.outline.withValues(alpha: 0.2),
          width: isRecommended ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isRecommended)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Recomendado',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            if (isRecommended) const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                ),
                if (isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Actual',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: cs.onSurface,
                      ),
                ),
                const SizedBox(width: 4),
                Text(
                  period,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...features.map((feature) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(BootstrapIcons.check_circle_fill, color: accentColor, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          feature,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: cs.onSurface,
                              ),
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: isCurrent && onSelect == null ? null : onSelect,
                style: FilledButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: buttonTextColor,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  buttonText,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
