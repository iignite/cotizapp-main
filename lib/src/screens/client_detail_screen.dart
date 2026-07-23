import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/models/work.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Pantalla de detalle del cliente con datos vinculados.
///
/// Muestra información completa del cliente, obras asociadas,
/// cotizaciones recientes y facturas/boletas emitidas.
class ClientDetailScreen extends StatefulWidget {
  final String clientId;

  const ClientDetailScreen({super.key, required this.clientId});

  @override
  State<ClientDetailScreen> createState() => _ClientDetailScreenState();
}

class _ClientDetailScreenState extends State<ClientDetailScreen> {
  final _dbService = SupabaseDatabaseService();

  Client? _client;
  List<Work> _works = [];
  List<Quote> _quotes = [];
  List<BillingDocument> _billingDocs = [];
  List<CreditNote> _creditNotes = [];
  double _totalBilled = 0;
  double _totalPaid = 0;
  double _totalCreditNotes = 0;
  bool _loading = true;
  String? _error;

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Cargar cliente (crítico)
      final client = await _dbService.getClientById(widget.clientId);
      if (client == null) {
        if (mounted) {
          setState(() {
            _error = 'Cliente no encontrado';
            _loading = false;
          });
        }
        return;
      }

      // Cargar datos vinculados (no críticos - fallan silenciosamente)
      List<Work> works = [];
      try {
        works = await _dbService.getClientWorks(widget.clientId);
      } catch (e) {
        debugPrint('Error cargando obras: $e');
      }

      List<Quote> quotes = [];
      try {
        quotes = await _dbService.getClientQuotes(widget.clientId);
      } catch (e) {
        debugPrint('Error cargando cotizaciones: $e');
      }

      List<BillingDocument> billingDocs = [];
      try {
        billingDocs = await _dbService.getClientBillingDocuments(widget.clientId);
      } catch (e) {
        debugPrint('Error cargando facturación: $e');
      }

      List<CreditNote> creditNotes = [];
      try {
        creditNotes = await _dbService.getClientCreditNotes(widget.clientId);
      } catch (e) {
        debugPrint('Error cargando notas de crédito: $e');
      }

      double totalBilled = 0;
      double totalPaid = 0;
      double totalCreditNotes = 0;
      try {
        totalBilled = await _dbService.getClientTotalBilled(widget.clientId);
        totalPaid = await _dbService.getClientTotalPaid(widget.clientId);
        totalCreditNotes = await _dbService.getClientTotalCreditNotes(widget.clientId);
      } catch (e) {
        debugPrint('Error calculando totales del cliente: $e');
      }

      if (mounted) {
        setState(() {
          _client = client;
          _works = works;
          _quotes = quotes;
          _billingDocs = billingDocs;
          _creditNotes = creditNotes;
          _totalBilled = totalBilled;
          _totalPaid = totalPaid;
          _totalCreditNotes = totalCreditNotes;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error crítico cargando detalle de cliente: $e');
      if (mounted) {
        setState(() {
          _error = 'Error al cargar datos del cliente';
          _loading = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    debugPrint('ClientDetailScreen: clientId = ${widget.clientId}');
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currencyFormatter = NumberFormat.currency(locale: 'es_CL', symbol: '\$', decimalDigits: 0, customPattern: '\$#,##0');
    final dateFormat = DateFormat.yMMMMd('es_CL');

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        title: const Text('Detalle del Cliente'),
        actions: [
          if (_client != null)
            IconButton(
              icon: const Icon(BootstrapIcons.pencil),
              tooltip: 'Editar',
              onPressed: () => context.push('/clients/${_client!.id}', extra: _client),
            ),
        ],
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(BootstrapIcons.exclamation_triangle, size: 48, color: cs.error),
                          const SizedBox(height: 16),
                          Text(
                            'Error al cargar',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(color: cs.onSurfaceVariant),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: _loadData,
                            icon: const Icon(BootstrapIcons.arrow_clockwise),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                onRefresh: _loadData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                  padding: const EdgeInsets.only(bottom: 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_client != null) ...[
                        // Datos del cliente
                        Container(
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
                                    child: const Icon(BootstrapIcons.person_fill, size: 28),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _client!.name,
                                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                  color: cs.onSurface,
                                                ),
                                          ),
                                           if (_client!.rut != null && _client!.rut!.isNotEmpty)
                                             Text('RUT: ${_formatRut(_client!.rut!)}',
                                                 style: TextStyle(color: cs.onSurfaceVariant)),
                                        ],
                                      ),
                                  ),
                                ],
                              ),
                              if (_client!.address.isNotEmpty) ...[
                                const Divider(height: 24),
                                _infoRow('Dirección', _client!.address, BootstrapIcons.geo_alt, cs),
                              ],
                              if (_client!.phone.isNotEmpty)
                                _infoRow('Teléfono', _client!.phone, BootstrapIcons.telephone, cs),
                              if (_client!.email != null && _client!.email!.isNotEmpty)
                                _infoRow('Email', _client!.email!, BootstrapIcons.envelope, cs),
                            ],
                          ),
                        ).animate().fadeIn().slideY(begin: 0.1),

                        const SizedBox(height: 24),

                        // Obras vinculadas
                        _SectionCard(
                          title: 'Obras Vinculadas (${_works.length})',
                          icon: BootstrapIcons.building,
                          isEmpty: _works.isEmpty,
                          emptyMessage: 'Sin obras vinculadas',
                          emptyAction: 'Nueva Obra',
                          onEmptyAction: () => context.push('/works/new'),
                          children: _works.map((work) => Card(
                                child: ListTile(
                                  onTap: () => context.push('/works/${work.id}', extra: work),
                                  leading: CircleAvatar(
                                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                                    foregroundColor: cs.primary,
                                    child: const Icon(BootstrapIcons.building, size: 18),
                                  ),
                                  title: Text(work.name, style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                  subtitle: work.address != null && work.address!.isNotEmpty
                                      ? Text(work.address!, style: const TextStyle(fontSize: 12))
                                      : null,
                                ),
                              )).toList(),
                        ),

                        const SizedBox(height: 16),

                        // Cotizaciones vinculadas
                        _SectionCard(
                          title: 'Cotizaciones Recientes (${_quotes.length})',
                          icon: BootstrapIcons.file_earmark_text,
                          isEmpty: _quotes.isEmpty,
                          emptyMessage: 'Sin cotizaciones',
                          emptyAction: 'Nueva Cotización',
                          onEmptyAction: () => context.push('/quotes'),
                          children: _quotes.take(5).map((quote) => Card(
                                child: ListTile(
                                  onTap: () => context.push('/quotes/${quote.id}', extra: quote),
                                  leading: CircleAvatar(
                                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                                    foregroundColor: cs.primary,
                                    child: const Icon(BootstrapIcons.file_earmark_text, size: 18),
                                  ),
                                  title: Text('#${quote.folio}', style: const TextStyle(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                  subtitle: Text(dateFormat.format(quote.date), style: const TextStyle(fontSize: 12)),
                                  trailing: Text(
                                    currencyFormatter.format(quote.total),
                                    style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary),
                                  ),
                                ),
                              )).toList(),
                        ),

                        const SizedBox(height: 16),

                        // Facturas vinculadas
                        if (_totalBilled > 0 || _totalPaid > 0 || _totalCreditNotes > 0)
                          _buildTotalsSummary(context, cs, currencyFormatter),

                        _SectionCard(
                          title: 'Facturación (${_billingDocs.length})',
                          icon: BootstrapIcons.receipt,
                          isEmpty: _billingDocs.isEmpty && _creditNotes.isEmpty,
                          emptyMessage: 'Sin documentos de facturación',
                          children: [
                            ..._billingDocs.map((doc) => Card(
                              child: ListTile(
                                onTap: () => context.push('/billing/${doc.id}'),
                                leading: CircleAvatar(
                                  backgroundColor: cs.primary.withValues(alpha: 0.12),
                                  foregroundColor: cs.primary,
                                  child: Icon(
                                    doc.type == BillingDocumentType.invoice
                                        ? BootstrapIcons.file_earmark_text
                                        : BootstrapIcons.receipt_cutoff,
                                    size: 18,
                                  ),
                                ),
                                title: Text(
                                  '${doc.typeName} N°${doc.folio}',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(dateFormat.format(doc.date), style: const TextStyle(fontSize: 12)),
                                trailing: Text(
                                  currencyFormatter.format(doc.totalAmount),
                                  style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary, fontSize: 13),
                                ),
                              ),
                            )),
                            ..._creditNotes.map((nc) => Card(
                              child: ListTile(
                                onTap: () => context.push('/credit-notes/${nc.id}'),
                                leading: CircleAvatar(
                                  backgroundColor: cs.tertiary.withValues(alpha: 0.1),
                                  foregroundColor: cs.tertiary,
                                  child: const Icon(BootstrapIcons.file_earmark_diff, size: 18),
                                ),
                                title: Text(
                                  'Nota de Crédito N°${nc.folio}',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(dateFormat.format(nc.date),
                                    style: const TextStyle(fontSize: 12)),
                                trailing: Text(
                                  '- ${currencyFormatter.format(nc.totalAmount)}',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: cs.tertiary, fontSize: 13),
                                ),
                              ),
                            )),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Text('$label: ', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurface)),
          Expanded(child: Text(value, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant))),
        ],
      ),
    );
  }

  Widget _buildTotalsSummary(BuildContext context, ColorScheme cs, NumberFormat currencyFormatter) {
    final balance = _totalBilled - _totalCreditNotes - _totalPaid;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(BootstrapIcons.calculator, size: 16, color: cs.primary),
              const SizedBox(width: 8),
              Text('Resumen Financiero',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: cs.primary)),
            ],
          ),
          const SizedBox(height: 10),
          _balanceRow('Total Facturado', _totalBilled, currencyFormatter, cs.primary),
          const SizedBox(height: 4),
          _balanceRow('Total Notas de Crédito', _totalCreditNotes, currencyFormatter, cs.tertiary),
          const SizedBox(height: 4),
          _balanceRow('Total Pagado', _totalPaid, currencyFormatter, cs.primary),
          const Divider(height: 16),
          _balanceRow('Saldo Adeudado', balance, currencyFormatter,
              balance > 0 ? cs.tertiary : cs.primary, isBold: true),
        ],
      ),
    );
  }

  Widget _balanceRow(String label, double value, NumberFormat formatter, Color color, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        Text(
          formatter.format(value),
          style: TextStyle(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: color,
          ),
        ),
      ],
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
}

/// Tarjeta de sección con título, icono y lista de hijos.
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isEmpty;
  final String emptyMessage;
  final String? emptyAction;
  final VoidCallback? onEmptyAction;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.isEmpty,
    required this.emptyMessage,
    this.emptyAction,
    this.onEmptyAction,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSurface, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 12),
          if (isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Text(emptyMessage, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
                    if (emptyAction != null) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: onEmptyAction,
                        icon: Icon(BootstrapIcons.plus_circle, size: 16, color: cs.primary),
                        label: Text(emptyAction!, style: TextStyle(color: cs.primary)),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            ...children,
        ],
      ),
    );
  }
}
