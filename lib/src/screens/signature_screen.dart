import 'dart:typed_data';
import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/modern_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:signature/signature.dart';

/// Pantalla de firma digital del cliente.
///
/// Permite al cliente dibujar su firma, la cual se sube a Supabase Storage
/// y se guarda en la cotización junto con la fecha de firma.
class SignatureScreen extends StatefulWidget {
  final Quote quote;

  const SignatureScreen({super.key, required this.quote});

  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends State<SignatureScreen> {
  late final SignatureController _controller;
  final SupabaseDatabaseService _dbService = SupabaseDatabaseService();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Guarda la firma dibujada: la sube a Supabase Storage y actualiza la cotización.
  Future<void> _saveSignature() async {
    if (_controller.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, dibuja la firma antes de continuar.')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final Uint8List? signatureBytes = await _controller.toPngBytes();

      if (signatureBytes != null) {
        final result = await _dbService.uploadSignature(
          widget.quote.id ?? 'temp',
          signatureBytes,
        );

        if (result != null && widget.quote.id != null) {
          await _dbService.updateQuoteSignature(
            widget.quote.id!,
            result['url']!,
            result['path']!,
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Contrato firmado y aceptado correctamente.')),
            );
            context.pop(true);
          }
        } else {
          throw Exception('Error al subir la firma');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al procesar la firma: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Firma de Contrato'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(BootstrapIcons.x_lg),
        ),
      ),
      body: ModernBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Aceptación del Servicio',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: cs.primary,
                    ),
              ).animate().fadeIn().slideX(),
              const SizedBox(height: 8),
              Text(
                'Al firmar, el cliente acepta los términos y condiciones del presupuesto #${widget.quote.folio} por un total de \$${widget.quote.total.toStringAsFixed(0)}.',
                style: TextStyle(color: cs.onSurfaceVariant),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 24),

              // Lienzo de firma con tamaño explícito para evitar bug de coordenadas
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  const height = 350.0;
                  return Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: cs.outline, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Signature(
                        controller: _controller,
                        width: width,
                        height: height,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  );
                },
              ).animate().fadeIn(delay: 200.ms).scale(),

              const SizedBox(height: 16),

              // Guía visual
              Center(
                child: Text(
                  'Dibuja tu firma en el recuadro blanco',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ),

              const SizedBox(height: 24),

              // Botones de acción
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isUploading ? null : () => _controller.clear(),
                      icon: const Icon(BootstrapIcons.eraser_fill),
                      label: const Text('Limpiar'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isUploading ? null : _saveSignature,
                      icon: _isUploading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(BootstrapIcons.check_circle_fill),
                      label: Text(_isUploading ? 'Procesando...' : 'Firmar y Aceptar'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.2),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
