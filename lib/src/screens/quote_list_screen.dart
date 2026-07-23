import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/services/billing_pdf_service.dart';
import 'package:cotizapp/src/services/billing_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:cotizapp/src/widgets/quote_creation_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Pantalla que muestra la lista de cotizaciones con búsqueda, ordenamiento y acciones.
///
/// Permite buscar por cliente o folio, ordenar por folio, y acceder a opciones como
/// editar, duplicar, firmar, facturar y eliminar cotizaciones.
class QuoteListScreen extends StatefulWidget {
  const QuoteListScreen({super.key});

  @override
  State<QuoteListScreen> createState() => _QuoteListScreenState();
}

class _QuoteListScreenState extends State<QuoteListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();

  String _searchQuery = '';
  bool _sortAscending = false;
  QuoteStatus? _statusFilter;
  List<Quote> _quotes = [];
  CompanyProfile? _profile;
  bool _isLoading = true;
  String? _error;

  bool get _isFree => _profile?.isFree ?? true;

  @override
  void initState() {
    super.initState();
    _loadQuotes();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _dbService.getProfile();
    if (mounted) {
      setState(() => _profile = profile);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadQuotes() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final quotes = await _dbService.getQuotesWithItems();
      if (mounted) {
        setState(() {
          _quotes = quotes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final NumberFormat currencyFormatter = NumberFormat.currency(
      locale: 'es_CL',
      symbol: '\$',
      decimalDigits: 0,
      customPattern: '\$#,##0',
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cotizaciones',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Da seguimiento a tus cotizaciones con un resumen claro.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            // Buscador y filtros mejorados
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar por cliente o folio...',
                      prefixIcon: const Icon(BootstrapIcons.search, size: 20),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  height: 56,
                  width: 56,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: IconButton(
                    icon: Icon(
                      _sortAscending
                          ? BootstrapIcons.sort_numeric_down
                          : BootstrapIcons.sort_numeric_up_alt,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () => setState(() => _sortAscending = !_sortAscending),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).colorScheme.outline),
                  ),
                  child: _buildStatusFilter(context),
                ),
              ],
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
            const SizedBox(height: 20),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadQuotes,
                child: _isLoading
                    ? _buildSkeletonLoader()
                    : _error != null
                        ? AppEmptyState(
                            icon: BootstrapIcons.exclamation_triangle,
                            title: 'Error al cargar datos',
                            subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                          )
                        : _buildQuoteList(currencyFormatter),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: 'Plantillas',
              child: FloatingActionButton.small(
                heroTag: 'quote_list_templates',
                onPressed: () => context.push('/templates'),
                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer,
                child: const Icon(BootstrapIcons.bookmark_fill),
              ),
            ),
            const SizedBox(height: 12),
            Tooltip(
              message: 'Nueva Cotización',
              child: FloatingActionButton(
                heroTag: 'quote_list_new',
                onPressed: () => showQuoteCreationModal(context),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                child: const Icon(BootstrapIcons.plus_lg),
              ),
            ).animate().scale(delay: 500.ms, curve: Curves.easeOutBack),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  /// Muestra un diálogo para cambiar el estado de una cotización.
  Future<void> _showChangeStatusDialog(BuildContext context, Quote quote) async {
    final selected = await showDialog<QuoteStatus>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cambiar estado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: QuoteStatus.values.map((status) {
            return ListTile(
              leading: Icon(
                _statusIconData(status),
                color: _statusColor(context, status),
              ),
              title: Text(_statusLabel(status)),
              trailing: quote.status == status
                  ? Icon(BootstrapIcons.check, color: _statusColor(context, status))
                  : null,
              onTap: () => Navigator.pop(context, status),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (selected != null && selected != quote.status && context.mounted) {
      try {
        await _dbService.updateQuoteStatus(quote.id!, selected);
        await _loadQuotes();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Estado cambiado a ${_statusLabel(selected)}'),
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al cambiar estado: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    }
  }

  IconData _statusIconData(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.draft:
        return BootstrapIcons.file_earmark;
      case QuoteStatus.sent:
        return BootstrapIcons.send;
      case QuoteStatus.accepted:
        return BootstrapIcons.check_circle;
      case QuoteStatus.rejected:
        return BootstrapIcons.x_circle;
      case QuoteStatus.expired:
        return BootstrapIcons.clock_history;
    }
  }

  Widget _buildSkeletonLoader() {
    final cs = Theme.of(context).colorScheme;
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        height: 100,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms, color: cs.surfaceContainerHighest);
  }

  Widget _buildStatusFilter(BuildContext context) {
    return PopupMenuButton<QuoteStatus?>(
      tooltip: 'Filtrar por estado',
      icon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              BootstrapIcons.funnel,
              color: _statusFilter != null
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              size: 22,
            ),
            if (_statusFilter != null) ...[
              const SizedBox(width: 4),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
      onSelected: (status) => setState(() => _statusFilter = status),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: null,
          child: Text('Todos los estados'),
        ),
        const PopupMenuDivider(),
        ...QuoteStatus.values.map((status) {
          return PopupMenuItem(
            value: status,
            child: Row(
              children: [
                 _statusIcon(context, status),
                const SizedBox(width: 10),
                Text(_statusLabel(status)),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _statusIcon(BuildContext context, QuoteStatus status) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case QuoteStatus.draft:
        return Icon(BootstrapIcons.file_earmark, size: 18, color: cs.onSurfaceVariant);
      case QuoteStatus.sent:
        return Icon(BootstrapIcons.send, size: 18, color: cs.primary);
      case QuoteStatus.accepted:
        return Icon(BootstrapIcons.check_circle, size: 18, color: cs.primary);
      case QuoteStatus.rejected:
        return Icon(BootstrapIcons.x_circle, size: 18, color: cs.error);
      case QuoteStatus.expired:
        return Icon(BootstrapIcons.clock_history, size: 18, color: cs.tertiary);
    }
  }

  String _statusLabel(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.draft:
        return 'Borrador';
      case QuoteStatus.sent:
        return 'Enviada';
      case QuoteStatus.accepted:
        return 'Aceptada';
      case QuoteStatus.rejected:
        return 'Rechazada';
      case QuoteStatus.expired:
        return 'Vencida';
    }
  }

  Color _statusColor(BuildContext context, QuoteStatus status) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case QuoteStatus.draft:
        return cs.onSurfaceVariant;
      case QuoteStatus.sent:
        return cs.primary;
      case QuoteStatus.accepted:
        return cs.primary;
      case QuoteStatus.rejected:
        return cs.error;
      case QuoteStatus.expired:
        return cs.tertiary;
    }
  }

  Widget _buildQuoteList(NumberFormat currencyFormatter) {
    var quotes = _quotes;

    // Filtrado por estado
    if (_statusFilter != null) {
      quotes = quotes.where((q) => q.status == _statusFilter).toList();
    }

    // Filtrado por búsqueda
    if (_searchQuery.isNotEmpty) {
      quotes = quotes.where((quote) {
        final folio = quote.folio.toString();
        final client = quote.clientName.toLowerCase();
        return folio.contains(_searchQuery) || client.contains(_searchQuery);
      }).toList();
    }

    // Ordenamiento
    quotes.sort((a, b) =>
        _sortAscending ? a.folio.compareTo(b.folio) : b.folio.compareTo(a.folio));

    if (quotes.isEmpty) {
      return AppEmptyState(
        icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.receipt_cutoff,
        title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'No hay cotizaciones',
        subtitle: _searchQuery.isNotEmpty
            ? 'No encontramos coincidencias para "$_searchQuery".'
            : 'Comienza creando tu primera cotización profesional.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 4, bottom: 96),
      physics: const BouncingScrollPhysics(),
      itemBuilder: (context, index) {
        final quote = quotes[index];
        return _QuoteTile(
          quote: quote,
          currencyFormatter: currencyFormatter,
          isFree: _isFree,
          onOpenPdf: () => context.push('/quotes/${quote.id}/pdf', extra: quote),
          onEdit: () {
            final isComplex = quote.sections.length > 1 ||
                quote.sections.any((s) => s.subsections.isNotEmpty) ||
                (quote.sections.isNotEmpty && quote.sections.first.name != 'General');
            context.push(isComplex ? '/quotes/${quote.id}/zone' : '/quotes/${quote.id}', extra: quote);
          },
          onDuplicate: () => _duplicateQuote(context, _dbService, quote),
          onSign: () => context.push('/quotes/${quote.id}/sign', extra: quote).then((_) => _loadQuotes()),
          onDelete: () => _confirmDelete(context, _dbService, quote),
          onBill: () => _showBillingOptions(context, quote),
          onChangeStatus: () => _showChangeStatusDialog(context, quote),
        ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
      },
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemCount: quotes.length,
    );
  }

  /// Muestra las opciones de facturación (Factura o Boleta) para una cotización.
  Future<void> _showBillingOptions(BuildContext context, Quote quote) async {
    if (quote.isInvoiced) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Esta cotización ya fue facturada. Anule el documento desde Facturación para emitir uno nuevo.'),
          backgroundColor: Theme.of(context).colorScheme.errorContainer,
        ),
      );
      return;
    }

    final profile = await _dbService.getProfile();
    if (profile == null || profile.giro.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Configura los datos de facturación en tu perfil antes de continuar.'),
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
          ),
        );
      }
      return;
    }

    if (!context.mounted) return;

    final receiver = await _dbService.getClientById(quote.clientId);
    if (receiver == null) return;

    if (!context.mounted) return;

    final billingService = BillingService();
    final pdfService = BillingPdfService();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => _BillingOptionsSheet(
        quote: quote,
        receiver: receiver,
        profile: profile,
        billingService: billingService,
        pdfService: pdfService,
        onDocumentEmitted: () => setState(() {}),
      ),
    );
  }

  /// Duplica una cotización existente con un nuevo folio y fecha actual.
  Future<void> _duplicateQuote(
    BuildContext context,
    SupabaseDatabaseService service,
    Quote quote,
  ) async {
    try {
      await service.duplicateQuote(quote);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Cotización duplicada correctamente'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
        await _loadQuotes();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al duplicar: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  /// Muestra un diálogo de confirmación antes de eliminar una cotización.
  Future<void> _confirmDelete(
    BuildContext context,
    SupabaseDatabaseService service,
    Quote quote,
  ) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          surfaceTintColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 64,
                width: 64,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  BootstrapIcons.trash,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Eliminar cotización',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '¿Eliminar la cotización #${quote.folio}? Esta acción no se puede deshacer.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        side: BorderSide(color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Cancelar', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await service.deleteQuote(quote.id!);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          await _loadQuotes();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.error,
                        foregroundColor: Theme.of(context).colorScheme.onError,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text('Eliminar', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onError)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Bottom sheet para seleccionar tipo de documento y condición de pago.
class _BillingOptionsSheet extends StatefulWidget {
  final Quote quote;
  final dynamic receiver;
  final dynamic profile;
  final BillingService billingService;
  final BillingPdfService pdfService;
  final VoidCallback onDocumentEmitted;

  const _BillingOptionsSheet({
    required this.quote,
    required this.receiver,
    required this.profile,
    required this.billingService,
    required this.pdfService,
    required this.onDocumentEmitted,
  });

  @override
  State<_BillingOptionsSheet> createState() => _BillingOptionsSheetState();
}

class _BillingOptionsSheetState extends State<_BillingOptionsSheet> {
  int _paymentDays = 0;

  static const _paymentOptions = [
    {'label': 'Contado', 'days': 0},
    {'label': '15 días', 'days': 15},
    {'label': '30 días', 'days': 30},
    {'label': '45 días', 'days': 45},
    {'label': '60 días', 'days': 60},
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, scrollController) => SingleChildScrollView(
        controller: scrollController,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Emitir Documento',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Selecciona el tipo de documento y condición de pago.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 20),

              // Selector de condición de pago
              Text(
                'Condición de Pago',
                style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paymentOptions.map((opt) {
                  final isSelected = _paymentDays == opt['days'];
                  return FilterChip(
                    label: Text(opt['label'] as String),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _paymentDays = opt['days'] as int),
                    selectedColor: cs.primaryContainer,
                    checkmarkColor: cs.onPrimaryContainer,
                    labelStyle: TextStyle(
                      color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Opciones de documento
              Text(
                'Tipo de Documento',
                style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(BootstrapIcons.file_earmark_text_fill, color: cs.primary),
                  title: const Text('Factura Electrónica (DTE 33)'),
                  subtitle: Text(
                    'Vencimiento: ${_paymentDays == 0 ? 'Contado' : '$_paymentDays días'}',
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                  onTap: () => _emit(BillingDocumentType.invoice),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  leading: Icon(BootstrapIcons.receipt_cutoff, color: cs.primary),
                  title: const Text('Boleta Electrónica (DTE 39)'),
                  subtitle: const Text('Pago inmediato al consumidor final.'),
                  onTap: () => _emit(BillingDocumentType.receipt),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _emit(BillingDocumentType type) async {
    try {
      final doc = await widget.billingService.createDocumentFromQuote(
        quote: widget.quote,
        type: type,
        emitter: widget.profile,
        receiver: widget.receiver,
        paymentDays: _paymentDays,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${doc.typeName} N°${doc.folio} emitida correctamente.'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );

      final bytes = await widget.pdfService.generateBillingPdf(doc);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => bytes,
        name: '${doc.typeName.replaceAll(' ', '_')}_${doc.folio}.pdf',
      );

      if (!mounted) return;
      widget.onDocumentEmitted();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al emitir documento: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

/// Widget que representa una cotización individual en la lista.
///
/// Muestra folio, cliente, fecha, monto total y badge de firmado.
class _QuoteTile extends StatelessWidget {
  final Quote quote;
  final NumberFormat currencyFormatter;
  final bool isFree;
  final VoidCallback onOpenPdf;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onSign;
  final VoidCallback onBill;
  final VoidCallback onChangeStatus;

  const _QuoteTile({
    required this.quote,
    required this.currencyFormatter,
    required this.isFree,
    required this.onOpenPdf,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onSign,
    required this.onBill,
    required this.onChangeStatus,
  });

  @override
  Widget build(BuildContext context) {
    final DateFormat dateFormat = DateFormat.yMMMMd('es_CL');
    return Card(
      child: ListTile(
        leading: Hero(
          tag: 'quote_avatar_${quote.folio}',
          child: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
            foregroundColor: Theme.of(context).colorScheme.primary,
            child: const Icon(BootstrapIcons.receipt),
          ),
        ),
        title: Text(
            '#${quote.folio} · ${quote.clientName}',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              dateFormat.format(quote.date),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    // Badge de estado principal (solo si no está facturada ni firmada)
                    if (!quote.isInvoiced && quote.signatureUrl == null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _statusColor(context, quote.status).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _statusLabel(quote.status).toUpperCase(),
                          style: TextStyle(
                            color: _statusColor(context, quote.status),
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    Text(
                      currencyFormatter.format(quote.total),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (quote.isInvoiced)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'FACTURADA',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (quote.signatureUrl != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'FIRMADO',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(BootstrapIcons.three_dots_vertical, size: 20),
          iconSize: 20,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onSelected: (value) {
            switch (value) {
              case 'pdf':
                onOpenPdf();
                break;
              case 'edit':
                onEdit();
                break;
              case 'duplicate':
                onDuplicate();
                break;
              case 'sign':
                onSign();
                break;
              case 'bill':
                onBill();
                break;
              case 'status':
                onChangeStatus();
                break;
              case 'delete':
                onDelete();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'pdf', child: Text('Ver PDF')),
            const PopupMenuItem(value: 'edit', child: Text('Editar')),
            const PopupMenuItem(value: 'duplicate', child: Text('Duplicar')),
            PopupMenuItem(
              value: 'status',
              child: Row(
                children: [
                  const Icon(BootstrapIcons.arrow_repeat, size: 18),
                  const SizedBox(width: 8),
                  Text('Cambiar estado (${_statusLabel(quote.status)})'),
                ],
              ),
            ),
            if (quote.signatureUrl == null)
              const PopupMenuItem(value: 'sign', child: Text('Firmar Contrato')),
            PopupMenuItem(
              value: quote.isInvoiced || isFree ? null : 'bill',
              enabled: !quote.isInvoiced && !isFree,
              child: Row(
                children: [
                  Icon(
                    BootstrapIcons.file_earmark_check,
                    size: 18,
                    color: quote.isInvoiced || isFree
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    quote.isInvoiced
                        ? 'Ya facturada'
                        : isFree
                            ? 'Facturar / Boleta (Pro)'
                            : 'Facturar / Boleta',
                    style: TextStyle(
                      color: quote.isInvoiced || isFree
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text('Eliminar', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(BuildContext context, QuoteStatus status) {
    final cs = Theme.of(context).colorScheme;
    switch (status) {
      case QuoteStatus.draft:
        return cs.onSurfaceVariant;
      case QuoteStatus.sent:
        return cs.primary;
      case QuoteStatus.accepted:
        return cs.primary;
      case QuoteStatus.rejected:
        return cs.error;
      case QuoteStatus.expired:
        return cs.tertiary;
    }
  }

  String _statusLabel(QuoteStatus status) {
    switch (status) {
      case QuoteStatus.draft:
        return 'Borrador';
      case QuoteStatus.sent:
        return 'Enviada';
      case QuoteStatus.accepted:
        return 'Aceptada';
      case QuoteStatus.rejected:
        return 'Rechazada';
      case QuoteStatus.expired:
        return 'Vencida';
    }
  }
}
