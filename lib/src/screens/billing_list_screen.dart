import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/services/billing_pdf_service.dart';
import 'package:cotizapp/src/services/billing_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/app_empty_state.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Pantalla que muestra el historial de documentos tributarios emitidos.
///
/// Permite filtrar por tipo (Factura/Boleta), buscar por folio o cliente,
/// ver el PDF, registrar pagos y anular documentos mediante notas de crédito.
class BillingListScreen extends StatefulWidget {
  const BillingListScreen({super.key});

  @override
  State<BillingListScreen> createState() => _BillingListScreenState();
}

class _BillingListScreenState extends State<BillingListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final BillingService _billingService = BillingService();
  final BillingPdfService _pdfService = BillingPdfService();

  String _searchQuery = '';
  BillingDocumentType? _filterType;
  bool _showCreditNotes = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ModernBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Documentos Tributarios',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Historial de facturas, boletas y notas de crédito emitidas.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Buscar por folio o cliente...',
                      prefixIcon: const Icon(BootstrapIcons.search, size: 20),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 12),
                _FilterChip(
                  label: 'Facturas',
                  icon: BootstrapIcons.file_earmark_text,
                  selected: _filterType == BillingDocumentType.invoice && !_showCreditNotes,
                  onTap: () => setState(() {
                    _showCreditNotes = false;
                    _filterType = _filterType == BillingDocumentType.invoice ? null : BillingDocumentType.invoice;
                  }),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Boletas',
                  icon: BootstrapIcons.receipt_cutoff,
                  selected: _filterType == BillingDocumentType.receipt && !_showCreditNotes,
                  onTap: () => setState(() {
                    _showCreditNotes = false;
                    _filterType = _filterType == BillingDocumentType.receipt ? null : BillingDocumentType.receipt;
                  }),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'N. Crédito',
                  icon: BootstrapIcons.file_earmark_diff,
                  selected: _showCreditNotes,
                  onTap: () => setState(() {
                    _showCreditNotes = !_showCreditNotes;
                    _filterType = null;
                  }),
                ),
              ],
            ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
            const SizedBox(height: 20),
            Expanded(
              child: _showCreditNotes ? _buildCreditNotesList() : _buildBillingDocsList(),
            ),
          ],
        ),
      ),
    );
  }

  void _goToPayment(BillingDocument doc) {
    context.push('/payment/new', extra: doc);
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

  Future<void> _viewDocumentPdf(BillingDocument doc) async {
    try {
      final bytes = await _pdfService.generateBillingPdf(doc);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => bytes,
        name: '${doc.typeName.replaceAll(' ', '_')}_${doc.folio}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar PDF: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  Widget _buildBillingDocsList() {
    return FutureBuilder<List<BillingDocument>>(
      future: _billingService.getDocuments(type: _filterType),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonLoader();
        }
        if (snapshot.hasError) {
          return AppEmptyState(
            icon: BootstrapIcons.exclamation_triangle,
            title: 'Error al cargar documentos',
            subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
          );
        }

        var docs = snapshot.data ?? [];

        if (_searchQuery.isNotEmpty) {
          docs = docs.where((doc) {
            final folio = doc.folio.toString();
            final client = doc.receiver.name.toLowerCase();
            return folio.contains(_searchQuery) || client.contains(_searchQuery);
          }).toList();
        }

        if (docs.isEmpty) {
          return AppEmptyState(
            icon: _searchQuery.isNotEmpty || _filterType != null
                ? BootstrapIcons.search
                : BootstrapIcons.file_earmark_x,
            title: _searchQuery.isNotEmpty || _filterType != null
                ? 'Sin resultados'
                : 'No hay documentos',
            subtitle: _searchQuery.isNotEmpty || _filterType != null
                ? 'Ajusta los filtros para ver más resultados.'
                : 'Las facturas y boletas emitidas aparecerán aquí.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView.separated(
            padding: const EdgeInsets.only(top: 4, bottom: 96),
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            itemBuilder: (context, index) {
              final doc = docs[index];
              return _DocumentTile(
                doc: doc,
                currencyFormatter: NumberFormat.currency(symbol: '\$', decimalDigits: 0, locale: 'es_CL'),
                dateFormat: DateFormat.yMMMMd('es_CL'),
                onViewPdf: () => _viewDocumentPdf(doc),
                onRegisterPayment: () => _goToPayment(doc),
                onCreditNote: () => _goToCreditNoteForm(doc),
              ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
            },
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemCount: docs.length,
          ),
        );
      },
    );
  }

  Widget _buildCreditNotesList() {
    return FutureBuilder<List<CreditNote>>(
      future: _billingService.getCreditNotes(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonLoader();
        }
        if (snapshot.hasError) {
          return AppEmptyState(
            icon: BootstrapIcons.exclamation_triangle,
            title: 'Error al cargar notas de crédito',
            subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
          );
        }

        var creditNotes = snapshot.data ?? [];

        if (_searchQuery.isNotEmpty) {
          creditNotes = creditNotes.where((cn) {
            final folio = cn.folio.toString();
            final client = cn.receiver.name.toLowerCase();
            final reason = cn.cancelReason.toLowerCase();
            return folio.contains(_searchQuery) || client.contains(_searchQuery) || reason.contains(_searchQuery);
          }).toList();
        }

        if (creditNotes.isEmpty) {
          return AppEmptyState(
            icon: _searchQuery.isNotEmpty ? BootstrapIcons.search : BootstrapIcons.file_earmark_diff,
            title: _searchQuery.isNotEmpty ? 'Sin resultados' : 'Sin notas de crédito',
            subtitle: _searchQuery.isNotEmpty
                ? 'Ajusta los filtros para ver más resultados.'
                : 'Las notas de crédito emitidas aparecerán aquí.',
          );
        }

        final dateFormat = DateFormat.yMMMMd('es_CL');

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView.separated(
            padding: const EdgeInsets.only(top: 4, bottom: 96),
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            itemBuilder: (context, index) {
              final cn = creditNotes[index];
              final originalType = cn.originalDocumentType == 'invoice' ? 'Factura' : 'Boleta';
              return Card(
                child: ListTile(
                  onTap: () => context.push('/credit-notes/${cn.id}'),
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                    foregroundColor: Theme.of(context).colorScheme.tertiary,
                    child: const Icon(BootstrapIcons.file_earmark_diff),
                  ),
                  title: Text('Nota de Crédito N°${cn.folio}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ref: $originalType N°${cn.originalFolio ?? "—"} — ${cn.receiver.name}',
                          style: const TextStyle(fontSize: 12)),
                      Text('${dateFormat.format(cn.date)} — ${cn.cancelReason}',
                          style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outlineVariant),
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: const Icon(BootstrapIcons.three_dots_vertical, size: 20),
                    onSelected: (value) {
                      if (value == 'pdf') {
                        _viewCreditNotePdf(cn);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'pdf', child: Text('Ver PDF')),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.05);
            },
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemCount: creditNotes.length,
          ),
        );
      },
    );
  }

  void _goToCreditNoteForm(BillingDocument doc) {
    context.push('/credit-notes/create', extra: doc).then((_) {
      setState(() {});
    });
  }

  Future<void> _viewCreditNotePdf(CreditNote creditNote) async {
    try {
      final originalDoc = await _billingService.getDocumentById(creditNote.originalDocumentId);
      if (originalDoc == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Documento original no encontrado')),
          );
        }
        return;
      }

      final bytes = await _pdfService.generateCreditNotePdf(creditNote, originalDoc);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => bytes,
        name: 'Nota_Credito_${creditNote.folio}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar PDF: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }
}

/// Chip de filtro para tipo de documento.
class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: selected ? cs.primary : cs.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? cs.primary : cs.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: selected ? cs.onPrimary : cs.onSurface),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? cs.onPrimary : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Widget que representa un documento tributario en la lista.
class _DocumentTile extends StatefulWidget {
  final BillingDocument doc;
  final NumberFormat currencyFormatter;
  final DateFormat dateFormat;
  final VoidCallback onViewPdf;
  final VoidCallback? onRegisterPayment;
  final VoidCallback? onCreditNote;

  const _DocumentTile({
    required this.doc,
    required this.currencyFormatter,
    required this.dateFormat,
    required this.onViewPdf,
    this.onRegisterPayment,
    this.onCreditNote,
  });

  @override
  State<_DocumentTile> createState() => _DocumentTileState();
}

class _DocumentTileState extends State<_DocumentTile> {
  double _totalPaid = 0;
  bool _loadedPaid = false;

  @override
  void initState() {
    super.initState();
    _loadPaymentStatus();
  }

  Future<void> _loadPaymentStatus() async {
    if (widget.doc.id == null) return;
    final dbService = SupabaseDatabaseService();
    final total = await dbService.getTotalPaid(widget.doc.id!);
    if (mounted) {
      setState(() {
        _totalPaid = total;
        _loadedPaid = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final pending = doc.totalAmount - _totalPaid;
    final isPaid = _loadedPaid && pending <= 0;

    return Card(
      child: ListTile(
        onTap: () => context.push('/billing/${widget.doc.id}', extra: widget.doc),
        leading: CircleAvatar(
          backgroundColor: isPaid
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
              : Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          foregroundColor: Theme.of(context).colorScheme.primary,
          child: Icon(
            doc.type == BillingDocumentType.invoice
                ? BootstrapIcons.file_earmark_text
                : BootstrapIcons.receipt_cutoff,
          ),
        ),
        title: Text(
          '${doc.typeName} N°${doc.folio}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              doc.receiver.name,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            if (doc.workName != null && doc.workName!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  Icon(BootstrapIcons.building, size: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    doc.workName!,
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  widget.dateFormat.format(doc.date),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    doc.paymentConditionLabel,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.tertiary,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '\$ ${widget.currencyFormatter.format(doc.totalAmount)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (_loadedPaid && _totalPaid > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                          : Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isPaid ? 'PAGADA' : 'Parcial',
                      style: TextStyle(
                        color: isPaid ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.tertiary,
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
          onSelected: (value) {
            switch (value) {
              case 'pdf':
                widget.onViewPdf();
                break;
              case 'payment':
                widget.onRegisterPayment?.call();
                break;
              case 'credit_note':
                widget.onCreditNote?.call();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: 'pdf', child: Text('Ver PDF')),
            if (widget.onRegisterPayment != null)
              const PopupMenuItem(value: 'payment', child: Text('Registrar Pago')),
            if (widget.onCreditNote != null)
              const PopupMenuItem(value: 'credit_note', child: Text('Emitir Nota de Crédito')),
          ],
        ),
      ),
    );
  }
}
