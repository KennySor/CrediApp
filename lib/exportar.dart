import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'widgets.dart';

/// Guarda un archivo que Excel abre directo. Pregunta dónde dejarlo.
Future<void> guardarArchivoExcel(
  BuildContext context,
  String nombre,
  String contenido,
) async {
  if (kIsWeb) {
    aviso(context, 'Guardar el archivo está disponible en el celular.');
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  try {
    final ruta = await FilePicker.platform.saveFile(
      dialogTitle: 'Guardar para Excel',
      fileName: nombre.endsWith('.csv') ? nombre : '$nombre.csv',
      bytes: Uint8List.fromList(utf8.encode(contenido)),
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );
    if (ruta == null) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Archivo guardado. Ábrelo con Excel o Google Sheets.'),
      ),
    );
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('No se pudo guardar el archivo.')),
    );
  }
}
