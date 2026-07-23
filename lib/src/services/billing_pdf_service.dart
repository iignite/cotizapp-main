import 'dart:typed_data';
import 'package:barcode/barcode.dart';
import 'package:cotizapp/src/models/billing_document.dart';
import 'package:cotizapp/src/models/credit_note.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Servicio encargado de generar PDFs para documentos tributarios (Facturas y Boletas).
///
/// Incluye formato oficial simulado con borde rojo, TED mock y marca de agua
/// indicando que es un entorno de prueba.
class BillingPdfService {
  /// Genera el PDF de un documento de facturación.
  Future<Uint8List> generateBillingPdf(BillingDocument doc) async {
    final pdf = pw.Document();

    // Paleta de colores para documentos tributarios
    const borderColor = PdfColor.fromInt(0xFFD32F2F); // Rojo SII
    const primaryColor = PdfColor.fromInt(0xFF1E3A8A); // Azul marino
    const lightGrey = PdfColor.fromInt(0xFFE5E7EB);
    const ultraLightGrey = PdfColor.fromInt(0xFFF8FAFC);

    // Cargar logo si existe
    pw.ImageProvider? logoImage;
    if (doc.emitter.logoUrl != null && doc.emitter.logoUrl!.isNotEmpty) {
      try {
        logoImage = await networkImage(doc.emitter.logoUrl!);
      } catch (_) {}
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => <pw.Widget>[
          _buildWatermarkedContainer(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader(doc, logoImage, primaryColor, borderColor),
                pw.SizedBox(height: 14),
                _buildReceiverInfo(doc, primaryColor),
                pw.SizedBox(height: 14),
                _buildItemsTable(doc, primaryColor, lightGrey),
                pw.SizedBox(height: 14),
                _buildTotals(doc, primaryColor, ultraLightGrey, borderColor),
                pw.SizedBox(height: 14),
                _buildTedSection(doc, borderColor),
                pw.SizedBox(height: 10),
                _buildSignatureSection(borderColor),
                pw.SizedBox(height: 10),
                _buildDisclaimer(),
              ],
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Envuelve el contenido en un contenedor con borde rojo y marca de agua.
  pw.Widget _buildWatermarkedContainer({required pw.Widget child}) {
    return pw.Stack(
      children: [
        // Contenido principal con borde rojo
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: const PdfColor.fromInt(0xFFD32F2F), width: 2),
          ),
          child: child,
        ),
        // Marca de agua diagonal
        pw.Positioned.fill(
          child: pw.Center(
            child: pw.Transform.rotate(
              angle: 0.4, // ~23 grados
              child: pw.Opacity(
                opacity: 0.12,
                child: pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(
                      color: const PdfColor.fromInt(0xFFD32F2F),
                      width: 3,
                    ),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    'Entorno de prueba\nDOCUMENTO NO VÁLIDO',
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      fontSize: 32,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFFD32F2F),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Encabezado con datos del emisor y tipo de documento.
  pw.Widget _buildHeader(
    BillingDocument doc,
    pw.ImageProvider? logo,
    PdfColor primaryColor,
    PdfColor borderColor,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Logo + datos del emisor
        pw.Expanded(
          flex: 3,
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Logo
              if (logo != null)
                pw.Container(
                  width: 80,
                  height: 60,
                  margin: const pw.EdgeInsets.only(right: 10),
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                ),
              // Datos del emisor
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      doc.emitter.name,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    pw.Text('RUT: ${_formatRut(doc.emitter.rut)}', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text(doc.emitter.giro, style: const pw.TextStyle(fontSize: 8)),
                    pw.Text(doc.emitter.address, style: const pw.TextStyle(fontSize: 8)),
                    pw.Text('${doc.emitter.comuna}, ${doc.emitter.city}', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text('Tel: ${doc.emitter.phone}', style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Recuadro del documento
        pw.Expanded(
          flex: 2,
          child: pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: borderColor, width: 1.5),
              color: const PdfColor.fromInt(0xFFFFF5F5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'RUT: ${_formatRut(doc.emitter.rut)}',
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  doc.typeName,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: borderColor,
                  ),
                ),
                pw.Text(
                  'N° ${doc.folio}',
                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primaryColor),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'SII: ${doc.sIICode}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Fecha Emisión: ${_formatDate(doc.date)}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Información del receptor del documento con enunciados explícitos.
  pw.Widget _buildReceiverInfo(BillingDocument doc, PdfColor primaryColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFF8FAFC),
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'RECEPTOR',
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: primaryColor),
          ),
          pw.SizedBox(height: 6),
          _labeledRow('SEÑOR(ES):', '${doc.receiver.name} R.U.T.: ${_formatRut(doc.receiver.rut ?? '')}'),
          if (doc.receiver.giro != null)
            _labeledRow('GIRO:', doc.receiver.giro!),
          _labeledRow('DIRECCION:', doc.receiver.address),
          _labeledRow('COMUNA:', doc.receiver.comuna ?? ''),
          _labeledRow('CIUDAD:', doc.receiver.city ?? ''),
          _labeledRow('CONTACTO:', 'Atención ${doc.receiver.name}'),
          if (doc.receiver.phone.isNotEmpty)
            _labeledRow('TEL:', doc.receiver.phone),
        ],
      ),
    );
  }

  /// Fila con etiqueta y valor alineados.
  pw.Widget _labeledRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 80,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
    );
  }

  /// Tabla de ítems del documento.
  pw.Widget _buildItemsTable(
    BillingDocument doc,
    PdfColor primaryColor,
    PdfColor lightGrey,
  ) {
    return pw.Table(
      border: pw.TableBorder.all(color: lightGrey, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(1),   // CÓDIGO
        1: const pw.FlexColumnWidth(5),   // DESCRIPCIÓN
        2: const pw.FlexColumnWidth(1.5), // CANT.
        3: const pw.FlexColumnWidth(2),   // PRECIO
        4: const pw.FlexColumnWidth(1.5), // %DESC
        5: const pw.FlexColumnWidth(2),   // VALOR
      },
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(color: primaryColor),
          children: [
            _tableHeaderCell('CÓDIGO', textColor: PdfColors.white),
            _tableHeaderCell('DESCRIPCIÓN', textColor: PdfColors.white),
            _tableHeaderCell('CANT.', textColor: PdfColors.white, align: pw.TextAlign.center),
            _tableHeaderCell('PRECIO', textColor: PdfColors.white, align: pw.TextAlign.right),
            _tableHeaderCell('%DESC', textColor: PdfColors.white, align: pw.TextAlign.center),
            _tableHeaderCell('VALOR', textColor: PdfColors.white, align: pw.TextAlign.right),
          ],
        ),
        // Filas
        ...doc.items.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final item = entry.value;
          return pw.TableRow(
            children: [
              _tableCell('$index', align: pw.TextAlign.center),
              _tableCell(item.description),
              _tableCell('${item.quantity}', align: pw.TextAlign.center),
              _tableCell('\$ ${_formatCurrency(item.unitPrice)}', align: pw.TextAlign.right),
              _tableCell('0', align: pw.TextAlign.center),
              _tableCell('\$ ${_formatCurrency(item.total)}', align: pw.TextAlign.right),
            ],
          );
        }),
      ],
    );
  }

  /// Totales del documento.
  pw.Widget _buildTotals(
    BillingDocument doc,
    PdfColor primaryColor,
    PdfColor ultraLightGrey,
    PdfColor borderColor,
  ) {
    final bool isInvoice = doc.type == BillingDocumentType.invoice;

    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          width: 240,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: ultraLightGrey,
            border: pw.Border.all(color: borderColor, width: 1),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              if (isInvoice) ...[
                _totalRow('MONTO NETO', doc.netAmount, primaryColor),
                _totalRow('IVA (19%)', doc.ivaAmount, primaryColor),
                pw.Divider(color: PdfColors.grey300, thickness: 0.5),
              ],
              _totalRow('TOTAL', doc.totalAmount, borderColor, isBold: true, fontSize: 11),
            ],
          ),
        ),
      ],
    );
  }

  /// Sección del Timbre Electrónico (TED) con código de barras PDF417.
  pw.Widget _buildTedSection(BillingDocument doc, PdfColor borderColor) {
    // Generar datos del TED en formato oficial SII
    final tedData = _buildTedData(doc);
    
    // Generar código de barras PDF417
    final barcode = Barcode.pdf417();
    final svgData = barcode.toSvg(tedData, width: 300, height: 60);
    
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(4),
        color: const PdfColor.fromInt(0xFFFFF5F5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'TIMBRE ELECTRÓNICO SII',
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: borderColor),
          ),
          pw.SizedBox(height: 6),
          // Código de barras PDF417
          pw.Container(
            height: 60,
            width: double.infinity,
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.black, width: 0.5),
              color: PdfColors.white,
            ),
            child: pw.SvgImage(svg: svgData),
          ),
          pw.SizedBox(height: 6),
          // Datos del TED en texto
          pw.Text(
            'RUT: ${_formatRut(doc.emitter.rut)} | ${doc.typeName} N°${doc.folio} | '
            'TOTAL: \$${_formatCurrency(doc.totalAmount)} | '
            'FECHA: ${doc.date.toIso8601String().split('T').first}',
            style: const pw.TextStyle(fontSize: 6, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 4),
          // Leyenda oficial del SII
          pw.Text(
            'Resolución N° 80 de 2005 Verifique documento en www.sii.cl',
            style: pw.TextStyle(fontSize: 7, color: PdfColors.grey700, fontStyle: pw.FontStyle.italic),
          ),
        ],
      ),
    );
  }

  /// Construye la cadena de datos del TED en formato oficial SII.
  String _buildTedData(BillingDocument doc) {
    final tipoDTE = doc.type == BillingDocumentType.invoice ? 33 : 39;
    final fechaEmision = doc.date.toIso8601String().split('T').first;
    final montoTotal = doc.totalAmount.toInt();
    final rutEmisor = doc.emitter.rut.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();
    
    // Formato oficial del TED: tipoDTE|folio|fechaEmision|rutEmisor|rutReceptor|montoTotal
    return '$tipoDTE|${doc.folio}|$fechaEmision|$rutEmisor|${doc.receiver.rut ?? ''}|$montoTotal';
  }

  /// Sección de firma/recibo al final (formato oficial SII).
  pw.Widget _buildSignatureSection(PdfColor borderColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Campos de firma
          pw.Row(
            children: [
              pw.Expanded(
                child: _signatureField('NOMBRE:'),
              ),
              pw.Expanded(
                child: _signatureField('R.U.T.:'),
              ),
              pw.Expanded(
                child: _signatureField('FECHA:'),
              ),
              pw.Expanded(
                child: _signatureField('RECINTO:'),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          // Línea de firma
          pw.Container(
            width: double.infinity,
            height: 40,
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.5)),
            ),
            child: pw.Align(
              alignment: pw.Alignment.bottomLeft,
              child: pw.Text(
                'FIRMA',
                style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
              ),
            ),
          ),
          pw.SizedBox(height: 4),
          // Leyenda legal
          pw.Text(
            '"El acuse de recibo que se declara en este acto, de acuerdo a lo dispuesto en la letra b) del Art. 4°, y la letra c) del Art. 5° de la Ley 19.983, acredita que la entrega de mercadería(s) o servicio(s) prestado(s) ha(n) sido recibido(s)."',
            style: pw.TextStyle(
              fontSize: 6,
              color: PdfColors.grey700,
              fontStyle: pw.FontStyle.italic,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'CEDIBLE',
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: borderColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _signatureField(String label) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(right: 8),
      child: pw.Row(
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold),
          ),
          pw.Expanded(
            child: pw.Container(
              height: 12,
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 0.5)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Disclaimer final indicando que es un entorno de prueba.
  pw.Widget _buildDisclaimer() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFFFF5F5),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        'Este documento ha sido generado en un entorno de pruebas y NO tiene validez tributaria ante el Servicio de Impuestos Internos (SII) de Chile. Para documentos oficiales utilice un software certificado por el SII.',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7,
          color: PdfColors.grey700,
          fontStyle: pw.FontStyle.italic,
        ),
      ),
    );
  }

  // Helpers de celdas
  pw.Widget _tableHeaderCell(String text, {PdfColor? textColor, pw.TextAlign? align}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        textAlign: align ?? pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
          color: textColor ?? PdfColors.black,
        ),
      ),
    );
  }

  pw.Widget _tableCell(String text, {pw.TextAlign? align}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        textAlign: align ?? pw.TextAlign.left,
        style: const pw.TextStyle(fontSize: 8),
      ),
    );
  }

  pw.Widget _totalRow(String label, double value, PdfColor color, {bool isBold = false, double fontSize = 9}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color,
          ),
        ),
        pw.Text(
          '\$ ${_formatCurrency(value)}',
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color,
          ),
        ),
      ],
    );
  }

  /// Formatea un RUT al estilo chileno: 11111111-1 → 11.111.111-1
  String _formatRut(String rut) {
    if (rut.isEmpty) return '';
    // Limpia el RUT
    final clean = rut.replaceAll(RegExp(r'[^0-9kK]'), '');
    if (clean.length < 2) return clean;
    
    final dv = clean.substring(clean.length - 1).toUpperCase();
    final body = clean.substring(0, clean.length - 1);
    
    // Formatea con puntos cada 3 dígitos
    final formattedBody = body.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    
    return '$formattedBody-$dv';
  }

  /// Formatea una fecha al estilo chileno.
  String _formatDate(DateTime date) {
    final months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return '${date.day} de ${months[date.month - 1]} de ${date.year}';
  }

  String _formatCurrency(double value) {
    return value.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  // ==========================================================================
  // NOTA DE CRÉDITO ELECTRÓNICA (DTE 61)
  // ==========================================================================

  /// Genera el PDF de una Nota de Crédito Electrónica (DTE 61) con formato
  /// oficial SII, incluyendo referencia al documento original.
  Future<Uint8List> generateCreditNotePdf(CreditNote creditNote, BillingDocument originalDoc) async {
    final pdf = pw.Document();

    const borderColor = PdfColor.fromInt(0xFFD32F2F);
    const primaryColor = PdfColor.fromInt(0xFF1E3A8A);
    const lightGrey = PdfColor.fromInt(0xFFE5E7EB);
    const ultraLightGrey = PdfColor.fromInt(0xFFF8FAFC);

    // Cargar logo si existe
    pw.ImageProvider? logoImage;
    if (creditNote.emitter.logoUrl != null && creditNote.emitter.logoUrl!.isNotEmpty) {
      try {
        logoImage = await networkImage(creditNote.emitter.logoUrl!);
      } catch (_) {}
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => <pw.Widget>[
          _buildCreditNoteHeader(creditNote, logoImage, primaryColor, borderColor),
          pw.SizedBox(height: 10),
          _buildOriginalDocumentReference(creditNote, originalDoc, borderColor),
          pw.SizedBox(height: 14),
          _buildReceiverInfo(
            BillingDocument(
              folio: originalDoc.folio,
              type: originalDoc.type,
              date: originalDoc.date,
              emitter: creditNote.emitter,
              receiver: creditNote.receiver,
              items: originalDoc.items,
              netAmount: originalDoc.netAmount,
              ivaAmount: originalDoc.ivaAmount,
              totalAmount: originalDoc.totalAmount,
              paymentDays: originalDoc.paymentDays,
            ),
            primaryColor,
          ),
          pw.SizedBox(height: 14),
          _buildCreditNoteItemsTable(creditNote, primaryColor, lightGrey),
          pw.SizedBox(height: 14),
          _buildCreditNoteTotals(creditNote, primaryColor, ultraLightGrey, borderColor),
          pw.SizedBox(height: 14),
          _buildCreditNoteTedSection(creditNote, borderColor),
          pw.SizedBox(height: 10),
          _buildSignatureSection(borderColor),
          pw.SizedBox(height: 10),
          _buildDisclaimer(),
        ],
      ),
    );

    return pdf.save();
  }

  /// Header de la Nota de Crédito Electrónica.
  pw.Widget _buildCreditNoteHeader(CreditNote creditNote, pw.ImageProvider? logo, PdfColor primaryColor, PdfColor borderColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1.5),
        borderRadius: pw.BorderRadius.circular(4),
        color: const PdfColor.fromInt(0xFFFFF5F5),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (logo != null)
            pw.Container(
              width: 70,
              height: 70,
              margin: const pw.EdgeInsets.only(right: 12),
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: primaryColor, width: 0.5),
              ),
              child: pw.ClipRRect(
                horizontalRadius: 8,
                verticalRadius: 8,
                child: pw.Image(logo, fit: pw.BoxFit.contain),
              ),
            ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'NOTA DE CRÉDITO ELECTRÓNICA',
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: primaryColor),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'N° ${creditNote.folio}',
                  style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: borderColor),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'SII: 61',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Fecha de emisión: ${_formatDate(creditNote.date)}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Razón Social: ${creditNote.emitter.name}',
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: primaryColor),
                ),
                pw.Text(
                  'RUT: ${_formatRut(creditNote.emitter.rut)}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Giro: ${creditNote.emitter.giro}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Dirección: ${creditNote.emitter.address}',
                  style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                ),
                if (creditNote.emitter.city.isNotEmpty || creditNote.emitter.comuna.isNotEmpty)
                  pw.Text(
                    '${creditNote.emitter.comuna}${creditNote.emitter.comuna.isNotEmpty && creditNote.emitter.city.isNotEmpty ? ', ' : ''}${creditNote.emitter.city}',
                    style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Sección que referencia al documento original.
  pw.Widget _buildOriginalDocumentReference(CreditNote creditNote, BillingDocument originalDoc, PdfColor borderColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(4),
        color: const PdfColor.fromInt(0xFFFEFCE8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'DOCUMENTO DE REFERENCIA',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: borderColor),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                originalDoc.typeName,
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Folio: ${originalDoc.folio}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Fecha: ${_formatDate(originalDoc.date)}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Text(
                'Total: \$${_formatCurrency(originalDoc.totalAmount)}',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Motivo de la Nota de Crédito: ${creditNote.cancelReason}',
            style: pw.TextStyle(fontSize: 8, color: PdfColors.grey800, fontStyle: pw.FontStyle.italic),
          ),
        ],
      ),
    );
  }

  /// Tabla de ítems de la Nota de Crédito.
  pw.Widget _buildCreditNoteItemsTable(CreditNote creditNote, PdfColor primaryColor, PdfColor lightGrey) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 6),
          child: pw.Text(
            'DETALLE DE LA CORRECCIÓN',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: primaryColor),
          ),
        ),
        pw.Table(
          border: pw.TableBorder.all(color: lightGrey, width: 0.5),
          columnWidths: const {
            0: pw.FlexColumnWidth(0.8),
            1: pw.FlexColumnWidth(3),
            2: pw.FlexColumnWidth(0.8),
            3: pw.FlexColumnWidth(1.2),
            4: pw.FlexColumnWidth(0.8),
            5: pw.FlexColumnWidth(1.4),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: pw.BoxDecoration(color: primaryColor),
              children: [
                _tableHeaderCell('CÓD.', textColor: PdfColors.white),
                _tableHeaderCell('DESCRIPCIÓN', textColor: PdfColors.white),
                _tableHeaderCell('CANT.', textColor: PdfColors.white, align: pw.TextAlign.center),
                _tableHeaderCell('P. UNIT.', textColor: PdfColors.white, align: pw.TextAlign.right),
                _tableHeaderCell('%DESC', textColor: PdfColors.white, align: pw.TextAlign.center),
                _tableHeaderCell('VALOR', textColor: PdfColors.white, align: pw.TextAlign.right),
              ],
            ),
            // Items
            ...creditNote.items.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final bgColor = i.isEven ? null : const PdfColor.fromInt(0xFFF9FAFB);
              final lineTotal = item.quantity * item.unitPrice * (1 - item.discountPercent / 100);

              return pw.TableRow(
                decoration: bgColor != null ? pw.BoxDecoration(color: bgColor) : null,
                children: [
                  _tableCell(item.productId?.substring(0, 6) ?? ''),
                  _tableCell(item.description),
                  _tableCell('${item.quantity} ${item.unitOfMeasure}', align: pw.TextAlign.center),
                  _tableCell('\$${_formatCurrency(item.unitPrice)}', align: pw.TextAlign.right),
                  _tableCell('${item.discountPercent.toStringAsFixed(0)}%', align: pw.TextAlign.center),
                  _tableCell('\$${_formatCurrency(lineTotal)}', align: pw.TextAlign.right),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  /// Totales de la Nota de Crédito.
  pw.Widget _buildCreditNoteTotals(CreditNote creditNote, PdfColor primaryColor, PdfColor ultraLightGrey, PdfColor borderColor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: borderColor, width: 1),
        borderRadius: pw.BorderRadius.circular(4),
        color: ultraLightGrey,
      ),
      child: pw.Column(
        children: [
          _totalRow('NETO', creditNote.netAmount, primaryColor),
          pw.SizedBox(height: 4),
          _totalRow('IVA 19%', creditNote.ivaAmount, primaryColor),
          pw.Divider(color: borderColor, thickness: 1),
          _totalRow('TOTAL NOTA DE CRÉDITO', creditNote.totalAmount, borderColor, isBold: true, fontSize: 11),
        ],
      ),
    );
  }

  /// TED para Nota de Crédito.
  pw.Widget _buildCreditNoteTedSection(CreditNote creditNote, PdfColor borderColor) {
    final tedData = _buildCreditNoteTedData(creditNote);

    final pdf417 = Barcode.pdf417();
    final svg = pdf417.toSvg(tedData, width: 200, height: 80);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'TIMBRE ELECTRÓNICO SII',
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: borderColor),
        ),
        pw.SizedBox(height: 4),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: borderColor, width: 1),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                flex: 3,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DTE 61 — Nota de Crédito Electrónica',
                      style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: borderColor),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'N° ${creditNote.folio} — ${_formatDate(creditNote.date)}',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Emisor: ${_formatRut(creditNote.emitter.rut)}',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Receptor: ${creditNote.receiver.rut ?? ''}',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Total: \$${_formatCurrency(creditNote.totalAmount)}',
                      style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey700),
                    ),
                  ],
                ),
              ),
              pw.Expanded(
                flex: 2,
                child: pw.SvgImage(svg: svg),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Resolución N° 80 de 2005 Verifique documento en www.sii.cl',
          style: pw.TextStyle(fontSize: 7, color: PdfColors.grey700, fontStyle: pw.FontStyle.italic),
        ),
      ],
    );
  }

  /// Construye la cadena de datos del TED para Nota de Crédito (DTE 61).
  String _buildCreditNoteTedData(CreditNote creditNote) {
    final fechaEmision = creditNote.date.toIso8601String().split('T').first;
    final montoTotal = creditNote.totalAmount.toInt();
    final rutEmisor = creditNote.emitter.rut.replaceAll(RegExp(r'[^0-9kK]'), '').toUpperCase();

    return '61|${creditNote.folio}|$fechaEmision|$rutEmisor|${creditNote.receiver.rut ?? ''}|$montoTotal';
  }
}
