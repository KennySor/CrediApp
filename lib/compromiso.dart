import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data.dart';
import 'documentos_cliente.dart';

/// Texto que ve el cliente antes de firmar con el dedo.
String textoCompromiso({
  required String prestamista,
  required String cliente,
  required String documento,
  required double monto,
  required double tasa,
  required String frecuencia,
  required Iterable<Cuota> cuotas,
  DateTime? firmadoEn,
  String codigo = '',
}) {
  final quien = prestamista.trim().isEmpty
      ? 'el prestamista'
      : prestamista.trim();
  final letras = cuotas
      .map(
        (c) =>
            'Cuota ${c.numero.toString().padLeft(2, '0')}: ${c.fecha} · ${soles(c.monto)}',
      )
      .join('\n');
  final total = cuotas.fold<double>(0, (suma, c) => suma + c.monto);
  final cierre = firmadoEn == null
      ? 'Al firmar con el dedo, esta constancia queda guardada en la cuenta.'
      : 'Firmado con el dedo en el teléfono el ${fechaHoraTexto(firmadoEn)}.';
  final lista = letras.isEmpty ? 'Sin cuotas cargadas.' : letras;
  final numero = codigo.trim().isEmpty
      ? ''
      : 'Préstamo N.º ${codigo.trim()}\n\n';
  return '''
Compromiso de pago

$numero$cliente, ${etiquetaDocumento(documento)}, deja constancia de que recibe ${soles(monto)} de $quien.

Tasa del plazo: ${tasa.toStringAsFixed(0)} %. Frecuencia: $frecuencia.

$lista

Total a devolver: ${soles(total)}.

$cierre

Este respaldo queda guardado en CrediAPP. No es un certificado digital.'''
      .trim();
}

/// Ids de préstamos que ya tienen compromiso firmado o PDF subido.
final prestamosConCompromiso = ValueNotifier<Set<String>>(<String>{});

Future<void> cargarCompromisosFirmados() async {
  try {
    final filas = await Supabase.instance.client
        .from('compromisos_prestamo')
        .select('prestamo_id');
    prestamosConCompromiso.value = {
      for (final f in (filas as List)) (f['prestamo_id'] ?? '').toString(),
    };
  } catch (e) {
    debugPrint('No se pudieron leer los compromisos: $e');
  }
}

class CompromisoGuardado {
  const CompromisoGuardado({
    required this.texto,
    required this.firmadoEn,
    this.firma = '',
    this.pdf = '',
  });

  final String texto;
  final String firma;
  final String pdf;
  final String firmadoEn;

  bool get tieneFirma => firma.length >= 100;
  bool get tienePdf => pdf.length >= 100;

  Uint8List get bytesFirma => base64Decode(firma);
  Uint8List get bytesPdf => base64Decode(pdf);
}

Future<CompromisoGuardado?> leerCompromiso(String prestamoId) async {
  final filas = await Supabase.instance.client
      .from('compromisos_prestamo')
      .select('texto, firma, archivo_pdf, firmado_en')
      .eq('prestamo_id', prestamoId)
      .order('firmado_en', ascending: false)
      .limit(1);
  final lista = filas as List;
  if (lista.isEmpty) return null;
  final fila = Map<String, dynamic>.from(lista.first as Map);
  final firma = (fila['firma'] ?? '').toString();
  final pdf = (fila['archivo_pdf'] ?? '').toString();
  if (firma.length < 100 && pdf.length < 100) return null;
  return CompromisoGuardado(
    texto: (fila['texto'] ?? '').toString(),
    firma: firma,
    pdf: pdf,
    firmadoEn: (fila['firmado_en'] ?? '').toString(),
  );
}

Future<void> guardarCompromiso({
  required String prestamoId,
  required String texto,
  Uint8List? firma,
  Uint8List? pdf,
}) async {
  if (prestamoId.isEmpty || texto.trim().length < 20) {
    throw StateError('texto');
  }
  if (firma == null && pdf == null) throw StateError('vacio');
  if (firma != null && (firma.length < 100 || firma.length > 900000)) {
    throw StateError('firma');
  }
  if (pdf != null && (pdf.length < 100 || pdf.length > 1400000)) {
    throw StateError('pdf');
  }
  await Supabase.instance.client.from('compromisos_prestamo').insert({
    'prestamo_id': prestamoId,
    'texto': texto.trim(),
    if (firma != null) 'firma': base64Encode(firma),
    if (pdf != null) 'archivo_pdf': base64Encode(pdf),
  });
  prestamosConCompromiso.value = {...prestamosConCompromiso.value, prestamoId};
}
