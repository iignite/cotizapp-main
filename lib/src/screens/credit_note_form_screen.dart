import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/quote_item.dart';
import 'package:cotizapp/src/services/billing_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Formulario para emitir una Nota de Crédito Electrónica (DTE 61).
///
/// Permite crear una NC total (todos los items del documento original)
/// o parcial (subset de items con cantidades y precios editables).
class CreditNoteFormScreen extends StatefulWidget {
  final BillingDocument originalDocument;

  const CreditNoteFormScreen({super.key, required this.originalDocument});

  @override
  State<CreditNoteFormScreen> createState() => _CreditNoteFormScreenState();
}

class _CreditNoteFormScreenState extends State<CreditNoteFormScreen> {
  final _billingService = BillingService();
  final _reasonController = TextEditingController();
  final _currencyFormatter = NumberFormat.currency(symbol: '\$', decimalDigits: 0, locale: 'es_CL');

  /// Items incluidos en la NC (se parte con copia de todos los items).
  late List<_CreditNoteItemEntry> _items;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _items = widget.originalDocument.items.map((item) {
      return _CreditNoteItemEntry(
        item: QuoteItem(
          productId: item.productId,
          description: item.description,
          unitOfMeasure: item.unitOfMeasure,
          quantity: item.quantity,
          unitPrice: item.unitPrice,
          discountPercent: item.discountPercent,
        ),
        included: true,
      );
    }).toList();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  /// Items cuyo checkbox está activado.
  List<QuoteItem> get _includedItems =>
      _items.where((e) => e.included).map((e) => e.item).toList();

  /// Neto de la NC.
  double get _netAmount {
    return _includedItems.fold(0.0, (sum, item) {
      final lineTotal = item.quantity * item.unitPrice;
      return sum + lineTotal * (1 - item.discountPercent / 100);
    });
  }

  double get _ivaAmount => _netAmount * 0.19;
  double get _totalAmount => _netAmount + _ivaAmount;

  Future<void> _emitirNotaDeCredito() async {
    if (_includedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe incluir al menos un ítem')),
      );
      return;
    }

    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe indicar un motivo')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await _billingService.createCreditNote(
        originalDocument: widget.originalDocument,
        items: _includedItems,
        reason: _reasonController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nota de Crédito emitida exitosamente')),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toggleAll() {
    final allIncluded = _items.every((e) => e.included);
    setState(() {
      for (final entry in _items) {
        entry.included = !allIncluded;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.originalDocument;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Emitir Nota de Crédito', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ModernBackground(
        child: _saving
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildOriginalDocCard(context, doc),
                  const SizedBox(height: 16),
                  _buildItemsSection(context),
                  const SizedBox(height: 16),
                  _buildReasonField(context),
                  const SizedBox(height: 16),
                  _buildTotalsCard(context),
                  const SizedBox(height: 24),
                  _buildEmitButton(context),
                ],
              ),
      ),
    );
  }

  Widget _buildOriginalDocCard(BuildContext context, BillingDocument doc) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(BootstrapIcons.file_earmark_text, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text('Documento Original', style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
              ],
            ),
            const SizedBox(height: 8),
            Text('${doc.typeName} N°${doc.folio}'),
            Text('Fecha: ${DateFormat('dd/MM/yyyy').format(doc.date)}'),
            Text('Cliente: ${doc.receiver.name}'),
            Text('Monto original: ${_currencyFormatter.format(doc.totalAmount)}'),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsSection(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final includedCount = _items.where((e) => e.included).length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(BootstrapIcons.list_check, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text('Ítems ($includedCount/${_items.length})',
                    style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary)),
                const Spacer(),
                TextButton.icon(
                  icon: Icon(
                    _items.every((e) => e.included)
                        ? BootstrapIcons.toggle_off
                        : BootstrapIcons.toggle_on,
                    size: 18,
                  ),
                  label: Text(_items.every((e) => e.included) ? 'Quitar todo' : 'Incluir todo'),
                  onPressed: _toggleAll,
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._items.asMap().entries.map((entry) {
              final index = entry.key;
              final ncItem = entry.value;
              return _buildItemRow(context, index, ncItem);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildItemRow(BuildContext context, int index, _CreditNoteItemEntry ncItem) {
    final cs = Theme.of(context).colorScheme;
    final item = ncItem.item;
    final lineTotal = item.quantity * item.unitPrice * (1 - item.discountPercent / 100);

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.3))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: ncItem.included,
                onChanged: (v) => setState(() => ncItem.included = v ?? false),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              Expanded(
                child: Text(
                  item.description,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    decoration: ncItem.included ? null : TextDecoration.lineThrough,
                    color: ncItem.included ? null : cs.outlineVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (ncItem.included) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                SizedBox(
                  width: 70,
                  child: TextFormField(
                    initialValue: item.quantity.toString(),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Cant.',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    onChanged: (v) {
                      final qty = int.tryParse(v);
                      if (qty != null && qty > 0) {
                        setState(() => ncItem.item = item.copyWith(quantity: qty));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 110,
                  child: TextFormField(
                    initialValue: item.unitPrice.toStringAsFixed(0),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Precio',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    onChanged: (v) {
                      final price = double.tryParse(v);
                      if (price != null && price >= 0) {
                        setState(() => ncItem.item = item.copyWith(unitPrice: price));
                      }
                    },
                  ),
                ),
                const Spacer(),
                Text(
                  _currencyFormatter.format(lineTotal),
                  style: TextStyle(fontWeight: FontWeight.w600, color: cs.primary),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReasonField(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: TextFormField(
          controller: _reasonController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Motivo de la Nota de Crédito *',
            hintText: 'Ej: Corrección de precios, servicio no prestado, etc.',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    );
  }

  Widget _buildTotalsCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _totalRow('Neto', _netAmount, context),
            _totalRow('IVA 19%', _ivaAmount, context),
            Divider(color: cs.primary),
            _totalRow('Total NC', _totalAmount, context, isBold: true),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, double value, BuildContext context, {bool isBold = false}) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            _currencyFormatter.format(value),
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: isBold ? 16 : 14,
              color: cs.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmitButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        onPressed: _saving ? null : _emitirNotaDeCredito,
        icon: const Icon(BootstrapIcons.file_earmark_diff),
        label: const Text('Emitir Nota de Crédito', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// Entrada editable para un ítem en el formulario de Nota de Crédito.
class _CreditNoteItemEntry {
  QuoteItem item;
  bool included;

  _CreditNoteItemEntry({required this.item, required this.included});
}
