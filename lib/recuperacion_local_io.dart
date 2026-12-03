import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_auth_service.dart';

/// El correo de Supabase solo puede volver a http://localhost:3000.
/// En el teléfono un servicio de Android atiende esa dirección aunque
/// la app quede detrás de Gmail, y la pantalla de la clave nueva se abre
/// cuando el usuario pulsa "Abrir CrediAPP".
bool get recuperacionEnElTelefono => Platform.isAndroid;

bool receptorRecuperacionListo = false;

String? motivoFalloRecuperacion;

const _canal = MethodChannel('crediapp/recuperacion');
bool _aplicandoSesion = false;
bool _escuchando = false;
Timer? _pulso;
final _reanudar = _ReanudarRecuperacion();

class _ReanudarRecuperacion with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      reclamarSesionRecuperacion();
    }
  }
}

void _escuchar() {
  if (_escuchando) return;
  _escuchando = true;
  WidgetsBinding.instance.addObserver(_reanudar);
}

Future<bool> iniciarReceptorRecuperacion({bool esperarCorreo = false}) async {
  if (!Platform.isAndroid) return false;
  _escuchar();
  if (!esperarCorreo) {
    await reclamarSesionRecuperacion();
    return false;
  }
  motivoFalloRecuperacion = null;
  try {
    final estado = await _canal.invokeMethod<String>('mantener');
    if (estado == 'ok') {
      receptorRecuperacionListo = true;
      _pulso?.cancel();
      _pulso = Timer.periodic(const Duration(seconds: 1), (_) {
        reclamarSesionRecuperacion();
      });
      return true;
    }
    motivoFalloRecuperacion =
        'No se pudo preparar la app para recibir el enlace. Ciérrala, ábrela de nuevo y vuelve a intentarlo.';
    return false;
  } catch (_) {
    motivoFalloRecuperacion =
        'No se pudo preparar la app para recibir el enlace. Ciérrala, ábrela de nuevo y vuelve a intentarlo.';
    return false;
  }
}

Future<void> soltarRecuperacion() async {
  _pulso?.cancel();
  _pulso = null;
  receptorRecuperacionListo = false;
  if (!Platform.isAndroid) return;
  try {
    await _canal.invokeMethod<void>('soltar');
  } catch (_) {}
}

Future<void> reclamarSesionRecuperacion() async {
  if (!Platform.isAndroid || _aplicandoSesion || recuperacionPorCorreo.value)
    return;
  Map<dynamic, dynamic>? data;
  try {
    data = await _canal.invokeMapMethod<dynamic, dynamic>('tomar');
  } catch (_) {
    return;
  }
  final refresh = data?['refresh_token']?.toString() ?? '';
  if (refresh.isEmpty) return;
  final access = data?['access_token']?.toString() ?? '';
  _aplicandoSesion = true;
  try {
    await Supabase.instance.client.auth.setSession(
      refresh,
      accessToken: access.isEmpty ? null : access,
    );
    recuperacionPorCorreo.value = true;
    await soltarRecuperacion();
  } catch (_) {
    avisoAlEntrar = 'El enlace de recuperación no es válido o ya expiró.';
  } finally {
    _aplicandoSesion = false;
  }
}
