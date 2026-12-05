import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data.dart';
import 'documentos_cliente.dart';
import 'validaciones.dart';

const _assetPlantilla =
    'assets/plantillas/declaracion_jurada_marcadores.docx';

/// Clientes que ya tienen PDF de declaración jurada subido.
final clientesConDeclaracion = ValueNotifier<Set<String>>(<String>{});

/// null si nombre, documento y dirección alcanzan para generar el DOCX.
String? errorListoParaDeclaracion({
  required String nombre,
  required String documento,
  required String tipoDocumento,
  required String direccion,
}) {
  final errNombre = vNombre(nombre);
  if (errNombre != null) return errNombre;
  final errDoc = validarNumeroDocumento(tipoDocumento, documento);
  if (errDoc != null) return errDoc;
  final errDir = errorDireccion(direccion);
  if (errDir != null) return errDir;
  return null;
}

/// null si el PDF firmado sirve para completar el alta del cliente.
String? errorPdfDeclaracionParaAlta(Uint8List? pdf) {
  if (pdf == null) {
    return 'Sube el PDF firmado de la declaración jurada para dar de alta al cliente.';
  }
  if (!esPdf(pdf) || pdf.length < 100 || pdf.length > 1400000) {
    return 'El PDF firmado debe ser un archivo válido de menos de 1.4 MB.';
  }
  return null;
}

String lugarFechaDeclaracion([DateTime? ahora]) {
  final d = ahora ?? DateTime.now();
  return 'Lima, ${fechaTexto(d)}';
}

String _escaparXml(String texto) => texto
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Rellena la plantilla DOCX con los datos del cliente.
Future<Uint8List> generarDocxDeclaracion({
  required String nombre,
  required String documento,
  required String direccion,
  String tipoDocumento = 'dni',
  DateTime? ahora,
}) async {
  final error = errorListoParaDeclaracion(
    nombre: nombre,
    documento: documento,
    tipoDocumento: tipoDocumento,
    direccion: direccion,
  );
  if (error != null) throw StateError(error);

  final bytes = await rootBundle.load(_assetPlantilla);
  final archivo = ZipDecoder().decodeBytes(bytes.buffer.asUint8List());
  final salida = Archive();
  final reemplazos = <String, String>{
    '{{NOMBRE}}': _escaparXml(nombre.trim()),
    '{{DOCUMENTO}}': _escaparXml(documento.trim()),
    '{{DIRECCION}}': _escaparXml(direccion.trim()),
    '{{LUGAR_FECHA}}': _escaparXml(lugarFechaDeclaracion(ahora)),
  };

  for (final entry in archivo) {
    if (!entry.isFile) {
      final dir = ArchiveFile(entry.name, 0, <int>[])..isFile = false;
      salida.add(dir);
      continue;
    }
    if (entry.name == 'word/document.xml') {
      var xml = utf8.decode(entry.content);
      reemplazos.forEach((marca, valor) {
        xml = xml.replaceAll(marca, valor);
      });
      final datos = utf8.encode(xml);
      salida.add(ArchiveFile.bytes(entry.name, datos));
    } else {
      salida.add(ArchiveFile.bytes(entry.name, entry.content));
    }
  }

  return ZipEncoder().encodeBytes(salida);
}

class DeclaracionJuradaGuardada {
  const DeclaracionJuradaGuardada({
    required this.id,
    required this.pdf,
    this.creadoEn = '',
  });

  final String id;
  final String pdf;
  final String creadoEn;

  bool get tienePdf => pdf.length >= 100;
  Uint8List get bytesPdf => base64Decode(pdf);
}

Future<void> cargarDeclaracionesFirmadas() async {
  try {
    final filas = await Supabase.instance.client
        .from('declaraciones_juradas_cliente')
        .select('cliente_id');
    clientesConDeclaracion.value = {
      for (final f in (filas as List)) (f['cliente_id'] ?? '').toString(),
    };
  } catch (e) {
    debugPrint('No se pudieron leer las declaraciones juradas: $e');
  }
}

bool clienteTieneDeclaracion(String clienteId) =>
    clientesConDeclaracion.value.contains(clienteId);

String? errorDeclaracionJurada(String clienteId) {
  if (clienteId.isEmpty) return null;
  if (clienteTieneDeclaracion(clienteId)) return null;
  return 'Falta subir el PDF firmado de la declaración jurada de este cliente.';
}

Future<DeclaracionJuradaGuardada?> leerDeclaracionJurada(
  String clienteId,
) async {
  if (clienteId.isEmpty) return null;
  final filas = await Supabase.instance.client
      .from('declaraciones_juradas_cliente')
      .select('id, archivo_pdf, creado_en')
      .eq('cliente_id', clienteId)
      .limit(1);
  final lista = filas as List;
  if (lista.isEmpty) return null;
  final fila = Map<String, dynamic>.from(lista.first as Map);
  final pdf = (fila['archivo_pdf'] ?? '').toString();
  if (pdf.length < 100) return null;
  return DeclaracionJuradaGuardada(
    id: fila['id'].toString(),
    pdf: pdf,
    creadoEn: (fila['creado_en'] ?? '').toString(),
  );
}

Future<void> guardarDeclaracionJuradaPdf({
  required String clienteId,
  required Uint8List pdf,
}) async {
  if (clienteId.isEmpty) throw StateError('cliente');
  if (!esPdf(pdf) || pdf.length < 100 || pdf.length > 1400000) {
    throw StateError('pdf');
  }
  final contenido = base64Encode(pdf);
  final existente = await leerDeclaracionJurada(clienteId);
  if (existente == null) {
    await Supabase.instance.client.from('declaraciones_juradas_cliente').insert({
      'cliente_id': clienteId,
      'archivo_pdf': contenido,
    });
  } else {
    await Supabase.instance.client
        .from('declaraciones_juradas_cliente')
        .update({'archivo_pdf': contenido})
        .eq('cliente_id', clienteId);
  }
  clientesConDeclaracion.value = {
    ...clientesConDeclaracion.value,
    clienteId,
  };
}

Future<DeclaracionJuradaGuardada?> leerDeclaracionJuradaAdmin(
  String clienteId,
) async {
  final r = await Supabase.instance.client.rpc(
    'declaracion_jurada_admin',
    params: {'p_cliente_id': clienteId},
  );
  if (r == null || r is! Map) return null;
  final pdf = (r['archivo_pdf'] ?? '').toString();
  if (pdf.length < 100) return null;
  return DeclaracionJuradaGuardada(
    id: (r['id'] ?? '').toString(),
    pdf: pdf,
    creadoEn: (r['creado_en'] ?? '').toString(),
  );
}
