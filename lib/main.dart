import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'acceso.dart';
import 'admin_data.dart';
import 'auth_url.dart';
import 'avisos_telefono.dart';
import 'data.dart';
import 'recuperacion_local.dart';
import 'screens.dart';
import 'supabase_auth_service.dart';
import 'theme.dart';

Future<void> main() async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  final enlaceInicial = urlActual() ?? Uri.base;

  await Supabase.initialize(
    url: 'https://ijlqgyvjqnrdinolekil.supabase.co',
    publishableKey: 'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG',
    authOptions: FlutterAuthClientOptions(detectSessionInUri: !kIsWeb),
  );

  if (kIsWeb && _esEnlaceDeAuth(enlaceInicial)) {
    try {
      final sesion = await Supabase.instance.client.auth.getSessionFromUrl(
        enlaceInicial,
      );
      limpiarParametrosAuth();
      final tipo = sesion.redirectType ?? '';
      if (tipo == 'recovery' || tipo == 'passwordRecovery') {
        recuperacionPorCorreo.value = true;
      }
    } on AuthException catch (e) {
      avisoAlEntrar = e.message.toLowerCase().contains('verifier')
          ? 'Abre el enlace en el mismo navegador donde pediste el correo.'
          : 'El enlace de recuperación no es válido o ya expiró.';
    } catch (_) {
      avisoAlEntrar = 'No se pudo abrir el enlace de recuperación.';
    }
  }

  await prepararAvisosTelefono();
  await iniciarReceptorRecuperacion();
  final prefs = await SharedPreferences.getInstance();
  temaOscuro.value = prefs.getBool('tema_oscuro') ?? false;
  await adminStore.cargarParametros();
  runApp(const CrediApp());
}

class PuertaApp extends StatefulWidget {
  const PuertaApp({super.key});

  @override
  State<PuertaApp> createState() => _PuertaAppState();
}

class _PuertaAppState extends State<PuertaApp> {
  Widget? _panel;

  Widget _panelSiHaySesion() {
    final correo = Supabase.instance.client.auth.currentUser?.email
        ?.trim()
        .toLowerCase();
    if (correo == null || correo.isEmpty || !supabaseAuthService.tieneSesion) {
      return const LoginPage();
    }
    return _panel ??= _abrirPanel(correo);
  }

  Widget _abrirPanel(String correo) {
    seleccionarStoreParaUsuario(correo);
    return PuertaSesion(
      token: Supabase.instance.client.auth.currentSession?.accessToken,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recuperacionPorCorreo,
      builder: (context, _) {
        if (recuperacionPorCorreo.value)
          return const NuevaClaveRecuperadaPage();
        return _panelSiHaySesion();
      },
    );
  }
}

bool _esEnlaceDeAuth(Uri uri) {
  final fragmento = Uri.splitQueryString(uri.fragment);
  bool tiene(String clave) =>
      uri.queryParameters.containsKey(clave) || fragmento.containsKey(clave);
  return tiene('code') ||
      tiene('access_token') ||
      tiene('error') ||
      tiene('error_code');
}

class CrediApp extends StatelessWidget {
  const CrediApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: Listenable.merge([recuperacionPorCorreo, temaOscuro]),
          builder: (context, _) {
            return MaterialApp(
              title: 'CrediAPP',
              debugShowCheckedModeBanner: false,
              theme: crediTheme(),
              darkTheme: crediTheme(brillo: Brightness.dark),
              themeMode: temaOscuro.value ? ThemeMode.dark : ThemeMode.light,
              home: const PuertaApp(),
            );
          },
        );
      },
    );
  }
}
