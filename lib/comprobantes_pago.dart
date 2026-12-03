import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Captura de Yape u otra foto del dinero, al entregar el préstamo o al cobrar una cuota.
class ComprobantePago {
  const ComprobantePago({
    required this.id,
    required this.prestamoId,
    required this.contenido,
    this.cuotaId,
  });

  final String id;
  final String prestamoId;
  final String? cuotaId;
  final String contenido;

  Uint8List get bytes => base64Decode(contenido);
}

bool fotoSirve(Uint8List bytes) =>
    bytes.length >= 100 && bytes.length <= 900000;

Future<void> guardarComprobanteTexto({
  required String prestamoId,
  required String contenido,
  String? cuotaId,
}) {
  return guardarComprobante(
    prestamoId: prestamoId,
    bytes: base64Decode(contenido),
    cuotaId: cuotaId,
  );
}

Future<void> guardarComprobante({
  required String prestamoId,
  required Uint8List bytes,
  String? cuotaId,
}) async {
  if (!fotoSirve(bytes)) {
    throw StateError('foto');
  }
  await Supabase.instance.client.from('comprobantes_pago').insert({
    'prestamo_id': prestamoId,
    'cuota_id': cuotaId,
    'contenido': base64Encode(bytes),
  });
}

Future<List<ComprobantePago>> leerComprobantes(String prestamoId) async {
  if (prestamoId.isEmpty) return const [];
  try {
    final filas = await Supabase.instance.client
        .from('comprobantes_pago')
        .select('id, prestamo_id, cuota_id, contenido')
        .eq('prestamo_id', prestamoId)
        .order('creado_en');
    return (filas as List)
        .map(
          (fila) => ComprobantePago(
            id: fila['id'].toString(),
            prestamoId: (fila['prestamo_id'] ?? '').toString(),
            cuotaId: fila['cuota_id']?.toString(),
            contenido: (fila['contenido'] ?? '').toString(),
          ),
        )
        .where((foto) => foto.contenido.length >= 100)
        .toList();
  } catch (_) {
    return const [];
  }
}
