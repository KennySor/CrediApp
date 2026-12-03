import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

/// Lo que se pudo comprobar en la foto del documento.
enum EstadoFotoDocumento {
  /// El número de la foto es el que escribieron.
  coincide,

  /// En la foto hay otro número de documento distinto al escrito.
  noCoincide,

  /// No se encontró ningún número de documento (foto borrosa, con reflejo o cortada).
  ilegible,
}

class LecturaDocumento {
  const LecturaDocumento({required this.estado, required this.nombreCoincide});

  final EstadoFotoDocumento estado;

  /// Al menos dos palabras del nombre escrito aparecen en la foto.
  final bool nombreCoincide;
}

String _limpiar(String texto) {
  const de = 'ÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
  const a = 'AAAAEEEEIIIIOOOOUUUUN';
  var salida = texto.toUpperCase();
  for (var i = 0; i < de.length; i++) {
    salida = salida.replaceAll(de[i], a[i]);
  }
  return salida;
}

/// Compara el texto que el OCR leyó con el documento y el nombre escritos.
/// No lee nada por sí misma: así se puede probar sin cámara.
LecturaDocumento analizarTextoDocumento({
  required String texto,
  required String documento,
  required String nombre,
}) {
  final limpio = _limpiar(texto);
  // "6142 2510" o "6142.2510" se leen como un solo número.
  final compacto = limpio.replaceAllMapped(
    RegExp(r'(?<=\d)[ .](?=\d)'),
    (_) => '',
  );
  final objetivo = _limpiar(documento.trim());

  final escapado = RegExp.escape(objetivo);
  final coincide =
      objetivo.isNotEmpty &&
      RegExp('(?<![0-9A-Z])$escapado(?![0-9A-Z])').hasMatch(compacto);

  final otros = RegExp(
    r'(?<!\d)\d{8}(?!\d)',
  ).allMatches(compacto).map((m) => m.group(0)!).where((n) => n != objetivo);

  final palabras = _limpiar(
    nombre,
  ).split(RegExp(r'[^A-Z]+')).where((p) => p.length >= 3).toSet();
  final halladas = palabras.where(limpio.contains).length;
  final nombreOk =
      palabras.isNotEmpty &&
      halladas >= (palabras.length < 2 ? palabras.length : 2);

  return LecturaDocumento(
    estado: coincide
        ? EstadoFotoDocumento.coincide
        : otros.isNotEmpty
        ? EstadoFotoDocumento.noCoincide
        : EstadoFotoDocumento.ilegible,
    nombreCoincide: nombreOk,
  );
}

/// Texto de varias fotos: el resultado final es el mejor de todas
/// (la parte de atrás del DNI no trae el número, y no debe pesar en contra).
LecturaDocumento mejorLectura(List<LecturaDocumento> lecturas) {
  if (lecturas.isEmpty) {
    return const LecturaDocumento(
      estado: EstadoFotoDocumento.ilegible,
      nombreCoincide: false,
    );
  }
  final coincide = lecturas.where(
    (l) => l.estado == EstadoFotoDocumento.coincide,
  );
  final nombre = lecturas.any((l) => l.nombreCoincide);
  if (coincide.isNotEmpty) {
    return LecturaDocumento(
      estado: EstadoFotoDocumento.coincide,
      nombreCoincide: nombre,
    );
  }
  final otro = lecturas.any((l) => l.estado == EstadoFotoDocumento.noCoincide);
  return LecturaDocumento(
    estado: otro
        ? EstadoFotoDocumento.noCoincide
        : EstadoFotoDocumento.ilegible,
    nombreCoincide: nombre,
  );
}

/// Mensaje para el prestamista cuando la foto no sirve; null si está bien.
String? errorFotoDocumento(LecturaDocumento lectura) {
  switch (lectura.estado) {
    case EstadoFotoDocumento.coincide:
      return null;
    case EstadoFotoDocumento.noCoincide:
      return 'El número que sale en la foto no es el que escribiste. '
          'Revisa el número o sube la foto del documento correcto.';
    case EstadoFotoDocumento.ilegible:
      return 'No pude leer el número del documento en la foto. '
          'Tómala de nuevo con buena luz, sin reflejos y con el documento completo.';
  }
}

/// Lee el texto de una foto con ML Kit. Se hace en el teléfono: la foto no
/// sale a ningún servidor ni cuesta nada.
Future<String> leerTextoDeFoto(Uint8List bytes) async {
  if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) {
    throw UnsupportedError('La lectura de fotos solo existe en el teléfono');
  }
  final carpeta = await getTemporaryDirectory();
  final archivo = File(
    '${carpeta.path}/doc_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
  );
  await archivo.writeAsBytes(bytes, flush: true);
  final lector = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final resultado = await lector.processImage(
      InputImage.fromFilePath(archivo.path),
    );
    return resultado.text;
  } finally {
    await lector.close();
    if (await archivo.exists()) await archivo.delete();
  }
}

/// Resultado de revisar las fotos antes de guardar un cliente.
class ResultadoRevisionFotos {
  const ResultadoRevisionFotos({this.bloqueo, this.coincide = false});

  /// Mensaje si hay que frenar el guardado (la foto muestra otro número).
  final String? bloqueo;

  /// La foto muestra el número escrito: el cliente se verifica solo.
  final bool coincide;
}

/// Revisa todas las fotos. Si una muestra otro número, bloquea. Si no se pudo
/// leer (borrosa, reflejo, falla del teléfono), no bloquea: el cliente se
/// guarda como pendiente y el administrador lo revisa.
Future<ResultadoRevisionFotos> revisarFotosDocumento({
  required List<Uint8List> fotos,
  required String documento,
  required String nombre,
  Future<String> Function(Uint8List) lector = leerTextoDeFoto,
}) async {
  final lecturas = <LecturaDocumento>[];
  for (final foto in fotos) {
    try {
      final texto = await lector(foto);
      lecturas.add(
        analizarTextoDocumento(
          texto: texto,
          documento: documento,
          nombre: nombre,
        ),
      );
    } catch (e) {
      debugPrint('No se pudo leer la foto del documento: $e');
      return const ResultadoRevisionFotos();
    }
  }
  final mejor = mejorLectura(lecturas);
  if (mejor.estado == EstadoFotoDocumento.noCoincide) {
    return ResultadoRevisionFotos(bloqueo: errorFotoDocumento(mejor));
  }
  return ResultadoRevisionFotos(
    coincide: mejor.estado == EstadoFotoDocumento.coincide,
  );
}
