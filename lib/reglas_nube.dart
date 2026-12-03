import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lectura de las reglas compartidas. [disponible] es false si la función
/// todavía no existe en Supabase o no hay internet.
class LecturaParametros {
  const LecturaParametros({required this.disponible, required this.parametros});

  final bool disponible;
  final Map<String, dynamic> parametros;
}

bool _supabaseListo() {
  try {
    Supabase.instance.client;
    return true;
  } catch (_) {
    return false;
  }
}

Future<LecturaParametros> leerParametrosNube() async {
  if (!_supabaseListo()) {
    return const LecturaParametros(disponible: false, parametros: {});
  }
  try {
    final crudo = await Supabase.instance.client
        .rpc('leer_parametros')
        .timeout(const Duration(seconds: 8));
    final datos = crudo is String ? jsonDecode(crudo) : crudo;
    if (datos is Map) {
      return LecturaParametros(
        disponible: true,
        parametros: Map<String, dynamic>.from(datos),
      );
    }
    return const LecturaParametros(disponible: true, parametros: {});
  } catch (e) {
    debugPrint('No se leyeron los parámetros compartidos: $e');
    return const LecturaParametros(disponible: false, parametros: {});
  }
}

Future<bool> publicarParametrosNube(Map<String, dynamic> datos) async {
  if (!_supabaseListo()) return false;
  try {
    await Supabase.instance.client
        .rpc('guardar_parametros', params: {'p_datos': datos})
        .timeout(const Duration(seconds: 8));
    return true;
  } catch (e) {
    debugPrint('No se publicaron los parámetros: $e');
    return false;
  }
}

Future<List<Map<String, dynamic>>?> leerActividadNube() async {
  if (!_supabaseListo()) return null;
  try {
    final crudo = await Supabase.instance.client
        .rpc('listar_actividad_admin')
        .timeout(const Duration(seconds: 8));
    final lista = crudo is String ? jsonDecode(crudo) : crudo;
    if (lista is! List) return const [];
    return lista
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  } catch (e) {
    debugPrint('No se leyó la actividad compartida: $e');
    return null;
  }
}

Future<bool> registrarActividadNube({
  required String accion,
  required String tipo,
  required String fecha,
  required String hora,
}) async {
  if (!_supabaseListo()) return false;
  try {
    await Supabase.instance.client
        .rpc(
          'registrar_actividad_admin',
          params: {
            'p_accion': accion,
            'p_tipo': tipo,
            'p_fecha': fecha,
            'p_hora': hora,
          },
        )
        .timeout(const Duration(seconds: 8));
    return true;
  } catch (e) {
    debugPrint('No se registró la actividad compartida: $e');
    return false;
  }
}
