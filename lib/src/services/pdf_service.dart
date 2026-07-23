import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cotizapp/src/models/client.dart';
import 'package:cotizapp/src/models/company_profile.dart';
import 'package:cotizapp/src/models/quote.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Log de debug para el servicio PDF (solo en modo debug).
void _log(String message) {
  if (kDebugMode) debugPrint('[PDFService] $message');
}

/// Servicio encargado de la generación de documentos PDF para las cotizaciones.
/// Utiliza la librería [pdf] para la creación del documento y [printing] para su visualización/impresión.
class PdfService {
  /// Genera un archivo PDF para una cotización específica.
  /// Requiere la [quote] (cotización), el [profile] (datos de la empresa) y el [client] (datos del cliente).
  Future<Uint8List> generateQuotePdf(
    Quote quote,
    CompanyProfile profile,
    Client client,
  ) async {
    final pdf = pw.Document();
    
    // Definición de la paleta de colores para el PDF
    const primaryColor = PdfColor.fromInt(0xFF1E3A8A); // Azul Marino
    const secondaryColor = PdfColor.fromInt(0xFF2563EB); // Azul Eléctrico
    const lightGrey = PdfColor.fromInt(0xFFE5E7EB);
    const ultraLightGrey = PdfColor.fromInt(0xFFF8FAFC);
    
    // Determinar si el usuario tiene plan Pro (logo y firma solo para Pro)
    final isPro = profile.plan != 'free';
    _log('Plan del usuario: ${profile.plan}, isPro: $isPro');

    // Cargamos la imagen del logo solo si es Pro y está disponible
    pw.ImageProvider? logoImage;
    if (isPro) {
      logoImage = await _loadLogoImage(profile);
      _log('Logo cargado: ${logoImage != null}');
    }

    // Cargamos la imagen de la firma solo si es Pro y está disponible
    pw.ImageProvider? signatureImage;
    if (isPro) {
      final signatureUrl = await _resolveSignatureUrl(quote);
      _log('URL de firma resuelta: $signatureUrl');
      if (signatureUrl != null && signatureUrl.isNotEmpty) {
        try {
          signatureImage = await networkImage(signatureUrl);
          _log('Imagen de firma cargada correctamente');
        } catch (e) {
          _log('Error cargando firma: $e');
        }
      }
    }

    // Agregamos una página multi-página al documento
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => <pw.Widget>[
          _buildHeader(profile, logoImage, primaryColor, secondaryColor),
          pw.SizedBox(height: 18),
          _buildQuoteDetails(quote, client, primaryColor, secondaryColor),
          pw.SizedBox(height: 18),
          _buildItemsTable(quote, primaryColor, lightGrey),
          pw.SizedBox(height: 18),
          _buildTotals(quote, primaryColor, ultraLightGrey, secondaryColor),
          pw.SizedBox(height: 16),
          _buildFooter(quote, primaryColor),
          if (signatureImage != null) ...[
            pw.SizedBox(height: 20),
            _buildSignatureSection(quote, signatureImage, primaryColor),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  /// Construye la sección de firma si la cotización ha sido aceptada.
  pw.Widget _buildSignatureSection(
    Quote quote,
    pw.ImageProvider signatureImage,
    PdfColor primaryColor,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Divider(color: primaryColor, thickness: 1),
        pw.SizedBox(height: 8),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ACEPTACIÓN DEL CLIENTE',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: primaryColor,
                    fontSize: 9,
                  ),
                ),
                pw.Text(
                  'Firmado digitalmente el: ${quote.signedAt?.toLocal().toString().split('.')[0]}',
                  style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.Container(
              width: 100,
              height: 40,
              child: pw.Image(signatureImage, fit: pw.BoxFit.contain),
            ),
          ],
        ),
      ],
    );
  }

  /// Resuelve la URL pública de la firma priorizando signaturePublicUrl.
  ///
  /// Si solo existe signatureStoragePath, genera la URL pública desde Supabase Storage.
  Future<String?> _resolveSignatureUrl(Quote quote) async {
    // Prioridad 1: URL pública directa
    if (quote.signaturePublicUrl != null && quote.signaturePublicUrl!.isNotEmpty) {
      return quote.signaturePublicUrl;
    }

    // Prioridad 2: Generar URL pública desde el storage path
    if (quote.signatureStoragePath != null && quote.signatureStoragePath!.isNotEmpty) {
      try {
        final path = quote.signatureStoragePath!;
        // Si ya es una URL completa, retornarla directamente
        if (path.startsWith('http')) return path;
        // Si es una ruta de storage, generar la URL pública
        final userId = Supabase.instance.client.auth.currentUser?.id;
        if (userId != null) {
          return Supabase.instance.client.storage
              .from('signatures')
              .getPublicUrl(path);
        }
      } catch (_) {
        return null;
      }
    }

    // Prioridad 3: Alias de compatibilidad (signatureUrl)
    final legacyUrl = quote.signatureUrl;
    if (legacyUrl != null && legacyUrl.isNotEmpty && legacyUrl.startsWith('http')) {
      return legacyUrl;
    }

    return null;
  }

  /// Intenta cargar la imagen del logo desde almacenamiento local o URL remota.
  Future<pw.ImageProvider?> _loadLogoImage(CompanyProfile profile) async {
    // Prioridad 1: logoUrl (URL pública de Supabase Storage — fuente de verdad)
    final logoUrl = profile.logoUrl;
    _log('Intentando cargar logo desde URL: $logoUrl');
    if (logoUrl != null && logoUrl.isNotEmpty) {
      try {
        final img = await networkImage(logoUrl);
        _log('Logo cargado desde URL exitosamente');
        return img;
      } catch (e) {
        _log('Error cargando logo desde URL: $e');
      }
    }

    // Prioridad 2: localLogoPath (fallback para archivos locales)
    if (!kIsWeb) {
      final localPath = profile.localLogoPath;
      _log('Intentando cargar logo desde archivo local: $localPath');
      if (localPath != null && localPath.isNotEmpty) {
        final localFile = File(localPath);
        try {
          if (await localFile.exists()) {
            final bytes = await localFile.readAsBytes();
            _log('Logo cargado desde archivo local exitosamente');
            return pw.MemoryImage(bytes);
          } else {
            _log('Archivo local de logo no existe');
          }
        } catch (e) {
          _log('Error leyendo archivo local de logo: $e');
        }
      }
    }

    _log('No se pudo cargar ningún logo');
    return null;
  }

  /// Construye el encabezado del PDF con los datos de la empresa y el logo.
  pw.Widget _buildHeader(
    CompanyProfile profile,
    pw.ImageProvider? logoImage,
    PdfColor primaryColor,
    PdfColor secondaryColor,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: pw.BoxDecoration(
        color: primaryColor,
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (logoImage != null)
            pw.Container(
              width: 60,
              height: 60,
              margin: const pw.EdgeInsets.only(right: 12),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(12),
              ),
              padding: const pw.EdgeInsets.all(6),
              child: pw.Image(logoImage, fit: pw.BoxFit.contain),
            ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  profile.name,
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  'RUT: ${profile.rut}',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 8,
                  ),
                ),
                pw.Text(
                  profile.address,
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 8),
                ),
                pw.Text(
                  profile.phone,
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 8),
                ),
                pw.Text(
                  profile.email,
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 8),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: pw.BoxDecoration(
              color: secondaryColor,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              'COTIZACIÓN',
              style: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Construye el bloque de detalles de la cotización y datos del cliente.
  pw.Widget _buildQuoteDetails(
    Quote quote,
    Client client,
    PdfColor primaryColor,
    PdfColor secondaryColor,
  ) {
    final labelStyle = pw.TextStyle(
      color: primaryColor,
      fontWeight: pw.FontWeight.bold,
      fontSize: 9,
    );

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: primaryColor, width: 0.8),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Cotización #${quote.folio}',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 12,
                      color: primaryColor,
                    ),
                  ),
                  pw.Text(
                    'Fecha: ${quote.date.toLocal().toString().split(' ').first}',
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: secondaryColor,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  'Cliente',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Text(client.name, style: labelStyle),
          if (client.rut != null && client.rut!.isNotEmpty)
            pw.Text('RUT: ${client.rut}', style: const pw.TextStyle(fontSize: 8)),
          if (client.address.isNotEmpty)
            pw.Text('Dirección: ${client.address}', style: const pw.TextStyle(fontSize: 8)),
          if (client.phone.isNotEmpty) pw.Text('Teléfono: ${client.phone}', style: const pw.TextStyle(fontSize: 8)),
          if (client.email != null && client.email!.isNotEmpty)
            pw.Text('Email: ${client.email}', style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );
  }

  /// Decide si construir una tabla simple o una estructurada por partidas (Zones).
  pw.Widget _buildItemsTable(
    Quote quote,
    PdfColor primaryColor,
    PdfColor headerFill,
  ) {
    // Determinar si es una cotización compleja (con partidas/zonas)
    // Se considera compleja si tiene más de una sección, si tiene subsecciones,
    // o si la sección única no es la genérica "General".
    final isComplex = quote.sections.length > 1 || 
                     quote.sections.any((s) => s.subsections.isNotEmpty) ||
                     (quote.sections.isNotEmpty && quote.sections.first.name != 'General');

    if (isComplex) {
      return _buildZoneQuoteTable(quote, primaryColor, headerFill);
    }

    // Tabla de cotización simple o heredada (1 sola sección llamada "General")
    return pw.Column(
      children: quote.sections.map((section) {
        final headers = <String>[
          'Descripción',
          'Unidad',
          'Cantidad',
          'Precio Unit.',
          'Total',
        ];
        final data = section.items.map((item) {
          return <dynamic>[
            item.description,
            item.unitOfMeasure,
            item.quantity,
            item.unitPrice.toStringAsFixed(0),
            item.total.toStringAsFixed(0),
          ];
        }).toList();

        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Mostrar nombre de sección solo si hay varias o no es el nombre por defecto
            if (quote.sections.length > 1 || section.name != 'General')
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6, top: 6),
                child: pw.Text(
                  section.name,
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    color: primaryColor,
                    fontSize: 10,
                  ),
                ),
              ),
            pw.TableHelper.fromTextArray(
              headers: headers,
              data: data,
              border: pw.TableBorder.all(color: primaryColor, width: 0.5),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: primaryColor,
                fontSize: 8,
              ),
              headerDecoration: pw.BoxDecoration(color: headerFill),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headerAlignment: pw.Alignment.center,
              cellAlignment: pw.Alignment.centerRight,
              cellAlignments: const {0: pw.Alignment.centerLeft},
              columnWidths: {
                0: const pw.FlexColumnWidth(2.2),
                1: const pw.FlexColumnWidth(1.1),
                2: const pw.FlexColumnWidth(1.1),
                3: const pw.FlexColumnWidth(1.3),
                4: const pw.FlexColumnWidth(1.3),
              },
            ),
            pw.SizedBox(height: 12),
          ],
        );
      }).toList(),
    );
  }

  /// Construye una tabla detallada para proyectos organizados por partidas y subpartidas.
  pw.Widget _buildZoneQuoteTable(
    Quote quote,
    PdfColor primaryColor,
    PdfColor headerFill,
  ) {
    final headers = <String>[
      'ÍTEM',
      'PARTIDA',
      'UNIDAD',
      'CANTIDAD',
      'P.UNITARIO',
      'VALOR',
    ];

    final tableRows = <pw.TableRow>[];

    // Fila de encabezado
    tableRows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.white),
        children: headers.map((h) {
          return pw.Container(
            alignment: pw.Alignment.center,
            padding: const pw.EdgeInsets.all(5),
            child: pw.Text(
              h,
              style: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8,
              ),
            ),
          );
        }).toList(),
      ),
    );

    // Iteración sobre Partidas (Sections)
    for (int i = 0; i < quote.sections.length; i++) {
      final section = quote.sections[i];
      final sectionNum = i + 1;

      // Fila de Título de Partida
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildCell('$sectionNum', align: pw.Alignment.center, bold: true),
            _buildCell(
              section.name.toUpperCase(),
              align: pw.Alignment.centerLeft,
              bold: true,
            ),
            _buildCell(''),
            _buildCell(''),
            _buildCell(''),
            _buildCell(''),
          ],
        ),
      );

      // Ítems directos de la Partida
      for (int k = 0; k < section.items.length; k++) {
        final item = section.items[k];
        final itemNum = '$sectionNum.${k + 1}';

        tableRows.add(
          pw.TableRow(
            children: [
              _buildCell(itemNum, align: pw.Alignment.center),
              _buildCell(item.description, align: pw.Alignment.centerLeft),
              _buildCell(item.unitOfMeasure, align: pw.Alignment.center),
              _buildCell(
                item.quantity.toString(),
                align: pw.Alignment.center,
              ),
              _buildCell(
                '\$ ${item.unitPrice.toStringAsFixed(0)}',
                align: pw.Alignment.centerRight,
              ),
              _buildCell(
                '\$ ${item.total.toStringAsFixed(0)}',
                align: pw.Alignment.centerRight,
              ),
            ],
          ),
        );
      }

      // Subpartidas (Subsections)
      for (int j = 0; j < section.subsections.length; j++) {
        final subsection = section.subsections[j];
        final subsectionNum = '$sectionNum.${j + 1}';

        // Fila de Título de Subpartida
        tableRows.add(
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.grey300),
            children: [
              _buildCell(
                subsectionNum,
                align: pw.Alignment.center,
                bold: true,
              ),
              _buildCell(
                subsection.name.toUpperCase(),
                align: pw.Alignment.centerLeft,
                bold: true,
              ),
              _buildCell(''),
              _buildCell(''),
              _buildCell(''),
              _buildCell(''),
            ],
          ),
        );

        // Ítems de la Subpartida
        for (int k = 0; k < subsection.items.length; k++) {
          final item = subsection.items[k];
          final itemNum = '$subsectionNum.${k + 1}';

          tableRows.add(
            pw.TableRow(
              children: [
                _buildCell(itemNum, align: pw.Alignment.center),
                _buildCell(item.description, align: pw.Alignment.centerLeft),
                _buildCell(item.unitOfMeasure, align: pw.Alignment.center),
                _buildCell(
                  item.quantity.toString(),
                  align: pw.Alignment.center,
                ),
                _buildCell(
                  '\$ ${item.unitPrice.toStringAsFixed(0)}',
                  align: pw.Alignment.centerRight,
                ),
                _buildCell(
                  '\$ ${item.total.toStringAsFixed(0)}',
                  align: pw.Alignment.centerRight,
                ),
              ],
            ),
          );
        }
      }

      // Fila de Subtotal por Partida
      tableRows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: [
            _buildCell(''),
            _buildCell(
              'SUBTOTAL',
              align: pw.Alignment.centerRight,
              bold: true,
            ),
            _buildCell(''),
            _buildCell(''),
            _buildCell(''),
            _buildCell(
              '\$ ${section.subtotal.toStringAsFixed(0)}',
              align: pw.Alignment.centerRight,
              bold: true,
            ),
          ],
        ),
      );

      // Fila vacía para espaciado
      tableRows.add(
        pw.TableRow(
          children: List.generate(6, (_) => _buildCell('')),
        ),
      );
    }

    // Eliminamos la última fila si quedó vacía
    if (tableRows.isNotEmpty &&
        tableRows.last.children.first is pw.Container &&
        (tableRows.last.children.first as pw.Container).child is pw.Text &&
        ((tableRows.last.children.first as pw.Container).child as pw.Text)
            .text
            .toPlainText()
            .isEmpty) {
      tableRows.removeLast();
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.black, width: 1),
      columnWidths: {
        0: const pw.FixedColumnWidth(40),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FixedColumnWidth(50),
        3: const pw.FixedColumnWidth(50),
        4: const pw.FixedColumnWidth(70),
        5: const pw.FixedColumnWidth(70),
      },
      children: tableRows,
    );
  }

  /// Construye una celda de tabla estandarizada.
  pw.Widget _buildCell(
    String text, {
    pw.Alignment align = pw.Alignment.centerLeft,
    bool bold = false,
  }) {
    return pw.Container(
      alignment: align,
      padding: const pw.EdgeInsets.all(4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: bold ? pw.FontWeight.bold : null,
        ),
      ),
    );
  }

  /// Construye el resumen de totales (Neto, IVA, Total).
  pw.Widget _buildTotals(
    Quote quote,
    PdfColor primaryColor,
    PdfColor background,
    PdfColor accent,
  ) {
    final labelStyle = pw.TextStyle(
      color: primaryColor,
      fontWeight: pw.FontWeight.bold,
      fontSize: 9,
    );
    final valueStyle = const pw.TextStyle(fontSize: 9);

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          width: 180,
          decoration: pw.BoxDecoration(
            color: background,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: primaryColor, width: 0.6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Subtotal', style: labelStyle),
                  pw.Text('\$${quote.subtotal.toStringAsFixed(0)}', style: valueStyle),
                ],
              ),
              pw.SizedBox(height: 3),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('IVA (19%)', style: labelStyle),
                  pw.Text('\$${quote.tax.toStringAsFixed(0)}', style: valueStyle),
                ],
              ),
              pw.Divider(color: primaryColor, height: 10, thickness: 0.6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total',
                    style: pw.TextStyle(
                      color: accent,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  pw.Text(
                    '\$${quote.total.toStringAsFixed(0)}',
                    style: pw.TextStyle(
                      color: accent,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Construye el pie de página con notas y condiciones comerciales.
  pw.Widget _buildFooter(Quote quote, PdfColor primaryColor) {
    final paymentConditions = quote.paymentConditions?.trim();
    final notes = quote.notes?.trim();

    final hasPaymentConditions =
        paymentConditions != null && paymentConditions.isNotEmpty;
    final hasNotes = notes != null && notes.isNotEmpty;

    if (!hasPaymentConditions && !hasNotes) {
      return pw.SizedBox();
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Notas',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            color: primaryColor,
            fontSize: 9,
          ),
        ),
        pw.SizedBox(height: 4),
        if (hasPaymentConditions)
          pw.Text('Condiciones de pago: $paymentConditions', style: const pw.TextStyle(fontSize: 8)),
        if (hasPaymentConditions && hasNotes) pw.SizedBox(height: 2),
        if (hasNotes) pw.Text(notes, style: const pw.TextStyle(fontSize: 8)),
      ],
    );
  }
}
