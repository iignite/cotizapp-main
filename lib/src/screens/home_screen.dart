import 'dart:math';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:cotizapp/src/widgets/quote_creation_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'es_CL',
    symbol: '\$',
    decimalDigits: 0,
  );

  /// Cotizaciones cargadas directamente (más confiable que el stream en tablet).
  List<Quote> _quotes = [];
  bool _quotesLoading = true;
  String? _quotesError;

  @override
  void initState() {
    super.initState();
    // Carga el perfil inicialmente para poblar el notifier.
    _dbService.getProfile();
    _loadQuotes();
  }

  /// Carga las cotizaciones directamente desde la BD.
  Future<void> _loadQuotes() async {
    setState(() {
      _quotesLoading = true;
      _quotesError = null;
    });
    try {
      final quotes = await _dbService.getQuotesList();
      if (mounted) {
        setState(() {
          _quotes = quotes;
          _quotesLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _quotesError = e.toString();
          _quotesLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModernBackground(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera de bienvenida personalizada (reactiva)
            ValueListenableBuilder<CompanyProfile?>(
              valueListenable: _dbService.profileNotifier,
              builder: (context, profile, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile != null ? 'Hola, ${profile.name}' : 'Panel de Control',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: -0.5,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gestión inteligente para tu negocio.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
                    ),
                    if (profile != null) ...[
                      const SizedBox(height: 12),
                      _PlanBadge(profile: profile),
                    ],
                  ],
                ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.1);
              },
            ),
            
            const SizedBox(height: 24),
            
            // Acciones rápidas con diseño más limpio
            _QuickActions(
              onNewQuote: () => showQuoteCreationModal(context),
              onNewClient: () => context.push('/clients/new'),
              onNewProduct: () => context.push('/products/new'),
            ).animate().fadeIn(delay: 200.ms).scale(begin: const Offset(0.95, 0.95)),

            const SizedBox(height: 28),
            
            // Tarjetas de estadísticas con mejores gradientes
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 720 ? 3 : 1;
                final spacing = 16.0;
                final cardWidth = (constraints.maxWidth - (columns - 1) * spacing) / columns;
                
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    SizedBox(
                      width: cardWidth,
                      child: StreamBuilder<int>(
                        stream: _dbService.getClients().map((list) => list.length),
                        builder: (context, snapshot) {
                          final isLoading = snapshot.connectionState == ConnectionState.waiting;
                          final value = snapshot.data ?? 0;
                          return _StatCardData(
                            title: 'Clientes',
                            icon: BootstrapIcons.people_fill,
                            isLoading: isLoading,
                            value: value,
                            gradient: _accentGradient(context, 0.75),
                            onTap: () => context.push('/clients'),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: StreamBuilder<int>(
                        stream: _dbService.getProducts().map((list) => list.length),
                        builder: (context, snapshot) {
                          final isLoading = snapshot.connectionState == ConnectionState.waiting;
                          final value = snapshot.data ?? 0;
                          return _StatCardData(
                            title: 'Productos',
                            icon: BootstrapIcons.box_fill,
                            isLoading: isLoading,
                            value: value,
                            gradient: _accentGradient(context, 0.55),
                            onTap: () => context.push('/products'),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: StreamBuilder<int>(
                        stream: _dbService.getWorks().map((list) => list.length),
                        builder: (context, snapshot) {
                          final isLoading = snapshot.connectionState == ConnectionState.waiting;
                          final value = snapshot.data ?? 0;
                          return _StatCardData(
                            title: 'Obras',
                            icon: BootstrapIcons.building_fill,
                            isLoading: isLoading,
                            value: value,
                            gradient: _accentGradient(context, 0.12),
                            onTap: () => context.push('/works'),
                          );
                        },
                      ),
                    ),
                    SizedBox(
                      width: cardWidth,
                      child: StreamBuilder<int>(
                        stream: _dbService.getMaintenanceLogs().map((list) => list.length),
                        builder: (context, snapshot) {
                          final isLoading = snapshot.connectionState == ConnectionState.waiting;
                          final value = snapshot.data ?? 0;
                          return _StatCardData(
                            title: 'Bitácoras',
                            icon: BootstrapIcons.journal_bookmark_fill,
                            isLoading: isLoading,
                            value: value,
                            gradient: _accentGradient(context, 0.35),
                            onTap: () => context.push('/maintenance'),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 28),

            // Métricas de facturación y actividad
            FutureBuilder<Map<String, dynamic>>(
              future: _dbService.getDashboardMetrics(),
              builder: (context, metricsSnapshot) {
                final metrics = metricsSnapshot.data ?? {};
                return _DashboardMetrics(
                  totalInvoiced: metrics['total_invoiced'] as double? ?? 0,
                  signedQuotes: metrics['signed_quotes'] as int? ?? 0,
                  monthlyQuotes: metrics['monthly_quotes'] as int? ?? 0,
                  currency: _currency,
                ).animate().fadeIn(delay: 300.ms);
              },
            ),

            const SizedBox(height: 32),
            
            // Sección de cotizaciones: carga directa más confiable que stream
            Builder(
              builder: (context) {
                if (_quotesLoading) {
                  return _buildSkeletonLoader();
                }
                
                if (_quotesError != null) {
                  return _EmptyCard(
                    icon: BootstrapIcons.exclamation_triangle,
                    title: 'Error al cargar cotizaciones',
                    subtitle: 'Toca para reintentar.',
                    actionLabel: 'Reintentar',
                    onAction: _loadQuotes,
                  );
                }
                
                final quotes = _quotes;
                final quotesCount = quotes.length;
                
                return Column(
                  children: [
                    // Tarjeta de estadística de cotizaciones (inyectada aquí)
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cardWidth = constraints.maxWidth;
                        return SizedBox(
                          width: cardWidth,
                          child: _StatCardData(
                            title: 'Cotizaciones',
                            icon: BootstrapIcons.file_earmark_text_fill,
                            isLoading: false,
                            value: quotesCount,
                            gradient: _accentGradient(context, 0.72),
                            onTap: () => context.push('/quotes'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    _LatestQuotesCard(
                      quotes: quotes,
                      currency: _currency,
                      onTapQuote: (quote) => context.push(
                        quote.id != null ? '/quotes/${quote.id}' : '/quotes',
                        extra: quote.id != null ? quote : null,
                      ),
                      onTapPdf: (quote) {
                        if (quote.id != null) {
                          context.push('/quotes/${quote.id}/pdf', extra: quote);
                        }
                      },
                      onCreateQuote: () => showQuoteCreationModal(context),
                      onViewAll: () => context.push('/quotes'),
                    ),
                    const SizedBox(height: 24),
                    _TopClientsCard(
                      quotes: quotes,
                      currency: _currency,
                      onGoToClients: () => context.go('/clients'),
                    ),
                  ],
                ).animate().fadeIn(duration: 800.ms);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Loader simplificado que simula estructura para mejor UX
  Widget _buildSkeletonLoader() {
    return Column(
      children: List.generate(2, (index) => Container(
        height: 200,
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      )),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: Theme.of(context).colorScheme.surfaceContainerHighest);
  }
}

/// Tarjeta de estadística que muestra un contador con gradiente.
///
/// Versión estática que recibe los datos directamente en lugar de un stream.
class _StatCardData extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isLoading;
  final int value;
  final LinearGradient gradient;
  final VoidCallback? onTap;

  const _StatCardData({
    required this.title,
    required this.icon,
    required this.isLoading,
    required this.value,
    required this.gradient,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: gradient.colors.last.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(10),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontWeight: FontWeight.w700,
                          ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOut,
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: isLoading
                          ? const SizedBox(
                              key: ValueKey('loading'),
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              '$value',
                              key: ValueKey<int>(value),
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                    ),
                  ],
                ),
              ),
              const Icon(
                BootstrapIcons.chevron_right,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 450.ms, curve: Curves.easeOut).slideY(
          begin: 0.12,
          curve: Curves.easeOut,
        );
  }
}

/// Barra de acciones rápidas para crear cotización, cliente o producto.
class _QuickActions extends StatelessWidget {
  final VoidCallback onNewQuote;
  final VoidCallback onNewClient;
  final VoidCallback onNewProduct;

  const _QuickActions({
    required this.onNewQuote,
    required this.onNewClient,
    required this.onNewProduct,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: BootstrapIcons.plus_circle,
            label: 'Nueva cotización',
            onTap: onNewQuote,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionButton(
            icon: BootstrapIcons.person_plus,
            label: 'Nuevo cliente',
            onTap: onNewClient,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionButton(
            icon: BootstrapIcons.box_seam,
            label: 'Nuevo producto',
            onTap: onNewProduct,
          ),
        ),
      ],
    );
  }
}

/// Botón individual de acción rápida con ícono y etiqueta.
/// Usa el color primario del tema para máxima legibilidad en light y dark.
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.primaryContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: cs.primary, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta que muestra las últimas cotizaciones con acceso rápido a PDF y edición.
class _LatestQuotesCard extends StatelessWidget {
  final List<Quote> quotes;
  final NumberFormat currency;
  final void Function(Quote) onTapQuote;
  final void Function(Quote) onTapPdf;
  final VoidCallback onCreateQuote;
  final VoidCallback onViewAll;

  const _LatestQuotesCard({
    required this.quotes,
    required this.currency,
    required this.onTapQuote,
    required this.onTapPdf,
    required this.onCreateQuote,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    if (quotes.isEmpty) {
      return _EmptyCard(
        icon: BootstrapIcons.file_earmark_text,
        title: 'Aún no tienes cotizaciones',
        subtitle: 'Crea tu primera cotización y aparecerá aquí.',
        actionLabel: 'Nueva cotización',
        onAction: onCreateQuote,
      );
    }

    final sorted = [...quotes]..sort((a, b) => b.date.compareTo(a.date));
    final latest = sorted.take(min(5, sorted.length)).toList();

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              title: 'Últimas cotizaciones',
              icon: BootstrapIcons.clock_history,
              actionLabel: 'Ver todas',
              onAction: onViewAll,
            ),
            const SizedBox(height: 12),
            ...latest.map(
              (quote) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        BootstrapIcons.file_earmark_text,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${quote.folio} · ${quote.clientName.isEmpty ? 'Cliente sin nombre' : quote.clientName}',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd MMM yyyy').format(quote.date),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          currency.format(quote.total),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                BootstrapIcons.eye,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () => onTapQuote(quote),
                              tooltip: 'Ver / editar',
                            ),
                            IconButton(
                              icon: Icon(
                                BootstrapIcons.file_pdf,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              onPressed: () => onTapPdf(quote),
                              tooltip: 'Ver PDF',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta que muestra los clientes con mayor monto cotizado.
class _TopClientsCard extends StatelessWidget {
  final List<Quote> quotes;
  final NumberFormat currency;
  final VoidCallback onGoToClients;

  const _TopClientsCard({
    required this.quotes,
    required this.currency,
    required this.onGoToClients,
  });

  @override
  Widget build(BuildContext context) {
    if (quotes.isEmpty) {
      return _EmptyCard(
        icon: BootstrapIcons.people,
        title: 'Sin clientes cotizados',
        subtitle: 'Cuando emitas cotizaciones, verás aquí los más frecuentes.',
        actionLabel: 'Ir a clientes',
        onAction: onGoToClients,
      );
    }

    final Map<String, _ClientAggregate> totals = {};
    for (final quote in quotes) {
      final key = quote.clientName.isEmpty ? 'Cliente sin nombre' : quote.clientName;
      totals.putIfAbsent(key, () => _ClientAggregate());
      totals[key]!.total += quote.total;
      totals[key]!.count += 1;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.total.compareTo(a.value.total));
    final top = sorted.take(min(5, sorted.length)).toList();
    final maxTotal =
        top.fold<double>(0, (maxValue, e) => e.value.total > maxValue ? e.value.total : maxValue);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardHeader(
              title: 'Clientes con más monto',
              icon: BootstrapIcons.bar_chart,
              actionLabel: 'Ver clientes',
              onAction: onGoToClients,
            ),
            const SizedBox(height: 12),
            ...top.map((entry) {
              final percentage = maxTotal == 0 ? 0.0 : entry.value.total / maxTotal;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currency.format(entry.value.total),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                      ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: percentage,
                        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        color: Theme.of(context).colorScheme.primary,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.value.count} cotización(es)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Encabezado de tarjeta con ícono, título y botón de acción.
class _CardHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final String actionLabel;
  final VoidCallback onAction;

  const _CardHeader({
    required this.title,
    required this.icon,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Widget de estado vacío con ícono, título, subtítulo y botón de acción.
class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 32),
            const SizedBox(height: 10),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onAction,
              icon: const Icon(BootstrapIcons.arrow_right),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge que muestra el plan actual y el uso del mes.
class _PlanBadge extends StatelessWidget {
  final CompanyProfile profile;

  const _PlanBadge({required this.profile});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isPaid = profile.isPaid;
    final planLabel = profile.isEnterprise ? 'ENTERPRISE' : profile.effectivePlan.toUpperCase();
    final accentColor = profile.isEnterprise ? const Color(0xFF8B5CF6) : cs.primary;
    final percentage = isPaid || profile.quotesLimit <= 0
        ? 0.0
        : (profile.quotesUsedThisMonth / profile.quotesLimit).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  planLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: accentColor,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                isPaid
                    ? 'Cotizaciones ilimitadas'
                    : '${profile.quotesUsedThisMonth} / ${profile.quotesLimit} cotizaciones',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percentage,
              backgroundColor: cs.surfaceContainerHighest,
              color: percentage > 0.8 ? Colors.orange : cs.primary,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de métricas de facturación y actividad del mes.
class _DashboardMetrics extends StatelessWidget {
  final double totalInvoiced;
  final int signedQuotes;
  final int monthlyQuotes;
  final NumberFormat currency;

  const _DashboardMetrics({
    required this.totalInvoiced,
    required this.signedQuotes,
    required this.monthlyQuotes,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen del mes',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MetricItem(
                  icon: BootstrapIcons.file_earmark_check,
                  label: 'Facturado',
                  value: currency.format(totalInvoiced),
                  color: cs.primary,
                ),
              ),
              Expanded(
                child: _MetricItem(
                  icon: BootstrapIcons.pen,
                  label: 'Firmadas',
                  value: '$signedQuotes',
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Expanded(
                child: _MetricItem(
                  icon: BootstrapIcons.file_earmark_text,
                  label: 'Cotizadas',
                  value: '$monthlyQuotes',
                  color: cs.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: cs.onSurface,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}

class _ClientAggregate {
  double total = 0;
  int count = 0;
}

/// Deriva gradientes visualmente distintos a partir del accent color.
LinearGradient _accentGradient(BuildContext context, double shift) {
  final base = HSLColor.fromColor(Theme.of(context).colorScheme.primary);
  final c1 = base.withHue((base.hue + shift * 0.6 * 360) % 360).toColor();
  final c2 = base.withHue((base.hue + shift * 360) % 360).toColor();
  return LinearGradient(
    colors: [c1, c2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
