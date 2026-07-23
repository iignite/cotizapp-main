import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/payment.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Formulario para registrar un pago contra un documento de facturación.
class PaymentFormScreen extends StatefulWidget {
  final BillingDocument document;

  const PaymentFormScreen({super.key, required this.document});

  @override
  State<PaymentFormScreen> createState() => _PaymentFormScreenState();
}

class _PaymentFormScreenState extends State<PaymentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dbService = SupabaseDatabaseService();

  late final TextEditingController _amountController;
  late final TextEditingController _referenceController;
  late final TextEditingController _notesController;
  late DateTime _selectedDate;
  String _selectedMethod = 'Transferencia';
  bool _isSaving = false;
  double _totalPaid = 0;

  double get _pendingAmount =>
      (widget.document.totalAmount - _totalPaid).clamp(0.0, double.infinity);

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: _pendingAmount.toStringAsFixed(0),
    );
    _referenceController = TextEditingController();
    _notesController = TextEditingController();
    _selectedDate = DateTime.now();
    _loadTotalPaid();
  }

  Future<void> _loadTotalPaid() async {
    if (widget.document.id == null) return;
    final total = await _dbService.getTotalPaid(widget.document.id!);
    if (mounted) setState(() => _totalPaid = total);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _savePayment() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll('.', '')) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ingresa un monto válido.'), backgroundColor: Theme.of(context).colorScheme.error),
      );
      return;
    }

    if (amount > _pendingAmount + 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('El monto supera el saldo pendiente (\$${_pendingAmount.toStringAsFixed(0)}).'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final payment = Payment(
        billingDocumentId: widget.document.id!,
        quoteId: widget.document.quoteId,
        workId: widget.document.workId,
        amount: amount,
        date: _selectedDate,
        method: _selectedMethod,
        reference: _referenceController.text.trim().isEmpty
            ? null
            : _referenceController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );

      await _dbService.addPayment(payment);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Pago registrado correctamente.'), backgroundColor: Theme.of(context).colorScheme.primary),
        );
        context.pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al registrar pago: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final currencyFormatter = NumberFormat('#,##0', 'es_CL');

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.arrow_left),
        ),
        title: const Text('Registrar Pago'),
      ),
      body: ModernBackground(
        constrainWidth: true,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 36),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Resumen del documento
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.document.typeName} N°${widget.document.folio}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.document.receiver.name,
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _docInfoChip('Total', '\$${currencyFormatter.format(widget.document.totalAmount)}', cs),
                          const SizedBox(width: 8),
                          _docInfoChip('Pagado', '\$${currencyFormatter.format(_totalPaid)}', cs),
                          const SizedBox(width: 8),
                          _docInfoChip(
                            'Pendiente',
                            '\$${currencyFormatter.format(_pendingAmount)}',
                            cs,
                            isPending: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  'Detalles del pago',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),

                // Monto
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Monto (\$)',
                    hintText: 'Ej: 50000',
                    prefixIcon: const Icon(BootstrapIcons.cash_stack),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Ingresa el monto del pago';
                    final amount = double.tryParse(v.replaceAll('.', ''));
                    if (amount == null || amount <= 0) return 'Monto inválido';
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Método de pago
                DropdownButtonFormField<String>(
                  initialValue: _selectedMethod,
                  decoration: InputDecoration(
                    labelText: 'Método de pago',
                    prefixIcon: const Icon(BootstrapIcons.credit_card_2_front),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  items: Payment.paymentMethods.map((method) {
                    return DropdownMenuItem(value: method, child: Text(method));
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedMethod = v);
                  },
                ),

                const SizedBox(height: 16),

                // Fecha
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _selectedDate = picked);
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Fecha del pago',
                      prefixIcon: const Icon(BootstrapIcons.calendar_event),
                      filled: true,
                      fillColor: cs.surface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(DateFormat.yMMMMd('es_CL').format(_selectedDate)),
                  ),
                ),

                const SizedBox(height: 16),

                // Referencia
                TextFormField(
                  controller: _referenceController,
                  decoration: InputDecoration(
                    labelText: 'Referencia / Comprobante',
                    hintText: 'Ej: N° transferencia 12345',
                    prefixIcon: const Icon(BootstrapIcons.upc),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 16),

                // Notas
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Notas (opcional)',
                    prefixIcon: const Icon(BootstrapIcons.chat_left_text),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 32),

                // Botón guardar
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _isSaving ? null : _savePayment,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(BootstrapIcons.check_circle),
                    label: Text(
                      _isSaving ? 'Registrando...' : 'Registrar Pago',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _docInfoChip(String label, String value, ColorScheme cs, {bool isPending = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isPending ? Colors.orange.withValues(alpha: 0.15) : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isPending ? Colors.orange : cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
