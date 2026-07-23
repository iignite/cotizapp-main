import 'dart:io';
import 'dart:typed_data';

import 'package:bootstrap_icons/bootstrap_icons.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:cotizapp/src/services/pdf_service.dart';
import 'package:cotizapp/src/services/supabase_database_service.dart';
import 'package:cotizapp/src/widgets/limit_reached_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Pantalla de visualización y exportación de PDF de una cotización.
///
/// Carga el perfil de empresa y datos del cliente, genera el PDF y permite
/// imprimir, compartir por WhatsApp/Email o guardar como plantilla.
class PdfViewerScreen extends StatefulWidget {
  final Quote quote;

  const PdfViewerScreen({super.key, required this.quote});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final dbService = SupabaseDatabaseService();
  final pdfService = PdfService();

  Uint8List? _pdfBytes;
  bool _isSharing = false;
  bool _isSavingTemplate = false;

  /// Genera el PDF en memoria.
  ///
  /// Recarga la cotización desde Supabase para asegurar que incluya
  /// la firma y otros datos actualizados recientemente.
  Future<Uint8List> _generatePdf(CompanyProfile profile, Client client) async {
    Quote quote = widget.quote;
    if (quote.id != null) {
      final refreshed = await dbService.getQuoteWithItems(quote.id!);
      if (refreshed != null) {
        quote = refreshed;
      }
    }
    return pdfService.generateQuotePdf(quote, profile, client);
  }

  /// Comparte el PDF usando share_plus.
  Future<void> _sharePdf(CompanyProfile profile, Client client) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      final bytes = _pdfBytes ?? await _generatePdf(profile, client);
      _pdfBytes = bytes;

      final tempDir = await getTemporaryDirectory();
      final fileName = 'cotizacion_${widget.quote.folio}.pdf';
      final filePath = '${tempDir.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          subject: 'Cotización #${widget.quote.folio} - ${widget.quote.clientName}',
          text: 'Te comparto la cotización #${widget.quote.folio}.',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al compartir: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  /// Guarda la cotización actual como plantilla simple.
  Future<void> _saveAsTemplate() async {
    if (_isSavingTemplate) return;

    final canCreate = await dbService.canCreateTemplate();
    if (!canCreate && mounted) {
      await showLimitReachedDialog(
        context,
        resourceName: 'plantilla',
        resourceNamePlural: 'plantillas',
        limit: 0,
      );
      return;
    }

    setState(() => _isSavingTemplate = true);

    try {
      await dbService.saveQuoteTemplate(widget.quote);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Plantilla guardada correctamente'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Theme.of(context).colorScheme.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingTemplate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cotización #${widget.quote.folio}'),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: Future.wait([
          dbService.getProfile(),
          dbService.getClientById(widget.quote.clientId),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'No se pudo cargar los datos necesarios.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final profile = snapshot.data?[0] as CompanyProfile?;
          final client = snapshot.data?[1] as Client?;

          if (profile == null || client == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Debes completar el perfil de la empresa y asegurar que el cliente exista antes de generar una cotización.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go('/profile'),
                      child: const Text('Configurar perfil'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              // Barra de acciones
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    bottom: BorderSide(
                      color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isSharing ? null : () => _sharePdf(profile, client),
                        icon: _isSharing
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(BootstrapIcons.share_fill),
                        label: Text(_isSharing ? 'Compartiendo...' : 'Compartir'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isSavingTemplate ? null : _saveAsTemplate,
                        icon: _isSavingTemplate
                            ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary))
                            : const Icon(BootstrapIcons.bookmark_fill),
                        label: Text(_isSavingTemplate ? 'Guardando...' : 'Guardar plantilla'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PdfPreview(
                  build: (format) async {
                    _pdfBytes = await _generatePdf(profile, client);
                    return _pdfBytes!;
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
