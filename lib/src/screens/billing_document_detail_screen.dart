import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/payment.dart';
import 'package:cotizapp/src/services/billing_pdf_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// Pantalla de detalle de un documento de facturación.
///
/// Muestra información completa del documento, historial de pagos,
/// estado de saldo y acciones disponibles (PDF, pago, anulación).
class BillingDocumentDetailScreen extends StatefulWidget {
  final BillingDocument doc;

  const BillingDocumentDetailScreen({super.key, required this.doc});

  @override
  State<BillingDocumentDetailScreen> createState() => _BillingDocumentDetailScreenState();
}

class _BillingDocumentDetailScreenState extends State<BillingDocumentDetailScreen> {
  final _dbService = SupabaseDatabaseService();
  final _pdfService = BillingPdfService();

  List<Payment> _payments = [];
  double _totalPaid = 0;
  bool _loading = true;
  List<CreditNote> _creditNotes = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dbService.getPayments(widget.doc.id!),
        _dbService.getTotalPaid(widget.doc.id!),
        _dbService.getCreditNotesForDocument(widget.doc.id!),
      ]);

      if (mounted) {
        setState(() {
          _payments = results[0] as List<Payment>;
          _totalPaid = results[1] as double;
          _creditNotes = results[2] as List<CreditNote>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pending = widget.doc.totalAmount - _totalPaid;
    final isPaid = pending <= 0 && _payments.isNotEmpty;
    final progressPercent = widget.doc.totalAmount > 0 ? (_totalPaid / widget.doc.totalAmount).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          '${widget.doc.typeName} N°${widget.doc.folio}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(BootstrapIcons.file_earmark_pdf),
            onPressed: _viewPdf,
            tooltip: 'Ver PDF',
          ),
          PopupMenuButton<String>(
            icon: const Icon(BootstrapIcons.three_dots_vertical),
            onSelected: (value) {
              if (value == 'payment') {
                _goToPayment();
              } else if (value == 'credit_note') {
                _goToCreditNoteForm();
              }
            },
            itemBuilder: (context) => [
              if (!isPaid)
                const PopupMenuItem(value: 'payment', child: Text('Registrar Pago')),
              const PopupMenuItem(
                value: 'credit_note',
                child: Text('Emitir Nota de Crédito'),
              ),
            ],
          ),
        ],
      ),
      body: ModernBackground(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.only(bottom: 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Resumen del documento
                      _buildSummaryCard(context, cs, isPaid, pending, progressPercent),

                      const SizedBox(height: 20),

                      // Barra de progreso de pago
                      _buildPaymentProgress(context, cs, isPaid, progressPercent, pending),

                      const SizedBox(height: 24),

                      // Historial de pagos
                      _buildPaymentHistory(context, cs),

                      if (_creditNotes.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildCreditNotesSection(context, cs),
                      ],
                    ],
                  ),
                ),
              ),
      ),
      floatingActionButton: !isPaid
          ? FloatingActionButton.extended(
              onPressed: _goToPayment,
              icon: const Icon(BootstrapIcons.cash_stack),
              label: const Text('Registrar Pago'),
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
            ).animate().scale(delay: 300.ms, curve: Curves.easeOutBack)
          : null,
    );
  }

  Widget _buildSummaryCard(BuildContext context, ColorScheme cs, bool isPaid, double pending, double progressPercent) {
    final dateFormat = DateFormat.yMMMMd('es_CL');
    final currencyFormat = NumberFormat('#,##0', 'es_CL');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: cs.primary.withValues(alpha: 0.12),
                foregroundColor: cs.primary,
                child: Icon(
                  widget.doc.type == BillingDocumentType.invoice
                      ? BootstrapIcons.file_earmark_text
                      : BootstrapIcons.receipt_cutoff,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.doc.typeName} N°${widget.doc.folio}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: cs.onSurface,
                          ),
                    ),
                    Text(
                      dateFormat.format(widget.doc.date),
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (isPaid)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'PAGADA',
                    style: TextStyle(color: cs.primary, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const Divider(height: 32),
          _infoRow('Cliente', widget.doc.receiver.name, BootstrapIcons.person, cs),
          if (widget.doc.receiver.rut != null && widget.doc.receiver.rut!.isNotEmpty)
            _infoRow('RUT', _formatRut(widget.doc.receiver.rut!), BootstrapIcons.hash, cs),
          if (widget.doc.workName != null && widget.doc.workName!.isNotEmpty)
            _infoRow('Obra', widget.doc.workName!, BootstrapIcons.building, cs),
          _infoRow('Condición', widget.doc.paymentConditionLabel, BootstrapIcons.calendar_event, cs),
          if (widget.doc.paymentDays > 0)
            _infoRow('Vencimiento', dateFormat.format(widget.doc.dueDate), BootstrapIcons.calendar_x, cs),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600)),
              Text(
                '\$ ${currencyFormat.format(widget.doc.totalAmount)}',
                style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ],
          ),
          if (_payments.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pagado', style: TextStyle(color: cs.onSurfaceVariant)),
                Text(
                  '\$ ${currencyFormat.format(_totalPaid)}',
                  style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Pendiente', style: TextStyle(color: cs.onSurfaceVariant)),
                Text(
                  '\$ ${currencyFormat.format(pending.clamp(0, double.infinity))}',
                  style: TextStyle(
                    color: pending > 0 ? cs.tertiary : cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildPaymentProgress(BuildContext context, ColorScheme cs, bool isPaid, double progressPercent, double pending) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progreso de Pago',
                style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700, fontSize: 14),
              ),
              Text(
                '${(progressPercent * 100).toInt()}%',
                style: TextStyle(
                  color: isPaid ? cs.primary : cs.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressPercent,
              minHeight: 10,
              backgroundColor: cs.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(isPaid ? cs.primary : cs.tertiary),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isPaid
                ? 'Documento pagado en su totalidad'
                : 'Saldo pendiente: \$ ${NumberFormat('#,##0', 'es_CL').format(pending.clamp(0, double.infinity))}',
            style: TextStyle(
              color: cs.onSurfaceVariant,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1);
  }

  Widget _buildPaymentHistory(BuildContext context, ColorScheme cs) {
    final currencyFormat = NumberFormat('#,##0', 'es_CL');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Historial de Pagos (${_payments.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
            ),
            if (_payments.isNotEmpty)
              TextButton.icon(
                onPressed: _loadData,
                icon: const Icon(BootstrapIcons.arrow_clockwise, size: 16),
                label: const Text('Actualizar'),
                style: TextButton.styleFrom(foregroundColor: cs.primary),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_payments.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
            ),
            child: Column(
              children: [
                Icon(BootstrapIcons.cash, size: 40, color: cs.onSurfaceVariant.withValues(alpha: 0.5)),
                const SizedBox(height: 12),
                Text(
                  'Sin pagos registrados',
                  style: TextStyle(color: cs.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Los pagos aparecerán aquí cuando se registren',
                  style: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: 0.7), fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ).animate().fadeIn(delay: 200.ms)
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _payments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final payment = _payments[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: cs.primary.withValues(alpha: 0.1),
                      foregroundColor: cs.primary,
                      child: const Icon(BootstrapIcons.cash_stack, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            payment.method,
                            style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          Text(
                            dateFormat.format(payment.date),
                            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11),
                          ),
                          if (payment.reference != null && payment.reference!.isNotEmpty)
                            Text(
                              'Ref: ${payment.reference}',
                              style: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: 0.7), fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '\$ ${currencyFormat.format(payment.amount)}',
                      style: TextStyle(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: (100 * index).ms).slideX(begin: 0.05);
            },
          ),
      ],
    );
  }

  Widget _infoRow(String label, String value, IconData icon, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Text('$label: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _formatRut(String rut) {
    if (rut.isEmpty) return '';
    final clean = rut.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();
    if (clean.length < 2) return clean;
    final dv = clean.substring(clean.length - 1);
    final body = clean.substring(0, clean.length - 1);
    final formattedBody = body.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.');
    return '$formattedBody-$dv';
  }

  Future<void> _viewPdf() async {
    try {
      final bytes = await _pdfService.generateBillingPdf(widget.doc);
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => bytes,
        name: '${widget.doc.typeName.replaceAll(' ', '_')}_${widget.doc.folio}.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar PDF: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  void _goToPayment() {
    context.push('/payment/new', extra: widget.doc);
  }

  void _goToCreditNoteForm() {
    context.push('/credit-notes/create', extra: widget.doc).then((_) {
      _loadData();
    });
  }

  Widget _buildCreditNotesSection(BuildContext context, ColorScheme cs) {
    final currencyFormat = NumberFormat('#,##0', 'es_CL');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(BootstrapIcons.file_earmark_diff, size: 18, color: cs.tertiary),
              const SizedBox(width: 8),
              Text(
                'Notas de Crédito Asociadas (${_creditNotes.length})',
                style: TextStyle(color: cs.onSurface, fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._creditNotes.map((nc) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => context.push('/credit-notes/${nc.id}'),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: cs.tertiary.withValues(alpha: 0.1),
                          child: Icon(BootstrapIcons.file_earmark_diff, size: 16, color: cs.tertiary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('NC N°${nc.folio}',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(dateFormat.format(nc.date),
                                  style: TextStyle(fontSize: 12, color: cs.outlineVariant)),
                              Text('Motivo: ${nc.cancelReason}',
                                  style: TextStyle(fontSize: 11, color: cs.outlineVariant),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        Text(
                          '\$ ${currencyFormat.format(nc.totalAmount)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: cs.tertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1);
  }
}
