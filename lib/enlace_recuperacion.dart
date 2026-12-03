import 'package:http/http.dart' as http;

/// Tokens que trae el botón del correo de recuperación.
class TokensRecuperacion {
  const TokensRecuperacion({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;
}

final _urlEnTexto = RegExp(r'https?://[^\s<>"\]]+');

/// Saca access_token y refresh_token de un fragmento `#access_token=...`.
TokensRecuperacion? tokensDeFragmento(String fragmento) {
  final limpio = fragmento.startsWith('#') ? fragmento.substring(1) : fragmento;
  if (limpio.isEmpty) return null;
  final params = Uri.splitQueryString(limpio.replaceAll('&amp;', '&'));
  final access = params['access_token'] ?? '';
  final refresh = params['refresh_token'] ?? '';
  if (access.isEmpty || refresh.isEmpty) return null;
  return TokensRecuperacion(accessToken: access, refreshToken: refresh);
}

/// Lee el enlace que la persona copió del correo, sin abrirlo en otro navegador.
///
/// Si el enlace ya trae los tokens, los devuelve. Si es el botón de Supabase,
/// pide la redirección y lee los tokens del encabezado Location, sin seguirla.
Future<TokensRecuperacion?> tokensDeEnlacePegado(
  String texto, {
  Future<String?> Function(Uri url)? leerUbicacion,
}) async {
  final crudo = texto.trim().replaceAll('&amp;', '&');
  if (crudo.isEmpty) return null;
  final hallado = _urlEnTexto.firstMatch(crudo);
  final candidato = hallado?.group(0) ?? crudo;
  final uri = Uri.tryParse(candidato);
  if (uri == null || !uri.hasScheme) return null;

  final directos = tokensDeFragmento(uri.fragment);
  if (directos != null) return directos;
  final enQuery = TokensRecuperacion(
    accessToken: uri.queryParameters['access_token'] ?? '',
    refreshToken: uri.queryParameters['refresh_token'] ?? '',
  );
  if (enQuery.accessToken.isNotEmpty && enQuery.refreshToken.isNotEmpty) {
    return enQuery;
  }

  final host = uri.host.toLowerCase();
  final permitido =
      host.endsWith('supabase.co') ||
      host == 'localhost' ||
      host == '127.0.0.1';
  if (!permitido) return null;

  final ubicacion = await (leerUbicacion ?? _ubicacionSinSeguir)(uri);
  if (ubicacion == null || ubicacion.isEmpty) return null;
  final destino = Uri.tryParse(ubicacion);
  if (destino == null) return tokensDeFragmento(ubicacion);
  return tokensDeFragmento(
    destino.fragment.isNotEmpty ? destino.fragment : ubicacion,
  );
}

Future<String?> _ubicacionSinSeguir(Uri url) async {
  final cliente = http.Client();
  try {
    final peticion = http.Request('GET', url);
    peticion.followRedirects = false;
    final respuesta = await cliente
        .send(peticion)
        .timeout(const Duration(seconds: 20));
    return respuesta.headers['location'];
  } finally {
    cliente.close();
  }
}
