import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data.dart';
import 'theme.dart';
import 'widgets.dart';
import 'supabase_auth_service.dart';

class SeguridadPage extends StatelessWidget {
  const SeguridadPage({super.key});

  Widget _opcion(BuildContext context, IconData icono, String titulo, String sub, Widget destino) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => destino)),
        child: Row(children: [
          Icon(icono, color: CrediColors.vino),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(sub, style: const TextStyle(color: CrediColors.muted, fontSize: 12)),
          ])),
          const Icon(Icons.chevron_right),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: barra('Seguridad'),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      _opcion(context, Icons.lock_reset, 'Cambiar contraseña',
        'Verifica tu contraseña actual', const CambiarClavePage()),
      _opcion(context, Icons.alternate_email, 'Cambiar correo electrónico',
        'Confirma el cambio desde el nuevo correo', const CambiarCorreoPage()),
    ]),
  );
}

class CambiarClavePage extends StatefulWidget {
  const CambiarClavePage({super.key});
  @override
  State<CambiarClavePage> createState() => _CambiarClavePageState();
}

class _CambiarClavePageState extends State<CambiarClavePage> {
  final _form = GlobalKey<FormState>();
  final actual = TextEditingController();
  final nueva = TextEditingController();
  final repite = TextEditingController();
  bool ver = false;
  bool cargando = false;
  int intentos = 0;
  int segundos = 0;

  int _fuerza(String v) {
    var s = 0;
    if (v.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(v)) s++;
    if (RegExp(r'\d').hasMatch(v)) s++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(v)) s++;
    return s;
  }

  Future<void> _guardar() async {
    if (cargando || segundos > 0 || !_form.currentState!.validate()) return;
    final correo = Supabase.instance.client.auth.currentUser?.email;
    if (correo == null || correo.isEmpty) {
      aviso(context, 'No se encontró una cuenta autenticada.');
      return;
    }
    setState(() => cargando = true);
    try {
      await supabaseAuthService.verificarClaveActual(correo: correo, clave: actual.text);
      await supabaseAuthService.actualizarClave(nueva.text);
      if (!mounted) return;
      setState(() { cargando = false; intentos = 0; });
      aviso(context, 'Contraseña actualizada correctamente.');
      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;
      final esClave = e.statusCode == '400' || e.statusCode == '401';
      setState(() {
        cargando = false;
        if (esClave) intentos++;
      });
      if (esClave && intentos >= 5) {
        setState(() => segundos = 30);
        Future.doWhile(() async {
          await Future.delayed(const Duration(seconds: 1));
          if (!mounted) return false;
          if (segundos <= 1) {
            setState(() => segundos = 0);
            return false;
          }
          setState(() => segundos--);
          return true;
        });
        aviso(context, 'Demasiados intentos. Bloqueado durante 30 segundos.');
      } else {
        aviso(context, esClave ? 'La contraseña actual es incorrecta.' : 'No se pudo actualizar la contraseña: ${e.message}');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => cargando = false);
      aviso(context, 'Error de conexión. Inténtalo nuevamente.');
    }
  }

  @override
  void dispose() { actual.dispose(); nueva.dispose(); repite.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final f = _fuerza(nueva.text);
    const colores = [Colors.grey, Colors.red, Colors.orange, Colors.amber, CrediColors.verde];
    const textos = ['', 'Débil', 'Regular', 'Buena', 'Fuerte'];
    final ojo = IconButton(icon: Icon(ver ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => ver = !ver));
    return Scaffold(
      appBar: barra('Cambiar contraseña'),
      body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
        Campo(label: 'Contraseña actual', controller: actual, obscure: !ver, suffixIcon: ojo,
          validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu contraseña actual' : null),
        Campo(label: 'Nueva contraseña', controller: nueva, obscure: !ver,
          onChanged: (_) => setState(() {}),
          validator: (v) => vClaveNueva(v) ?? (v == actual.text ? 'Debe ser distinta a la actual' : null)),
        if (nueva.text.isNotEmpty) ...[
          LinearProgressIndicator(value: f / 4, color: colores[f], backgroundColor: const Color(0xFFE5E7EB)),
          const SizedBox(height: 4),
          Text('Seguridad: ${textos[f]}', style: const TextStyle(color: CrediColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
        ],
        Campo(label: 'Confirmar nueva contraseña', controller: repite, obscure: !ver,
          validator: (v) => v != nueva.text ? 'Las contraseñas no coinciden' : null),
        BotonVino(texto: segundos > 0 ? 'Bloqueado (${segundos}s)' : cargando ? 'Verificando...' : 'Actualizar contraseña',
          onPressed: cargando || segundos > 0 ? null : _guardar),
      ])),
    );
  }
}

class CambiarCorreoPage extends StatefulWidget {
  const CambiarCorreoPage({super.key});
  @override
  State<CambiarCorreoPage> createState() => _CambiarCorreoPageState();
}

class _CambiarCorreoPageState extends State<CambiarCorreoPage> {
  final _form = GlobalKey<FormState>();
  final clave = TextEditingController();
  final nuevo = TextEditingController();
  bool cargando = false;
  bool enviado = false;

  Future<void> _enviar() async {
    if (cargando || !_form.currentState!.validate()) return;
    final correoActual = Supabase.instance.client.auth.currentUser?.email;
    if (correoActual == null) { aviso(context, 'No se encontró una sesión activa.'); return; }
    setState(() => cargando = true);
    try {
      await supabaseAuthService.verificarClaveActual(correo: correoActual, clave: clave.text);
      await supabaseAuthService.solicitarCambioCorreo(nuevo.text);
      if (!mounted) return;
      setState(() { cargando = false; enviado = true; });
      aviso(context, 'Solicitud enviada. Revisa tu nuevo correo para confirmar el cambio.');
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => cargando = false);
      if (e.statusCode == '400' || e.statusCode == '401') {
        aviso(context, 'La contraseña actual es incorrecta.');
      } else {
        aviso(context, 'No se pudo solicitar el cambio: ${e.message}');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => cargando = false);
      aviso(context, 'Error de conexión. Inténtalo nuevamente.');
    }
  }

  @override
  void dispose() { clave.dispose(); nuevo.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final correo = Supabase.instance.client.auth.currentUser?.email ?? store.correo;
    return Scaffold(
      appBar: barra('Cambiar correo'),
      body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(16), children: [
        Campo(label: 'Correo actual', controller: TextEditingController(text: correo), locked: true),
        Campo(label: 'Contraseña actual', controller: clave, obscure: true, locked: enviado,
          validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null),
        Campo(label: 'Nuevo correo electrónico', controller: nuevo, keyboard: TextInputType.emailAddress,
          locked: enviado,
          validator: (v) => vCorreo(v) ?? (v!.trim().toLowerCase() == correo.toLowerCase() ? 'Es el mismo correo actual' : null)),
        if (!enviado) BotonVino(texto: cargando ? 'Enviando...' : 'Enviar verificación al nuevo correo',
          onPressed: cargando ? null : _enviar),
        if (enviado) const Padding(padding: EdgeInsets.only(top: 12),
          child: Text('Solicitud enviada. Abre el enlace recibido en el nuevo correo para confirmar el cambio. El correo de tu cuenta cambiará cuando confirmes la operación.')),
      ])),
    );
  }
}
