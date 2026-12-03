import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'avisos_telefono.dart';
import 'data.dart';
import 'screens.dart';
import 'seguridad.dart';
import 'supabase_auth_service.dart';
import 'theme.dart';

/// Pestañas de la barra de abajo.
const pestanaInicio = 0;
const pestanaClientes = 1;
const pestanaPrestamos = 2;
const pestanaCobros = 3;

/// Menú lateral: todo lo que hace la app, ordenado por lo que la persona quiere hacer.
class MenuLateral extends StatelessWidget {
  const MenuLateral({super.key, required this.irAPestana});

  /// Cambia la pestaña de abajo (Inicio, Clientes, Préstamos, Cobros).
  final void Function(int) irAPestana;

  void _abrir(BuildContext context, Widget Function() pantalla) {
    final navegador = Navigator.of(context);
    navegador.pop(); // cierra el menú
    navegador.push(MaterialPageRoute(builder: (_) => pantalla()));
  }

  void _pestana(BuildContext context, int i) {
    Navigator.of(context).pop();
    irAPestana(i);
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final navegador = Navigator.of(context);
    navegador.pop();
    final ok = await showDialog<bool>(
      context: navegador.context,
      builder: (c) => AlertDialog(
        title: Text('Cerrar sesión'),
        content: Text('¿Seguro que deseas salir?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Salir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await cancelarAvisosTelefono();
    await supabaseAuthService.cerrarSesion();
    navegador.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = Supabase.instance.client.auth.currentUser;
    final nombre = store.nombre.trim().isNotEmpty
        ? store.nombre.trim()
        : (usuario?.userMetadata?['nombre']?.toString().trim() ?? '');
    final correo = usuario?.email ?? '';
    final partes = nombre
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final iniciales = partes.isEmpty
        ? '?'
        : partes.length == 1
        ? partes.first[0].toUpperCase()
        : (partes[0][0] + partes[1][0]).toUpperCase();

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CrediColors.vinoOscuro,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: CrediColors.vinoBoton,
                    child: Text(
                      iniciales,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombre.isEmpty ? 'Mi cuenta' : nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          correo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                children: [
                  const _Seccion('Hacer ahora'),
                  _Opcion(
                    icono: Icons.payments_outlined,
                    titulo: 'Registrar un pago',
                    detalle: 'Anota lo que te pagó un cliente',
                    destacada: true,
                    onTap: () =>
                        _abrir(context, () => const ElegirPrestamoPagoPage()),
                  ),
                  _Opcion(
                    icono: Icons.add_card_outlined,
                    titulo: 'Nuevo préstamo',
                    detalle: 'Monto, interés y cuotas',
                    onTap: () =>
                        _abrir(context, () => const NuevoPrestamoPage()),
                  ),
                  _Opcion(
                    icono: Icons.person_add_alt,
                    titulo: 'Nuevo cliente',
                    detalle: 'Con su documento y dirección',
                    onTap: () => _abrir(context, () => const ClienteFormPage()),
                  ),
                  const _Seccion('Consultar'),
                  _Opcion(
                    icono: Icons.home_outlined,
                    titulo: 'Inicio',
                    detalle: 'Lo que toca cobrar hoy',
                    onTap: () => _pestana(context, pestanaInicio),
                  ),
                  _Opcion(
                    icono: Icons.people_outline,
                    titulo: 'Mis clientes',
                    detalle: 'Buscar y ver su historial',
                    onTap: () => _pestana(context, pestanaClientes),
                  ),
                  _Opcion(
                    icono: Icons.credit_card_outlined,
                    titulo: 'Mis préstamos',
                    detalle: 'Estado y cuotas de cada uno',
                    onTap: () => _pestana(context, pestanaPrestamos),
                  ),
                  _Opcion(
                    icono: Icons.event_note_outlined,
                    titulo: 'Cuotas por cobrar',
                    detalle: 'Vencidas y pendientes',
                    onTap: () => _abrir(context, () => const CuotasPage()),
                  ),
                  _Opcion(
                    icono: Icons.account_balance_wallet_outlined,
                    titulo: 'Cobros por periodo',
                    detalle: 'Lo que cobraste, con Excel',
                    onTap: () => _pestana(context, pestanaCobros),
                  ),
                  _Opcion(
                    icono: Icons.bar_chart_rounded,
                    titulo: 'Resumen y gráfico',
                    detalle: 'Cómo va tu cartera',
                    onTap: () => _abrir(context, () => const ResumenPage()),
                  ),
                  const _Seccion('Avisos'),
                  _Opcion(
                    icono: Icons.notifications_none,
                    titulo: 'Notificaciones',
                    detalle: 'Cuotas que vencen y pagos',
                    onTap: () => _abrir(context, abrirAvisosPantalla),
                  ),
                  _Opcion(
                    icono: Icons.alarm,
                    titulo: 'Recordatorios',
                    detalle: 'Un aviso en tu teléfono a la hora que elijas',
                    onTap: () =>
                        _abrir(context, () => const RecordatoriosPage()),
                  ),
                  const _Seccion('Mi cuenta'),
                  _Opcion(
                    icono: Icons.person_outline,
                    titulo: 'Mi perfil',
                    detalle: 'Nombre, celular y cuenta',
                    onTap: () => _abrir(context, perfilPantalla),
                  ),
                  _Opcion(
                    icono: Icons.shield_outlined,
                    titulo: 'Contraseña y correo',
                    detalle: 'Seguridad de tu cuenta',
                    onTap: () => _abrir(context, () => const SeguridadPage()),
                  ),
                  ListenableBuilder(
                    listenable: temaOscuro,
                    builder: (context, _) => SwitchListTile(
                      secondary: Icon(
                        temaOscuro.value
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                      ),
                      title: const Text(
                        'Modo oscuro',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      value: temaOscuro.value,
                      onChanged: (valor) async {
                        cambiarModoOscuro(valor);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('tema_oscuro', valor);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: CrediColors.rojo),
              title: Text(
                'Cerrar sesión',
                style: TextStyle(
                  color: CrediColors.rojo,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => _cerrarSesion(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
      child: Text(
        texto.toUpperCase(),
        style: TextStyle(
          color: CrediColors.muted,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.onTap,
    this.destacada = false,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;
  final bool destacada;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        onTap: onTap,
        dense: true,
        tileColor: destacada ? CrediColors.rosaSuave : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icono, color: CrediColors.vino),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          detalle,
          style: TextStyle(color: CrediColors.muted, fontSize: 12),
        ),
      ),
    );
  }
}
