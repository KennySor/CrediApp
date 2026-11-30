
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_url.dart';

/// Pantalla de nueva contraseña después de abrir el botón del correo.
final recuperacionPorCorreo = ValueNotifier<bool>(false);

/// Aviso que el login muestra una sola vez.
String? avisoAlEntrar;

const _supabaseUrl = 'https://ijlqgyvjqnrdinolekil.supabase.co';
const _supabaseKey = 'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG';

/// Autenticación real en la nube mediante Supabase.
/// Se mantiene separado de AuthService para conservar las pruebas existentes.
class SupabaseAuthService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Usuario que tiene la sesión abierta actualmente.
  User? get usuarioActual => _client.auth.currentUser;

  /// Comprueba si existe una sesión activa.
  bool get tieneSesion => _client.auth.currentSession != null;

  /// Registra una cuenta nueva en Supabase Auth.
  Future<AuthResponse> registrar({
    required String nombre,
    required String correo,
    required String telefono,
    required String clave,
  }) {
    return _client.auth.signUp(
      email: correo.trim().toLowerCase(),
      password: clave,
      data: {
        'nombre': nombre.trim(),
        'telefono': telefono.trim(),
      },
    );
  }

  /// Inicia sesión con las credenciales de Supabase.
  Future<AuthResponse> iniciarSesion({
    required String correo,
    required String clave,
  }) {
    return _client.auth.signInWithPassword(
      email: correo.trim().toLowerCase(),
      password: clave,
    );
  }

  /// Cierra la sesión real de Supabase.
  Future<void> cerrarSesion() {
    return _client.auth.signOut();
  }

  /// Verifica la contraseña actual contra Supabase Auth.
  /// No compara contra la clave local del prototipo.
  Future<void> verificarClaveActual({
    required String correo,
    required String clave,
  }) async {
    await _client.auth.signInWithPassword(
      email: correo.trim().toLowerCase(),
      password: clave,
    );
  }

  /// Actualiza la contraseña de la cuenta autenticada.
  Future<UserResponse> actualizarClave(String nuevaClave) {
    return _client.auth.updateUser(
      UserAttributes(password: nuevaClave),
    );
  }

  /// Solicita el cambio de correo. Supabase envía un enlace de confirmación
  /// según la configuración de Auth y sus plantillas de correo.
  Future<UserResponse> solicitarCambioCorreo(String nuevoCorreo) {
    return _client.auth.updateUser(
      UserAttributes(email: nuevoCorreo.trim().toLowerCase()),
    );
  }

  /// Dirección a la que Supabase devuelve el correo. Es la Site URL del proyecto.
  static const retornoRecuperacion = 'http://localhost:3000';

  /// En la web, el correo vuelve a la misma dirección donde está abierta la app
  /// (por ejemplo http://localhost:52814 con `flutter run -d chrome`).
  /// Supabase solo la acepta si está en Authentication > URL Configuration >
  /// Redirect URLs (ej. `http://localhost:*/**`); si no, usa la Site URL
  /// (http://localhost:3000). En la APK se mantiene http://localhost:3000.
  static String get destinoRecuperacion {
    final origen = kIsWeb ? origenRecuperacion() : null;
    return (origen == null || origen.isEmpty) ? retornoRecuperacion : origen;
  }

  /// Pide el correo sin PKCE, para que el botón traiga la sesión a CrediAPP.
  Future<void> recuperarClave(String correo) async {
    final destino = correo.trim().toLowerCase();
    final uri = Uri.parse('$_supabaseUrl/auth/v1/recover').replace(
      queryParameters: {'redirect_to': destinoRecuperacion},
    );
    final respuesta = await http.post(
      uri,
      headers: const {
        'apikey': _supabaseKey,
        'Authorization': 'Bearer $_supabaseKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'email': destino}),
    );
    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) return;

    var mensaje = 'No se pudo enviar el correo de verificación.';
    try {
      final data = jsonDecode(respuesta.body);
      if (data is Map) {
        final texto = data['msg'] ?? data['message'] ?? data['error_description'];
        if (texto != null && texto.toString().trim().isNotEmpty) {
          mensaje = texto.toString();
        }
      }
    } catch (_) {}
    throw AuthException(mensaje);
  }
}

/// Instancia compartida para las pantallas de CrediAPP.
final supabaseAuthService = SupabaseAuthService();
