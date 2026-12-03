import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'abrir_word_stub.dart' if (dart.library.io) 'abrir_word_io.dart';
import 'compromiso.dart';
import 'data.dart';
import 'documentos_cliente.dart';
import 'docx_compromiso.dart';
import 'theme.dart';
import 'visor_foto.dart';
import 'widgets.dart';

class CompromisoPage extends StatefulWidget {
  const CompromisoPage({super.key, required this.prestamo});

  final Prestamo prestamo;

  @override
  State<CompromisoPage> createState() => _CompromisoPageState();
}

class _CompromisoPageState extends State<CompromisoPage> {
  final _firma = _FirmaPadController();
  CompromisoGuardado? _guardado;
  bool _cargando = true;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _firma.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final actual = await leerCompromiso(widget.prestamo.id);
      if (!mounted) return;
      setState(() => _guardado = actual);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'No se pudo leer el respaldo. Revisa la conexión.');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _texto({DateTime? firmadoEn}) {
    final cliente = store.clienteDe(widget.prestamo.clienteId);
    return textoCompromiso(
      prestamista: store.nombre,
      cliente: cliente.nombre,
      documento: cliente.dni,
      monto: widget.prestamo.monto,
      tasa: widget.prestamo.tasa,
      frecuencia: widget.prestamo.frecuencia,
      cuotas: widget.prestamo.cuotas,
      firmadoEn: firmadoEn,
    );
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (widget.prestamo.id.isEmpty) {
      aviso(context, 'Este préstamo todavía no tiene un identificador.');
      return;
    }
    final png = await _firma.exportar();
    if (!mounted) return;
    if (png == null) {
      aviso(context, 'Falta la firma. El cliente la traza con el dedo.');
      return;
    }
    if (_guardado != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Guardar otra firma'),
          content: const Text(
            'La firma anterior sigue guardada. Esta queda como el respaldo más reciente.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Guardar')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _guardando = true);
    try {
      final texto = _texto(firmadoEn: DateTime.now());
      await guardarCompromiso(
        prestamoId: widget.prestamo.id,
        texto: texto,
        firma: png,
        pdf: _guardado?.tienePdf == true ? _guardado!.bytesPdf : null,
      );
      _firma.limpiar();
      await _cargar();
      if (!mounted) return;
      aviso(context, 'El compromiso quedó guardado en la cuenta.');
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo guardar el respaldo. Revisa la conexión.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _abrirWord() async {
    if (_guardando) return;
    try {
      final abierto = await abrirDocx(docxDeTexto(_texto()));
      if (!mounted) return;
      if (!abierto) {
        aviso(context, 'No se pudo abrir Word en este teléfono.');
      }
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo armar el Word.');
    }
  }

  Future<void> _subirPdf() async {
    if (_guardando || widget.prestamo.id.isEmpty) return;
    setState(() => _guardando = true);
    try {
      final resultado = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        withData: true,
      );
      final bytes = resultado?.files.single.bytes;
      if (!mounted || bytes == null) return;
      if (!esPdf(bytes) || bytes.length < 100 || bytes.length > 1400000) {
        aviso(context, 'Elige un PDF de menos de 1.4 MB.');
        return;
      }
      await guardarCompromiso(
        prestamoId: widget.prestamo.id,
        texto: _texto(),
        firma: _guardado?.tieneFirma == true ? _guardado!.bytesFirma : null,
        pdf: bytes,
      );
      await _cargar();
      if (!mounted) return;
      aviso(context, 'El PDF del compromiso quedó guardado.');
    } catch (_) {
      if (mounted) aviso(context, 'No se pudo subir el PDF.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra('Compromiso'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                Text(
                  'El texto ya trae los datos del préstamo. Ábrelo en Word y sale lleno. Si lo imprimen, sube el PDF firmado.',
                  style: TextStyle(color: CrediColors.muted, height: 1.35),
                ),
                const SizedBox(height: 12),
                if (_cargando)
                  const LinearProgressIndicator(minHeight: 2)
                else if (_error != null)
                  Text(_error!, style: TextStyle(color: CrediColors.vino))
                else ...[
                  Tarjeta(child: Text(_texto(), style: const TextStyle(height: 1.4))),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _guardando ? null : _abrirWord,
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Abrir en Word'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _guardando ? null : _subirPdf,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Subir PDF'),
                  ),
                  if (_guardado?.tienePdf == true) ...[
                    const SizedBox(height: 12),
                    const Text('PDF subido', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    FotoGuardada(
                      bytes: _guardado!.bytesPdf,
                      titulo: 'PDF del compromiso',
                      nombreArchivo: 'crediapp-compromiso',
                    ),
                  ],
                  if (_guardado?.tieneFirma == true) ...[
                    const SizedBox(height: 12),
                    const Text('Firma guardada', style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    FotoGuardada(
                      bytes: _guardado!.bytesFirma,
                      titulo: 'Firma del compromiso',
                      nombreArchivo: 'crediapp-firma',
                      alto: 140,
                    ),
                  ],
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Firma con el dedo', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                _FirmaPad(controller: _firma),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _guardando ? null : _firma.limpiar,
                    child: const Text('Limpiar'),
                  ),
                ),
                BotonVino(
                  texto: _guardado == null ? 'Guardar respaldo' : 'Guardar otra firma',
                  cargando: _guardando,
                  onPressed: _guardando || _cargando || _error != null ? null : _guardar,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FirmaPadController extends ChangeNotifier {
  final trazos = <List<Offset>>[];
  Size _tamano = const Size(320, 180);

  void fijarTamano(Size tamano) {
    if (tamano.width < 10 || tamano.height < 10) return;
    _tamano = tamano;
  }

  void iniciar(Offset punto) {
    trazos.add([punto]);
    notifyListeners();
  }

  void seguir(Offset punto) {
    if (trazos.isEmpty) return;
    trazos.last.add(punto);
    notifyListeners();
  }

  void limpiar() {
    trazos.clear();
    notifyListeners();
  }

  Future<Uint8List?> exportar() async {
    final puntos = trazos.fold<int>(0, (n, trazo) => n + trazo.length);
    if (puntos < 8) return null;
    const escala = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(escala, escala);
    canvas.drawRect(
      Offset.zero & _tamano,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final lapiz = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final trazo in trazos) {
      if (trazo.isEmpty) continue;
      final camino = Path()..moveTo(trazo.first.dx, trazo.first.dy);
      for (final punto in trazo.skip(1)) {
        camino.lineTo(punto.dx, punto.dy);
      }
      canvas.drawPath(camino, lapiz);
    }
    final imagen = await recorder.endRecording().toImage(
          (_tamano.width * escala).ceil(),
          (_tamano.height * escala).ceil(),
        );
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    return datos?.buffer.asUint8List();
  }
}

class _FirmaPad extends StatelessWidget {
  const _FirmaPad({required this.controller});

  final _FirmaPadController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, limites) {
          final tamano = Size(limites.maxWidth, 180);
          controller.fijarTamano(tamano);
          return GestureDetector(
            onPanStart: (d) => controller.iniciar(d.localPosition),
            onPanUpdate: (d) => controller.seguir(d.localPosition),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD8DCE3)),
              ),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: CustomPaint(
                  painter: _FirmaPainter(controller.trazos),
                  child: controller.trazos.isEmpty
                      ? Center(
                          child: Text(
                            'Firme aquí',
                            style: TextStyle(color: CrediColors.muted),
                          ),
                        )
                      : const SizedBox.expand(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FirmaPainter extends CustomPainter {
  _FirmaPainter(this.trazos);

  final List<List<Offset>> trazos;

  @override
  void paint(Canvas canvas, Size size) {
    final lapiz = Paint()
      ..color = const Color(0xFF1A1A1A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final trazo in trazos) {
      if (trazo.isEmpty) continue;
      final camino = Path()..moveTo(trazo.first.dx, trazo.first.dy);
      for (final punto in trazo.skip(1)) {
        camino.lineTo(punto.dx, punto.dy);
      }
      canvas.drawPath(camino, lapiz);
    }
  }

  @override
  bool shouldRepaint(covariant _FirmaPainter oldDelegate) => true;
}
