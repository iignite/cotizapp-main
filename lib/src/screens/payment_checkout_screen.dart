import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

/// Pasarela de pago mock estilo Stripe Checkout.
///
/// Solicita datos de tarjeta de credito con validaciones basicas
/// y simula un procesamiento de 3-5 segundos antes de confirmar.
/// Soporta upgrade a Plan Pro o Enterprise segun [plan].
class PaymentCheckoutScreen extends StatefulWidget {
  /// Plan a contratar: 'pro' o 'enterprise'.
  final String plan;

  const PaymentCheckoutScreen({super.key, this.plan = 'pro'});

  @override
  State<PaymentCheckoutScreen> createState() => _PaymentCheckoutScreenState();
}

class _PaymentCheckoutScreenState extends State<PaymentCheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _cardNumberController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  bool _isProcessing = false;

  bool get _isEnterprise => widget.plan == 'enterprise';

  String get _planName => _isEnterprise ? 'Enterprise' : 'Profesional';

  String get _price => _isEnterprise ? '\$49.990' : '\$12.990';

  /// Formatea el numero de tarjeta en grupos de 4.
  String _formatCardNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final groups = <String>[];
    for (var i = 0; i < digits.length; i += 4) {
      groups.add(digits.substring(i, (i + 4).clamp(0, digits.length)));
    }
    return groups.join(' ');
  }

  /// Formatea la fecha como MM/AA.
  String _formatExpiry(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 3) {
      return '${digits.substring(0, 2)}/${digits.substring(2, (digits.length).clamp(0, 4))}';
    }
    return digits;
  }

  Future<void> _processPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isProcessing = true);

    // Simula procesamiento de pago (3-5 segundos).
    await Future.delayed(const Duration(seconds: 4));

    try {
      if (_isEnterprise) {
        await SupabaseDatabaseService().upgradeToEnterprise();
      } else {
        await SupabaseDatabaseService().upgradePlan();
      }
      if (mounted) {
        context.go('/payment-success', extra: widget.plan);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al activar plan: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    }
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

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
        title: const Text('Pagar suscripción'),
      ),
      body: Stack(
        children: [
          ModernBackground(
            constrainWidth: true,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pagar suscripción',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: cs.onSurface,
                          letterSpacing: -0.5,
                        ),
                  ).animate().fadeIn().slideX(begin: -0.1),
                  const SizedBox(height: 6),
                  Text(
                    'Plan $_planName · $_price CLP/mes',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                  ).animate().fadeIn(delay: 100.ms),
                  const SizedBox(height: 32),

                  // Tarjeta visual
                  _CardVisual(
                    cardNumber: _cardNumberController.text,
                    cardHolder: _cardHolderController.text,
                    expiry: _expiryController.text,
                  ).animate().fadeIn(delay: 150.ms).slideY(begin: 0.1),

                  const SizedBox(height: 32),

                  // Formulario
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _cardNumberController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Número de tarjeta',
                                prefixIcon: Icon(BootstrapIcons.credit_card_2_front),
                                hintText: '0000 0000 0000 0000',
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(16),
                              ],
                              onChanged: (value) {
                                _cardNumberController.value = TextEditingValue(
                                  text: _formatCardNumber(value),
                                  selection: TextSelection.collapsed(offset: _formatCardNumber(value).length),
                                );
                              },
                              validator: (value) {
                                final digits = value?.replaceAll(' ', '') ?? '';
                                if (digits.isEmpty) return 'Ingresa el número de tarjeta';
                                if (digits.length != 16) return 'Debe tener 16 dígitos';
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _cardHolderController,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Nombre del titular',
                                prefixIcon: Icon(BootstrapIcons.person),
                                hintText: 'Como aparece en la tarjeta',
                              ),
                              onChanged: (value) => setState(() {}),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) return 'Campo requerido';
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _expiryController,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Vencimiento',
                                      prefixIcon: Icon(BootstrapIcons.calendar),
                                      hintText: 'MM/AA',
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(4),
                                    ],
                                    onChanged: (value) {
                                      _expiryController.value = TextEditingValue(
                                        text: _formatExpiry(value),
                                        selection: TextSelection.collapsed(offset: _formatExpiry(value).length),
                                      );
                                    },
                                    validator: (value) {
                                      if (value == null || value.isEmpty) return 'Requerido';
                                      if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(value)) return 'Formato MM/AA';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    controller: _cvvController,
                                    keyboardType: TextInputType.number,
                                    obscureText: true,
                                    decoration: const InputDecoration(
                                      labelText: 'CVV',
                                      prefixIcon: Icon(BootstrapIcons.shield_lock),
                                      hintText: '123',
                                    ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(3),
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) return 'Requerido';
                                      if (value.length != 3) return '3 dígitos';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),

                  const SizedBox(height: 32),

                  // Seguridad
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(BootstrapIcons.shield_lock, color: cs.onSurfaceVariant, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Pago seguro encriptado con SSL',
                        style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isProcessing ? null : _processPayment,
                      icon: _isProcessing
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(BootstrapIcons.lightning_charge_fill),
                      label: Text(
                        _isProcessing ? 'Procesando...' : 'Pagar $_price',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: _isProcessing ? null : () => context.pop(),
                      child: const Text('Cancelar'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Overlay de procesamiento
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.6),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                    const SizedBox(height: 24),
                    Text(
                      'Procesando pago...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No cierres la aplicación',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Representación visual de una tarjeta de credito que se actualiza en tiempo real.
class _CardVisual extends StatelessWidget {
  final String cardNumber;
  final String cardHolder;
  final String expiry;

  const _CardVisual({
    required this.cardNumber,
    required this.cardHolder,
    required this.expiry,
  });

  @override
  Widget build(BuildContext context) {
    final displayNumber = cardNumber.isEmpty
        ? '•••• •••• •••• ••••'
        : cardNumber.padRight(19, '•');
    final displayHolder = cardHolder.isEmpty ? 'NOMBRE DEL TITULAR' : cardHolder.toUpperCase();
    final displayExpiry = expiry.isEmpty ? 'MM/AA' : expiry;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A5F), Color(0xFF2D5A87)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Icon(BootstrapIcons.credit_card_2_front, color: Colors.white70, size: 32),
              Text(
                'VISA',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Text(
            displayNumber,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: 2,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TITULAR',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayHolder,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'VENCE',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 10, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayExpiry,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
