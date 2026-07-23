import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/quote_template.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:cotizapp/src/widgets/quote_creation_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla que lista las plantillas de cotización guardadas.
///
/// Permite precargar una plantilla para crear una nueva cotización
/// o eliminar plantillas existentes.
class QuoteTemplateListScreen extends StatelessWidget {
  const QuoteTemplateListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dateFormat = DateFormat.yMMMMd('es_CL');
    final dbService = SupabaseDatabaseService();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        title: const Text('Plantillas'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plantillas Guardadas',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: cs.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Selecciona una plantilla para precargar una cotización.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 24),
            // Banner Pro para usuarios Free
            ValueListenableBuilder<CompanyProfile?>(
              valueListenable: dbService.profileNotifier,
              builder: (context, profile, _) {
                if (profile?.isPaid ?? false) return const SizedBox.shrink();
                return _ProBanner(onTap: () => context.push('/plans'));
              },
            ),
            if (!(dbService.profileNotifier.value?.isPaid ?? false)) const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<List<QuoteTemplate>>(
                stream: dbService.getQuoteTemplates(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildSkeletonLoader(context);
                  }
                  if (snapshot.hasError) {
                    return AppEmptyState(
                      icon: BootstrapIcons.exclamation_triangle,
                      title: 'Error al cargar plantillas',
                      subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                    );
                  }

                  final templates = snapshot.data ?? [];

                  if (templates.isEmpty) {
                    return AppEmptyState(
                      icon: BootstrapIcons.bookmark,
                      title: 'Sin plantillas',
                      subtitle: 'Guarda una cotización como plantilla desde el visor de PDF.',
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(top: 4, bottom: 36),
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      final template = templates[index];
                      return Card(
                        child: ListTile(
                          onTap: () => _useTemplate(context, template),
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                            foregroundColor: Theme.of(context).colorScheme.primary,
                            child: const Icon(BootstrapIcons.bookmark_fill),
                          ),
                          title: Text(
                            template.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${template.sections.length} secciones · ${dateFormat.format(template.createdAt)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(BootstrapIcons.three_dots_vertical, size: 20),
                            onSelected: (value) async {
                              if (value == 'delete') {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Eliminar plantilla'),
                                    content: Text('¿Eliminar "${template.name}"?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                                        child: const Text('Eliminar'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  await dbService.deleteQuoteTemplate(template.id!);
                                }
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Eliminar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
                    },
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemCount: templates.length,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _useTemplate(BuildContext context, QuoteTemplate template) {
    final quote = Quote(
      folio: 0,
      clientId: '',
      clientName: '',
      date: DateTime.now(),
      sections: template.sections,
      paymentConditions: template.paymentConditions,
      notes: template.notes,
    );

    // Mostrar el modal de selección de tipo con los datos de la plantilla
    showQuoteCreationModal(context, extra: {
      'quote': quote,
      'isDuplicate': false,
    });
  }

  Widget _buildSkeletonLoader(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        height: 80,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: cs.surfaceContainerHighest);
  }
}

/// Banner informativo que indica que una funcionalidad requiere plan Pro.
class _ProBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _ProBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              cs.primary.withValues(alpha: 0.15),
              cs.primary.withValues(alpha: 0.08),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(BootstrapIcons.gem, color: cs.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Plantillas · ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                            fontSize: 13,
                          ),
                        ),
                        TextSpan(
                          text: 'Solo Pro',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Disponible solo en plan Profesional',
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(BootstrapIcons.chevron_right, color: cs.onSurfaceVariant, size: 18),
          ],
        ),
      ),
    );
  }
}
