import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_auth_service.dart';

/// El correo de Supabase solo puede volver a http://localhost:3000.
/// En el teléfono esa dirección es el propio aparato, así que la APK la atiende
/// y abre la pantalla de la contraseña nueva.
bool get recuperacionEnElTelefono => Platform.isAndroid;

bool receptorRecuperacionListo = false;

HttpServer? _v4;
HttpServer? _v6;
bool _aplicandoSesion = false;

Future<bool> iniciarReceptorRecuperacion() async {
  if (!Platform.isAndroid) return false;
  if (receptorRecuperacionListo) return true;
  try {
    _v4 ??= await HttpServer.bind(InternetAddress.loopbackIPv4, 3000);
    _v4!.listen(_atender);
    try {
      _v6 ??= await HttpServer.bind(InternetAddress.loopbackIPv6, 3000);
      _v6!.listen(_atender);
    } catch (_) {}
    receptorRecuperacionListo = true;
    return true;
  } catch (_) {
    return receptorRecuperacionListo;
  }
}

Future<void> _atender(HttpRequest request) async {
  try {
    if (request.method == 'POST' && request.uri.path == '/sesion') {
      await _guardarSesion(request);
      return;
    }
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.html
      ..write(_pagina);
    await request.response.close();
  } catch (_) {
    try {
      await request.response.close();
    } catch (_) {}
  }
}

Future<void> _guardarSesion(HttpRequest request) async {
  final cuerpo = await utf8.decoder.bind(request).join();
  String refresh = '';
  String access = '';
  try {
    final data = jsonDecode(cuerpo);
    if (data is Map) {
      refresh = data['refresh_token']?.toString() ?? '';
      access = data['access_token']?.toString() ?? '';
    }
  } catch (_) {}

  if (refresh.isEmpty) {
    request.response.statusCode = HttpStatus.badRequest;
    await request.response.close();
    return;
  }
  if (_aplicandoSesion || recuperacionPorCorreo.value) {
    request.response.statusCode = HttpStatus.noContent;
    await request.response.close();
    return;
  }

  _aplicandoSesion = true;
  try {
    await Supabase.instance.client.auth.setSession(
      refresh,
      accessToken: access.isEmpty ? null : access,
    );
    recuperacionPorCorreo.value = true;
    request.response.statusCode = HttpStatus.noContent;
  } catch (_) {
    avisoAlEntrar = 'El enlace de recuperación no es válido o ya expiró.';
    request.response.statusCode = HttpStatus.badRequest;
  } finally {
    _aplicandoSesion = false;
    await request.response.close();
  }
}

const _pagina = '''
<!doctype html>
<html lang="es">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CrediAPP</title>
<body style="margin:0;font-family:sans-serif;background:#f6f4f5;color:#1f2937">
  <main style="max-width:420px;margin:48px auto;padding:24px">
    <p id="mensaje" style="font-size:18px;line-height:1.45">Comprobando el enlace…</p>
    <a id="volver" href="crediapp://recuperar" style="display:none;margin-top:20px;background:#8E1D3C;color:#fff;text-decoration:none;padding:14px 18px;border-radius:12px;font-weight:700">Volver a CrediAPP</a>
  </main>
  <script>
    const mensaje = document.getElementById('mensaje');
    const volver = document.getElementById('volver');
    const datos = new URLSearchParams(location.hash.replace(/^#/, ''));
    const refresh = datos.get('refresh_token') || '';
    const access = datos.get('access_token') || '';
    const tipo = datos.get('type') || '';
    function listo() {
      mensaje.textContent = 'Enlace verificado. Vuelve a CrediAPP para elegir tu nueva contraseña.';
      volver.style.display = 'inline-block';
      location.href = 'crediapp://recuperar';
    }
    if (!refresh || (tipo && tipo !== 'recovery')) {
      mensaje.textContent = 'Este enlace ya se usó o no sirve para cambiar la contraseña. Pide otro desde CrediAPP, con la app abierta.';
    } else {
      fetch('/sesion', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh_token: refresh, access_token: access })
      }).then((respuesta) => {
        if (respuesta.ok) listo();
        else mensaje.textContent = 'No se pudo comprobar el enlace. Pide otro correo desde CrediAPP.';
      }).catch(() => {
        mensaje.textContent = 'No se pudo comprobar el enlace. Vuelve a CrediAPP y pide otro correo.';
      });
    }
  </script>
</body>
</html>
''';
