import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_data.dart';
import 'admin_screens.dart';
import 'screens.dart';
import 'supabase_auth_service.dart';
import 'theme.dart';
import 'widgets.dart';

// ---------------------------------------------------------------------------
// Decide a qué pantalla entra el usuario después de iniciar sesión.
// ---------------------------------------------------------------------------
//   administrador@crediapp.pe        -> panel del administrador
//   prestamista suspendido            -> pantalla "cuenta suspendida"
//   prestamista nuevo (sin ficha)     -> se registra su ficha y entra
//   prestamista activo                -> panel del prestamista
//
// La seguridad real está en Supabase (RLS): aunque alguien saltara esta
// pantalla, una cuenta suspendida no puede leer ni escribir datos.

enum Acceso { admin, prestamista, suspendido }

Future<Acceso> verificarAcceso() async {
  final db = Supabase.instance.client;
  final usuario = db.auth.currentUser;
  if (await esAdmin(usuario)) return Acceso.admin;

  try {
    final estado = (await db.rpc('mi_estado_cuenta'))?.toString();
    if (estado == 'suspendido') return Acceso.suspendido;
    if (estado == 'pendiente') {
      await db.rpc('registrar_ficha_prestamista', params: {
        'p_nombre': usuario?.userMetadata?['nombre']?.toString() ?? '',
        'p_telefono': usuario?.userMetadata?['telefono']?.toString() ?? '',
      });
    }
  } on PostgrestException catch (e) {
    if (e.message.toLowerCase().contains('suspendida')) {
      return Acceso.suspendido;
    }
    // Si el SQL aún no está ejecutado en Supabase, la app sigue como antes.
    debugPrint('No se pudo verificar el estado de la cuenta: ${e.message}');
  } catch (e) {
    debugPrint('No se pudo verificar el estado de la cuenta: $e');
  }
  return Acceso.prestamista;
}

class PuertaSesion extends StatefulWidget {
  const PuertaSesion({super.key, this.token});

  final String? token;

  @override
  State<PuertaSesion> createState() => _PuertaSesionState();
}

class _PuertaSesionState extends State<PuertaSesion> {
  late final Future<Acceso> _acceso = verificarAcceso();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Acceso>(
      future: _acceso,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: CrediColors.vino),
            ),
          );
        }
        switch (snap.data ?? Acceso.prestamista) {
          case Acceso.admin:
            return const AdminShellPage();
          case Acceso.suspendido:
            return const CuentaSuspendidaPage();
          case Acceso.prestamista:
            return ShellPage(token: widget.token);
        }
      },
    );
  }
}

class CuentaSuspendidaPage extends StatefulWidget {
  const CuentaSuspendidaPage({super.key});

  @override
  State<CuentaSuspendidaPage> createState() => _CuentaSuspendidaPageState();
}

class _CuentaSuspendidaPageState extends State<CuentaSuspendidaPage> {
  bool _saliendo = false;

  Future<void> _volver() async {
    setState(() => _saliendo = true);
    try {
      await supabaseAuthService.cerrarSesion();
    } catch (_) {
      // Aunque falle, se regresa al login.
    }
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const CircleAvatar(
                radius: 40,
                backgroundColor: Color(0xFFFEF0C7),
                child: Icon(Icons.pause_circle_outline,
                    color: Color(0xFFB54708), size: 44),
              ),
              const SizedBox(height: 18),
              const Text(
                'Tu cuenta está suspendida',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              const Text(
                'Por ahora no puedes usar CrediAPP. Tus clientes y préstamos se conservan. Comunícate con el administrador para reactivar tu cuenta.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CrediColors.muted, height: 1.4),
              ),
              const Spacer(),
              BotonVino(
                texto: 'Volver al inicio de sesión',
                cargando: _saliendo,
                onPressed: _volver,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
