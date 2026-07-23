import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Pantalla de ayuda para elegir un plan.
///
/// Muestra una tabla comparativa, FAQ y un boton de contacto.
class PlanHelpScreen extends StatelessWidget {
  const PlanHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        title: const Text('Ayuda para elegir'),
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
                'Que plan necesitas?',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: cs.onSurface,
                      letterSpacing: -0.5,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Comparamos los tres planes para que tomes la mejor decision.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 32),

              // Tabla comparativa
              _ComparisonTable(),

              const SizedBox(height: 32),

              // FAQ
              Text(
                'Preguntas frecuentes',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ).animate().fadeIn(delay: 200.ms),
              const SizedBox(height: 16),
              _FaqItem(
                question: 'Puedo cancelar en cualquier momento?',
                answer: 'Si, puedes cancelar tu suscripcion cuando quieras. Seguiras teniendo acceso hasta el final del periodo pagado.',
              ).animate().fadeIn(delay: 250.ms),
              _FaqItem(
                question: 'Que pasa si excedo el limite del plan Gratis?',
                answer: 'Te mostraremos un aviso y te invitaremos a actualizar. No perderas los datos que ya tienes.',
              ).animate().fadeIn(delay: 300.ms),
              _FaqItem(
                question: 'El pago es seguro?',
                answer: 'Si, utilizamos encriptacion SSL de 256 bits. Tus datos de tarjeta nunca se almacenan en nuestros servidores.',
              ).animate().fadeIn(delay: 350.ms),
              _FaqItem(
                question: 'Puedo cambiar de plan mas adelante?',
                answer: 'Por supuesto. Puedes actualizar o degradar tu plan en cualquier momento desde tu perfil.',
              ).animate().fadeIn(delay: 400.ms),

              const SizedBox(height: 32),

              // CTA
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.push('/plans'),
                  icon: const Icon(BootstrapIcons.gem),
                  label: const Text('Ver planes y precios', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
              ).animate().fadeIn(delay: 450.ms).slideY(begin: 0.1),

              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/contact-sales'),
                  icon: const Icon(BootstrapIcons.envelope),
                  label: const Text('Hablar con ventas'),
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
              ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final features = [
      _FeatureRow('Cotizaciones/mes', '10', '100', 'Ilimitadas'),
      _FeatureRow('Clientes', '20', '200', 'Ilimitados'),
      _FeatureRow('Productos', '30', '500', 'Ilimitados'),
      _FeatureRow('Obras', '-', 'Ilimitadas', 'Ilimitadas'),
      _FeatureRow('Bitacoras', '-', 'Ilimitadas', 'Ilimitadas'),
      _FeatureRow('Cotiz. por partidas', '-', '✓', '✓'),
      _FeatureRow('Descuentos', '-', '✓', '✓'),
      _FeatureRow('Plantillas', '-', '✓', '✓'),
      _FeatureRow('PDF con logo + firma', '✓', '✓', '✓'),
      _FeatureRow('Facturacion DTE', '-', '✓', '✓'),
      _FeatureRow('Exportar datos', '-', '✓', '✓'),
      _FeatureRow('Dashboard avanzado', '-', '-', '✓'),
      _FeatureRow('API / webhooks', '-', '-', '✓'),
      _FeatureRow('Soporte', 'Email', 'Prioritario', 'Prioritario'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Caracteristica',
                    style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Gratis',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Pro',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Enterprise',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700, color: const Color(0xFF8B5CF6)),
                  ),
                ),
              ],
            ),
          ),
          ...features.asMap().entries.map((entry) {
            final index = entry.key;
            final feature = entry.value;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: index < features.length - 1
                    ? Border(bottom: BorderSide(color: cs.outline.withValues(alpha: 0.1)))
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(feature.name, style: TextStyle(color: cs.onSurface)),
                  ),
                  Expanded(
                    child: _buildCell(feature.free, cs),
                  ),
                  Expanded(
                    child: _buildCell(feature.pro, cs, highlight: true),
                  ),
                  Expanded(
                    child: _buildCell(feature.enterprise, cs, highlight: true, enterprise: true),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1);
  }

  Widget _buildCell(String value, ColorScheme cs, {bool highlight = false, bool enterprise = false}) {
    return Text(
      value,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: value == '—' || value == '-'
            ? cs.onSurfaceVariant
            : (enterprise ? const Color(0xFF8B5CF6) : (highlight ? cs.primary : cs.onSurface)),
        fontWeight: value == '✓' ? FontWeight.w700 : null,
      ),
    );
  }
}

class _FeatureRow {
  final String name;
  final String free;
  final String pro;
  final String enterprise;

  _FeatureRow(this.name, this.free, this.pro, this.enterprise);
}

class _FaqItem extends StatefulWidget {
  final String question;
  final String answer;

  const _FaqItem({required this.question, required this.answer});

  @override
  State<_FaqItem> createState() => _FaqItemState();
}

class _FaqItemState extends State<_FaqItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.question,
                      style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                  ),
                  Icon(
                    _expanded ? BootstrapIcons.chevron_up : BootstrapIcons.chevron_down,
                    color: cs.onSurfaceVariant,
                    size: 18,
                  ),
                ],
              ),
              if (_expanded) ...[
                const SizedBox(height: 10),
                Text(
                  widget.answer,
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
