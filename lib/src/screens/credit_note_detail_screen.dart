import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/services/billing_pdf_service.dart';
import 'package:cotizapp/src/services/billing_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

/// Pantalla de detalle de una Nota de Crédito Electrónica (DTE 61).
class CreditNoteDetailScreen extends StatefulWidget {
  final CreditNote creditNote;

  const CreditNoteDetailScreen({super.key, required this.creditNote});

  @override
  State<CreditNoteDetailScreen> createState() => _CreditNoteDetailScreenState();
}

class _CreditNoteDetailScreenState extends State<CreditNoteDetailScreen> {
  final _billingService = BillingService();
  final _pdfService = BillingPdfService();
  BillingDocument? _originalDoc;

  @override
  void initState() {
    super.initState();
    _loadOriginalDocument();
  }

  Future<void> _loadOriginalDocument() async {
    try {
      final doc = await _billingService.getDocumentById(widget.creditNote.originalDocumentId);
      if (mounted) {
        setState(() {
          _originalDoc = doc;
        });
      }
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  Future<void> _viewPdf() async {
    if (_originalDoc == null) return;

    try {
      final pdfData = await _pdfService.generateCreditNotePdf(widget.creditNote, _originalDoc!);
      if (!mounted) return;

      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Nota de Crédito - PDF'),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: PdfPreview(
              build: (format) => pdfData,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            ),
            FilledButton.icon(
              icon: const Icon(BootstrapIcons.printer),
              label: const Text('Imprimir'),
              onPressed: () async {
                await Printing.layoutPdf(
                  onLayout: (format) async => pdfData,
                );
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al generar PDF: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nc = widget.creditNote;
    final currencyFormatter = NumberFormat.currency(symbol: '\$', decimalDigits: 0, locale: 'es_CL');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Nota de Crédito N°${nc.folio}', style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (_originalDoc != null)
            IconButton(
              icon: const Icon(BootstrapIcons.file_earmark_pdf),
              onPressed: _viewPdf,
              tooltip: 'Ver PDF',
            ),
        ],
      ),
      body: ModernBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildHeaderCard(context, nc, dateFormat, currencyFormatter),
            const SizedBox(height: 12),
            _buildOriginalDocCard(context, nc, dateFormat, currencyFormatter),
            const SizedBox(height: 12),
            _buildItemsCard(context, nc, currencyFormatter),
            const SizedBox(height: 12),
            _buildTotalsCard(context, nc, currencyFormatter),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, CreditNote nc, DateFormat dateFormat, NumberFormat currencyFormatter) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(BootstrapIcons.file_earmark_diff, size: 28, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NOTA DE CRÉDITO ELECTRÓNICA',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: cs.primary)),
                      Text('SII: 61 — N°${nc.folio}',
                          style: TextStyle(color: cs.outlineVariant, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _infoRow('Fecha de emisión', dateFormat.format(nc.date)),
            _infoRow('Razón Social', nc.emitter.name),
            _infoRow('RUT Emisor', nc.emitter.rut),
            _infoRow('Receptor', nc.receiver.name),
            _infoRow('RUT Receptor', nc.receiver.rut ?? '—'),
            _infoRow('Motivo', nc.cancelReason),
          ],
        ),
      ),
    );
  }

  Widget _buildOriginalDocCard(BuildContext context, CreditNote nc, DateFormat dateFormat, NumberFormat currencyFormatter) {
    final originalType = nc.originalDocumentType == 'invoice' ? 'FACTURA ELECTRÓNICA' : 'BOLETA ELECTRÓNICA';
    final originalFolio = nc.originalFolio;

    return Card(
      color: Colors.amber.shade50,
      child: InkWell(
        onTap: () {
          context.push('/billing/${nc.originalDocumentId}');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(BootstrapIcons.link_45deg, size: 20, color: Colors.amber.shade800),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DOCUMENTO DE REFERENCIA',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.amber.shade900)),
                    const SizedBox(height: 4),
                    if (originalFolio != null)
                      Text('$originalType N°$originalFolio',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(dateFormat.format(nc.date),
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                    Text('Monto original: ${currencyFormatter.format(nc.netAmount + nc.ivaAmount)}',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                  ],
                ),
              ),
              Icon(BootstrapIcons.chevron_right, size: 18, color: Colors.grey.shade500),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildItemsCard(BuildContext context, CreditNote nc, NumberFormat currencyFormatter) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ítems Corregidos',
                style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
            const SizedBox(height: 8),
            ...nc.items.map((item) {
              final lineTotal = item.quantity * item.unitPrice * (1 - item.discountPercent / 100);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text('${item.quantity}',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: cs.primary)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.description, style: const TextStyle(fontWeight: FontWeight.w500)),
                          Text(item.unitOfMeasure,
                              style: TextStyle(fontSize: 12, color: cs.outlineVariant)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(currencyFormatter.format(item.unitPrice),
                            style: const TextStyle(fontSize: 12)),
                        Text(currencyFormatter.format(lineTotal),
                            style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
                      ],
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

  Widget _buildTotalsCard(BuildContext context, CreditNote nc, NumberFormat currencyFormatter) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer.withValues(alpha: 0.2),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _totalRow('Neto', nc.netAmount, currencyFormatter, cs),
            const SizedBox(height: 4),
            _totalRow('IVA 19%', nc.ivaAmount, currencyFormatter, cs),
            const Divider(),
            _totalRow('TOTAL NOTA DE CRÉDITO', nc.totalAmount, currencyFormatter, cs, isBold: true),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, double value, NumberFormat formatter, ColorScheme cs, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        Text(
          formatter.format(value),
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 16 : 14,
            color: cs.primary,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.grey.shade700)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
