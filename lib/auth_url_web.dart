import 'package:web/web.dart';

String? origenRecuperacion() => window.location.origin;

/// Incluye el código o el token que Supabase deja en la dirección al volver del correo.
Uri? urlActual() => Uri.parse(window.location.href);

void limpiarParametrosAuth() {
  final actual = Uri.parse(window.location.href);
  final params = Map<String, String>.from(actual.queryParameters);
  const quitar = {
    'code',
    'access_token',
    'refresh_token',
    'expires_in',
    'expires_at',
    'token_type',
    'type',
    'error',
    'error_code',
    'error_description',
    'provider_token',
    'provider_refresh_token',
  };
  params.removeWhere((clave, _) => quitar.contains(clave));
  final limpio = actual.replace(queryParameters: params, fragment: '');
  window.history.replaceState(null, '', limpio.toString());
}
