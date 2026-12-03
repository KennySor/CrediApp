import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';

import 'documentos_cliente.dart';
import 'theme.dart';
import 'widgets.dart';

/// Miniatura con las dos acciones: verla en grande y guardarla en el teléfono.
class FotoGuardada extends StatelessWidget {
  const FotoGuardada({
    super.key,
    required this.bytes,
    required this.titulo,
    required this.nombreArchivo,
    this.alto = 180,
  });

  final Uint8List bytes;
  final String titulo;
  final String nombreArchivo;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _abrir(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: esPdf(bytes)
                ? Container(
                    height: alto,
                    width: double.infinity,
                    color: CrediColors.superficieAlt,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 42,
                          color: CrediColors.vino,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'PDF del documento',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  )
                : Image.memory(
                    bytes,
                    height: alto,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          ),
        ),
        Row(
          children: [
            TextButton.icon(
              onPressed: () => _abrir(context),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Ver'),
            ),
            TextButton.icon(
              onPressed: () => _guardar(context),
              icon: const Icon(Icons.download_outlined),
              label: const Text('Descargar'),
            ),
          ],
        ),
      ],
    );
  }

  void _abrir(BuildContext context) {
    if (esPdf(bytes)) {
      abrirVisorPdf(
        context,
        bytes: bytes,
        titulo: titulo,
        nombreArchivo: nombreArchivo,
      );
      return;
    }
    abrirVisorFoto(
      context,
      bytes: bytes,
      titulo: titulo,
      nombreArchivo: nombreArchivo,
    );
  }

  void _guardar(BuildContext context) {
    if (esPdf(bytes)) {
      guardarPdfEnTelefono(context, bytes, nombreArchivo);
      return;
    }
    guardarFotoEnTelefono(context, bytes, nombreArchivo);
  }
}

Future<void> abrirVisorFoto(
  BuildContext context, {
  required Uint8List bytes,
  required String titulo,
  required String nombreArchivo,
}) {
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => _VisorFoto(
        bytes: bytes,
        titulo: titulo,
        nombreArchivo: nombreArchivo,
      ),
    ),
  );
}

Future<void> guardarFotoEnTelefono(
  BuildContext context,
  Uint8List bytes,
  String nombre,
) async {
  if (kIsWeb) {
    aviso(context, 'La descarga está en el celular.');
    return;
  }
  try {
    await Gal.putImageBytes(bytes, name: nombre);
    if (context.mounted) aviso(context, 'Foto guardada en el teléfono.');
  } catch (_) {
    if (context.mounted)
      aviso(context, 'No se pudo guardar la foto. Revisa el permiso de fotos.');
  }
}

class _VisorFoto extends StatelessWidget {
  const _VisorFoto({
    required this.bytes,
    required this.titulo,
    required this.nombreArchivo,
  });

  final Uint8List bytes;
  final String titulo;
  final String nombreArchivo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          titulo,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          IconButton(
            tooltip: 'Descargar',
            onPressed: () =>
                guardarFotoEnTelefono(context, bytes, nombreArchivo),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(child: Image.memory(bytes, fit: BoxFit.contain)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Text(
              'Pellizca para ampliar. Descargar la guarda en el teléfono.',
              style: TextStyle(color: CrediColors.muted),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> abrirVisorPdf(
  BuildContext context, {
  required Uint8List bytes,
  required String titulo,
  required String nombreArchivo,
}) {
  return Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          _VisorPdf(bytes: bytes, titulo: titulo, nombreArchivo: nombreArchivo),
    ),
  );
}

Future<void> guardarPdfEnTelefono(
  BuildContext context,
  Uint8List bytes,
  String nombre,
) async {
  if (kIsWeb) {
    aviso(context, 'La descarga está en el celular.');
    return;
  }
  try {
    final ruta = await FilePicker.platform.saveFile(
      dialogTitle: 'Guardar PDF',
      fileName: nombre.endsWith('.pdf') ? nombre : '$nombre.pdf',
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (!context.mounted || ruta == null) return;
    aviso(context, 'PDF guardado en el teléfono.');
  } catch (_) {
    if (context.mounted) aviso(context, 'No se pudo guardar el PDF.');
  }
}

class _VisorPdf extends StatelessWidget {
  const _VisorPdf({
    required this.bytes,
    required this.titulo,
    required this.nombreArchivo,
  });

  final Uint8List bytes;
  final String titulo;
  final String nombreArchivo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(titulo, style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'Descargar',
            onPressed: () =>
                guardarPdfEnTelefono(context, bytes, nombreArchivo),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.picture_as_pdf_outlined,
                size: 64,
                color: CrediColors.vino,
              ),
              const SizedBox(height: 12),
              Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'El PDF quedó guardado con el cliente. Descárgalo para abrirlo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CrediColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
