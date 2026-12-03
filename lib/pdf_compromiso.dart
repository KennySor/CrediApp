import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Arma el PDF del compromiso. Si ya hay firma, va al pie; si no, deja la
/// línea para firmar a mano después de imprimir.
Future<Uint8List> pdfDeCompromiso({
  required String texto,
  Uint8List? firma,
  String titulo = 'Compromiso de pago',
}) async {
  final normal = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
  );
  final negrita = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Bold.ttf'),
  );
  final doc = pw.Document(title: titulo, author: 'CrediAPP');
  final lineas = texto.trim().split('\n');
  final primera = lineas.isEmpty ? titulo : lineas.first;
  final cuerpo = lineas.skip(1).join('\n').trim();

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(48, 52, 48, 52),
      theme: pw.ThemeData.withFont(base: normal, bold: negrita),
      build: (contexto) => [
        pw.Text(primera, style: pw.TextStyle(font: negrita, fontSize: 20)),
        pw.SizedBox(height: 14),
        pw.Text(
          cuerpo,
          style: const pw.TextStyle(fontSize: 11.5, lineSpacing: 4),
        ),
        pw.SizedBox(height: 44),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _bloqueFirma('Firma del cliente', imagen: firma),
            _bloqueFirma('Firma del prestamista'),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

pw.Widget _bloqueFirma(String rotulo, {Uint8List? imagen}) {
  return pw.SizedBox(
    width: 210,
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          height: 64,
          child: imagen == null
              ? pw.SizedBox()
              : pw.Image(pw.MemoryImage(imagen), fit: pw.BoxFit.contain),
        ),
        pw.Container(height: 1, color: PdfColors.grey700),
        pw.SizedBox(height: 4),
        pw.Text(
          rotulo,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
      ],
    ),
  );
}

/// Abre el diálogo del sistema: imprimir, o "Guardar como PDF" / compartir.
Future<void> imprimirCompromiso({
  required String texto,
  Uint8List? firma,
  String nombre = 'compromiso-crediapp',
}) async {
  final bytes = await pdfDeCompromiso(texto: texto, firma: firma);
  await Printing.layoutPdf(name: nombre, onLayout: (_) async => bytes);
}
