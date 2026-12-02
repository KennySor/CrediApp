import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_data.dart';
import 'data.dart';
import 'screens.dart';
import 'seguridad.dart';
import 'supabase_auth_service.dart';
import 'theme.dart';
import 'widgets.dart';

// ===========================================================================
// ROL ADMINISTRADOR · Interfaz
// ===========================================================================
// Pestañas: Panel · Usuarios · Reportes · Actividad · Perfil
// Datos reales: listar_prestamistas(), detalle_prestamista(),
// cambiar_estado_prestamista() (ver admin_data.dart).

const _ambar = Color(0xFFB54708);
const _ambarSuave = Color(0xFFFEF0C7);
const _rojo = Color(0xFFB42318);
const _rojoSuave = Color(0xFFFEE4E2);

// ---------------------------------------------------------------------------
// Shell
// ---------------------------------------------------------------------------

class AdminShellPage extends StatefulWidget {
  const AdminShellPage({super.key, this.inicial = 0});

  final int inicial;

  @override
  State<AdminShellPage> createState() => _AdminShellPageState();
}

class _AdminShellPageState extends State<AdminShellPage> {
  late int index = widget.inicial;

  @override
  void initState() {
    super.initState();
    adminStore.cargarParametros();
    adminStore.cargar();
  }

  void _ir(int i) {
    // Al abrir Actividad se traen los cambios hechos desde otros dispositivos.
    if (i == 3) adminStore.cargarActividad();
    setState(() => index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: adminStore,
        builder: (context, _) => [
          AdminPanelPage(onIr: _ir),
          const AdminUsuariosPage(),
          const AdminReportesPage(),
          const AdminActividadPage(),
          const AdminPerfilPage(),
        ][index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: CrediColors.rosaSuave,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: _ir,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: CrediColors.vino),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.manage_accounts_outlined),
            selectedIcon: Icon(Icons.manage_accounts, color: CrediColors.vino),
            label: 'Usuarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: CrediColors.vino),
            label: 'Reportes',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history, color: CrediColors.vino),
            label: 'Actividad',
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon:
                Icon(Icons.admin_panel_settings, color: CrediColors.vino),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Componentes compartidos
// ---------------------------------------------------------------------------

class ChipCuenta extends StatelessWidget {
  const ChipCuenta({super.key, required this.estado});

  final EstadoPrestamista estado;

  @override
  Widget build(BuildContext context) {
    final suspendido = estado == EstadoPrestamista.suspendido;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: suspendido ? _ambarSuave : CrediColors.verdeSuave,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        etiquetaEstadoPrestamista(estado),
        style: TextStyle(
          color: suspendido ? _ambar : CrediColors.verde,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icono,
    required this.valor,
    required this.etiqueta,
    this.color = CrediColors.texto,
    this.onTap,
  });

  final IconData icono;
  final String valor;
  final String etiqueta;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: CrediColors.vino, size: 22),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valor,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          const SizedBox(height: 2),
          Text(etiqueta,
              style: const TextStyle(color: CrediColors.muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto, {this.accion, this.onAccion});

  final String texto;
  final String? accion;
  final VoidCallback? onAccion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(texto,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          if (accion != null)
            TextButton(onPressed: onAccion, child: Text(accion!)),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.texto,
    this.icono = Icons.info_outline,
    this.color = CrediColors.vino,
    this.fondo = CrediColors.rosaSuave,
    this.onTap,
    this.accion,
  });

  final String texto;
  final IconData icono;
  final Color color;
  final Color fondo;
  final VoidCallback? onTap;
  final String? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        color: fondo,
        onTap: onTap,
        child: Row(
          children: [
            Icon(icono, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(texto,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            ),
            if (accion != null)
              Text(accion!,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800))
            else if (onTap != null)
              Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }
}

/// Muestra carga / error / vacío según el estado de [adminStore].
/// Devuelve null cuando hay datos para mostrar.
Widget? _estadoCarga({String vacio = 'Aún no hay prestamistas registrados'}) {
  final s = adminStore;
  if (s.cargando && !s.cargado) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    );
  }
  if (s.error != null) {
    return _Aviso(
      texto: s.error!,
      icono: Icons.error_outline,
      color: _rojo,
      fondo: _rojoSuave,
      accion: 'Reintentar',
      onTap: s.cargar,
    );
  }
  if (s.prestamistas.isEmpty) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(vacio, style: const TextStyle(color: CrediColors.muted)),
      ),
    );
  }
  return null;
}

class _FilaPrestamista extends StatelessWidget {
  const _FilaPrestamista({required this.p, this.extra});

  final Prestamista p;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AdminPrestamistaPage(p: p)),
        ),
        child: Row(
          children: [
            AvatarIni(texto: p.iniciales),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    '${p.clientes} clientes · ${p.prestamosActivos} préstamos activos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            extra ?? ChipCuenta(estado: p.estado),
          ],
        ),
      ),
    );
  }
}

class _FilaActividad extends StatelessWidget {
  const _FilaActividad({required this.a});

  final Actividad a;

  @override
  Widget build(BuildContext context) {
    final seguridad = a.tipo == TipoActividad.seguridad;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: CrediColors.rosaSuave,
              child: Icon(
                seguridad ? Icons.shield_outlined : Icons.manage_accounts_outlined,
                size: 18,
                color: CrediColors.vino,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.accion,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${a.fecha} · ${a.hora}',
                      style: const TextStyle(
                          color: CrediColors.muted, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Panel
// ---------------------------------------------------------------------------

class AdminPanelPage extends StatelessWidget {
  const AdminPanelPage({super.key, required this.onIr});

  final ValueChanged<int> onIr;

  @override
  Widget build(BuildContext context) {
    final s = adminStore;
    final estado = _estadoCarga();
    final suspendidos = s.contar(EstadoPrestamista.suspendido);
    final vencidas = s.conVencidas;

    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: s.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Panel de control',
                          style: TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w800)),
                      Text('Vista general de los prestamistas',
                          style: TextStyle(color: CrediColors.muted)),
                    ],
                  ),
                ),
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onIr(4),
                  child: const CircleAvatar(
                    radius: 24,
                    backgroundColor: CrediColors.vino,
                    child:
                        Icon(Icons.admin_panel_settings, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ?estado,
            if (estado == null) ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.35,
                children: [
                  _Kpi(
                    icono: Icons.badge_outlined,
                    valor: '${s.contar(EstadoPrestamista.activo)}',
                    etiqueta: 'Prestamistas activos',
                    onTap: () => onIr(1),
                  ),
                  _Kpi(
                    icono: Icons.people_outline,
                    valor: '${s.totalClientes}',
                    etiqueta: 'Clientes registrados',
                  ),
                  _Kpi(
                    icono: Icons.account_balance_wallet_outlined,
                    valor: soles(s.montoColocado),
                    etiqueta: 'Monto colocado',
                    onTap: () => onIr(2),
                  ),
                  _Kpi(
                    icono: Icons.warning_amber_rounded,
                    valor: '${s.cuotasVencidas}',
                    etiqueta: 'Cuotas vencidas',
                    color: s.cuotasVencidas > 0 ? _rojo : CrediColors.verde,
                    onTap: () => onIr(2),
                  ),
                ],
              ),
              if (suspendidos > 0) ...[
                const _Titulo('Requiere atención'),
                _Aviso(
                  texto: suspendidos == 1
                      ? '1 cuenta suspendida'
                      : '$suspendidos cuentas suspendidas',
                  icono: Icons.pause_circle_outline,
                  color: _ambar,
                  fondo: _ambarSuave,
                  onTap: () => onIr(1),
                ),
              ],
              _Titulo('Prestamistas con cuotas vencidas',
                  accion: 'Ver todos', onAccion: () => onIr(1)),
              if (vencidas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('Ningún prestamista tiene cuotas vencidas',
                        style: TextStyle(color: CrediColors.muted)),
                  ),
                ),
              ...vencidas.take(3).map(
                    (p) => _FilaPrestamista(
                      p: p,
                      extra: Text(
                        p.cuotasVencidas == 1
                            ? '1 vencida'
                            : '${p.cuotasVencidas} vencidas',
                        style: const TextStyle(
                            color: _rojo, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
            ],
            if (s.actividad.isNotEmpty) ...[
              _Titulo('Tus últimas acciones',
                  accion: 'Ver todo', onAccion: () => onIr(3)),
              ...s.actividad.take(3).map((a) => _FilaActividad(a: a)),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Usuarios (prestamistas)
// ---------------------------------------------------------------------------

class AdminUsuariosPage extends StatefulWidget {
  const AdminUsuariosPage({super.key});

  @override
  State<AdminUsuariosPage> createState() => _AdminUsuariosPageState();
}

class _AdminUsuariosPageState extends State<AdminUsuariosPage> {
  String q = '';
  EstadoPrestamista? filtro;

  @override
  Widget build(BuildContext context) {
    final t = q.trim().toLowerCase();
    final lista = adminStore.prestamistas.where((p) {
      if (filtro != null && p.estado != filtro) return false;
      return p.nombre.toLowerCase().contains(t) ||
          p.correo.toLowerCase().contains(t);
    }).toList();
    final estado = _estadoCarga();

    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: adminStore.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Center(
              child: Text('Prestamistas',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre o correo',
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FiltroChip(
                    texto: 'Todos',
                    activo: filtro == null,
                    onTap: () => setState(() => filtro = null),
                  ),
                  FiltroChip(
                    texto: 'Activos',
                    activo: filtro == EstadoPrestamista.activo,
                    onTap: () =>
                        setState(() => filtro = EstadoPrestamista.activo),
                  ),
                  FiltroChip(
                    texto: 'Suspendidos',
                    activo: filtro == EstadoPrestamista.suspendido,
                    onTap: () =>
                        setState(() => filtro = EstadoPrestamista.suspendido),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ?estado,
            if (estado == null) ...[
              Text(
                lista.length == 1
                    ? '1 prestamista'
                    : '${lista.length} prestamistas',
                style: const TextStyle(
                    color: CrediColors.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('Nadie coincide con la búsqueda',
                        style: TextStyle(color: CrediColors.muted)),
                  ),
                ),
              ...lista.map((p) => _FilaPrestamista(p: p)),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2.1 Detalle del prestamista
// ---------------------------------------------------------------------------

class AdminPrestamistaPage extends StatefulWidget {
  const AdminPrestamistaPage({super.key, required this.p});

  final Prestamista p;

  @override
  State<AdminPrestamistaPage> createState() => _AdminPrestamistaPageState();
}

class _AdminPrestamistaPageState extends State<AdminPrestamistaPage> {
  late Future<List<PrestamoAdmin>> _prestamos = adminStore.detalle(widget.p);
  bool _procesando = false;

  Prestamista get p => widget.p;

  Future<bool> _confirmar(String titulo, String mensaje, String boton,
      {bool peligro = false}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar')),
          FilledButton(
            style:
                peligro ? FilledButton.styleFrom(backgroundColor: _ambar) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(boton),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _ejecutar(Future<void> Function() accion, String exito) async {
    setState(() => _procesando = true);
    try {
      await accion();
      if (mounted) aviso(context, exito);
    } catch (e) {
      if (mounted) aviso(context, mensajeErrorAdmin(e));
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _alternarEstado() async {
    final suspender = !p.suspendido;
    final ok = suspender
        ? await _confirmar(
            'Suspender cuenta',
            '${p.nombre} no podrá ver ni registrar clientes, préstamos ni pagos hasta que reactives su cuenta. Sus datos se conservan.',
            'Suspender',
            peligro: true,
          )
        : await _confirmar(
            'Reactivar cuenta',
            '${p.nombre} podrá volver a usar CrediAPP con normalidad.',
            'Reactivar',
          );
    if (!ok) return;
    await _ejecutar(
      () => adminStore.cambiarEstado(
        p,
        suspender ? EstadoPrestamista.suspendido : EstadoPrestamista.activo,
      ),
      suspender ? 'Cuenta suspendida' : 'Cuenta reactivada',
    );
  }

  Future<void> _recuperar() async {
    if (!await _confirmar('Restablecer contraseña',
        'Se enviará un correo “Reset your password” a ${p.correo}. '
            'La persona debe abrir el botón del correo con CrediAPP abierta para elegir su nueva contraseña.',
        'Enviar')) {
      return;
    }
    await _ejecutar(
      () => adminStore.enviarRecuperacion(p),
      'Enlace enviado a ${p.correo}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adminStore,
      builder: (context, _) => Scaffold(
        appBar: barra('Prestamista'),
        body: RefreshIndicator(
          color: CrediColors.vino,
          onRefresh: () async {
            setState(() => _prestamos = adminStore.detalle(p));
            await _prestamos;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Center(child: AvatarIni(texto: p.iniciales, radio: 36)),
              const SizedBox(height: 10),
              Center(
                child: Text(p.nombre,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 6),
              Center(child: ChipCuenta(estado: p.estado)),
              const SizedBox(height: 16),
              Tarjeta(
                child: Column(
                  children: [
                    _dato(Icons.mail_outline, 'Correo', p.correo),
                    _dato(Icons.phone_outlined, 'Teléfono',
                        p.telefono.isEmpty ? '—' : p.telefono,
                        ultimo: true),
                  ],
                ),
              ),
              const _Titulo('Cartera'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  _Kpi(
                      icono: Icons.people_outline,
                      valor: '${p.clientes}',
                      etiqueta: 'Clientes'),
                  _Kpi(
                      icono: Icons.credit_card,
                      valor: '${p.prestamosActivos}',
                      etiqueta: 'Préstamos activos'),
                  _Kpi(
                      icono: Icons.account_balance_wallet_outlined,
                      valor: soles(p.montoColocado),
                      etiqueta: 'Monto colocado'),
                  _Kpi(
                    icono: Icons.warning_amber_rounded,
                    valor: '${p.cuotasVencidas}',
                    etiqueta: 'Cuotas vencidas',
                    color: p.cuotasVencidas > 0 ? _rojo : CrediColors.verde,
                  ),
                ],
              ),
              const _Titulo('Acciones'),
              _accion(
                p.suspendido ? Icons.play_circle_outline : Icons.pause_circle_outline,
                p.suspendido ? 'Reactivar cuenta' : 'Suspender cuenta',
                p.suspendido
                    ? 'Recupera el acceso a sus datos'
                    : 'Bloquea su acceso sin borrar datos',
                p.suspendido ? CrediColors.verde : _ambar,
                _alternarEstado,
              ),
              _accion(
                Icons.lock_reset,
                'Restablecer contraseña',
                'Envía un enlace de recuperación al correo',
                CrediColors.vino,
                _recuperar,
              ),
              const _Titulo('Préstamos'),
              FutureBuilder<List<PrestamoAdmin>>(
                future: _prestamos,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return _Aviso(
                      texto: mensajeErrorAdmin(snap.error!),
                      icono: Icons.error_outline,
                      color: _rojo,
                      fondo: _rojoSuave,
                      accion: 'Reintentar',
                      onTap: () =>
                          setState(() => _prestamos = adminStore.detalle(p)),
                    );
                  }
                  final lista = snap.data ?? const <PrestamoAdmin>[];
                  if (lista.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('Este prestamista aún no tiene préstamos',
                            style: TextStyle(color: CrediColors.muted)),
                      ),
                    );
                  }
                  final saldo = lista.fold<double>(0, (s, x) => s + x.saldo);
                  return Column(
                    children: [
                      _Aviso(
                        texto: 'Saldo total por cobrar: ${soles(saldo)}',
                        icono: Icons.savings_outlined,
                      ),
                      ...lista.map(_filaPrestamo),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filaPrestamo(PrestamoAdmin x) {
    final detalle = [
      '${x.pagadas}/${x.cuotas} cuotas',
      if (x.frecuenciaTexto.isNotEmpty) x.frecuenciaTexto,
      if (x.fecha.isNotEmpty) x.fecha,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('#${x.codigo} · ${x.cliente}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(detalle,
                      style: const TextStyle(
                          color: CrediColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(soles(x.saldo),
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                ChipEstado(texto: x.estado.toUpperCase()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(IconData icono, String etiqueta, String valor,
      {bool ultimo = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 12),
      child: Row(
        children: [
          Icon(icono, size: 20, color: CrediColors.muted),
          const SizedBox(width: 10),
          Text(etiqueta, style: const TextStyle(color: CrediColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(valor,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _accion(IconData icono, String titulo, String sub, Color color,
      VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        onTap: _procesando ? null : onTap,
        child: Row(
          children: [
            Icon(icono, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: color)),
                  Text(sub,
                      style: const TextStyle(
                          color: CrediColors.muted, fontSize: 12)),
                ],
              ),
            ),
            _procesando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Reportes
// ---------------------------------------------------------------------------

class AdminReportesPage extends StatelessWidget {
  const AdminReportesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = adminStore;
    final estado = _estadoCarga();
    final activos = s.contar(EstadoPrestamista.activo);
    final suspendidos = s.contar(EstadoPrestamista.suspendido);
    final total = s.prestamistas.length;
    final ranking = s.rankingColocado.take(8).toList();
    final maximo = ranking.isEmpty ? 1.0 : ranking.first.montoColocado;

    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: s.cargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Center(
              child: Text('Reportes',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 12),
            ?estado,
            if (estado == null) ...[
              Row(
                children: [
                  Expanded(
                    child: _Kpi(
                      icono: Icons.north_east,
                      valor: soles(s.montoColocado),
                      etiqueta: 'Monto colocado',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Kpi(
                      icono: Icons.credit_card,
                      valor: '${s.prestamosActivos}',
                      etiqueta: 'Préstamos activos',
                    ),
                  ),
                ],
              ),
              const _Titulo('Estado de los prestamistas'),
              Tarjeta(
                child: Column(
                  children: [
                    _barraEstado('Activos', activos, total, CrediColors.verde),
                    const SizedBox(height: 12),
                    _barraEstado('Suspendidos', suspendidos, total, _ambar),
                  ],
                ),
              ),
              const _Titulo('Monto colocado por prestamista'),
              Tarjeta(
                child: Column(
                  children: ranking.map((p) {
                    final pct =
                        maximo <= 0 ? 0.0 : (p.montoColocado / maximo);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(p.nombre,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                              ),
                              Text(soles(p.montoColocado),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: const Color(0xFFEEF0F4),
                              color: CrediColors.vino,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const _Titulo('Cuotas vencidas por prestamista'),
              if (s.conVencidas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('No hay cuotas vencidas',
                        style: TextStyle(color: CrediColors.muted)),
                  ),
                ),
              ...s.conVencidas.map(
                (p) => _FilaPrestamista(
                  p: p,
                  extra: Text(
                    '${p.cuotasVencidas}',
                    style: const TextStyle(
                        color: _rojo,
                        fontWeight: FontWeight.w800,
                        fontSize: 16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _barraEstado(String etiqueta, int valor, int total, Color color) {
    final pct = total == 0 ? 0.0 : valor / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text(etiqueta,
                    style: const TextStyle(fontWeight: FontWeight.w600))),
            Text('$valor · ${(pct * 100).round()} %',
                style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: const Color(0xFFEEF0F4),
            color: color,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Actividad (acciones del admin, compartidas en Supabase)
// ---------------------------------------------------------------------------

class AdminActividadPage extends StatelessWidget {
  const AdminActividadPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lista = adminStore.actividad;
    final error = adminStore.errorActividad;
    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: adminStore.cargarActividad,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const Center(
              child: Text('Actividad',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text('Se ve igual en todos los dispositivos',
                  style: TextStyle(color: CrediColors.muted)),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CrediColors.vino)),
            ],
            const SizedBox(height: 12),
            if (lista.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('Aún no hay cambios registrados',
                      style: TextStyle(color: CrediColors.muted)),
                ),
              ),
            ...lista.map((a) => _FilaActividad(a: a)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Perfil del administrador
// ---------------------------------------------------------------------------

class AdminPerfilPage extends StatefulWidget {
  const AdminPerfilPage({super.key});

  @override
  State<AdminPerfilPage> createState() => _AdminPerfilPageState();
}

class _AdminPerfilPageState extends State<AdminPerfilPage> {
  bool _cerrando = false;

  Future<void> _salir() async {
    if (_cerrando) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que deseas salir?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Salir')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _cerrando = true);
    try {
      await supabaseAuthService.cerrarSesion();
      adminStore.reiniciar();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      aviso(context, 'No se pudo cerrar la sesión. Inténtalo nuevamente.');
    } finally {
      if (mounted) setState(() => _cerrando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usuario = Supabase.instance.client.auth.currentUser;
    final nombreMeta = usuario?.userMetadata?['nombre']?.toString().trim() ?? '';
    final nombre = nombreMeta.isEmpty ? 'Administrador' : nombreMeta;
    final correo = usuario?.email ?? correoAdministrador;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: Text('Mi perfil',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 16),
          const Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: CrediColors.vino,
              child: Icon(Icons.admin_panel_settings,
                  color: Colors.white, size: 34),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(nombre,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          const Center(
            child: Text('Administrador',
                style: TextStyle(color: CrediColors.muted)),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(correo,
                style: const TextStyle(color: CrediColors.muted, fontSize: 13)),
          ),
          const SizedBox(height: 20),
          _opcion(
            Icons.tune,
            'Parámetros del sistema',
            'Tasas, límites y seguridad',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminParametrosPage()),
            ),
          ),
          _opcion(
            Icons.shield_outlined,
            'Seguridad: contraseña y correo',
            'Protege tu cuenta de administrador',
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SeguridadPage()),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _cerrando ? null : _salir,
            child: Text(
              _cerrando ? 'Cerrando sesión...' : 'Cerrar sesión',
              style: const TextStyle(
                  color: CrediColors.vino, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcion(IconData icono, String titulo, String sub, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tarjeta(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icono, color: CrediColors.vino),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(sub,
                      style: const TextStyle(
                          color: CrediColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Parámetros del sistema
// ---------------------------------------------------------------------------

class AdminParametrosPage extends StatefulWidget {
  const AdminParametrosPage({super.key});

  @override
  State<AdminParametrosPage> createState() => _AdminParametrosPageState();
}

class _AdminParametrosPageState extends State<AdminParametrosPage> {
  final _form = GlobalKey<FormState>();
  final p = adminStore.parametros;

  late final tasa = TextEditingController(text: _num(p.tasaMaxima));
  late final cuotas = TextEditingController(text: '${p.cuotasMaximas}');
  late final monto = TextEditingController(text: _num(p.montoMaximo));
  late final intentos = TextEditingController(text: '${p.intentosLogin}');
  late final bloqueo = TextEditingController(text: '${p.segundosBloqueo}');
  late final dias = TextEditingController(text: '${p.diasAvisoVencimiento}');
  late bool registroAbierto = p.registroAbierto;
  late bool recordatorios = p.recordatoriosAutomaticos;

  static String _num(double v) => v.toStringAsFixed(v % 1 == 0 ? 0 : 2);

  @override
  void dispose() {
    for (final c in [tasa, cuotas, monto, intentos, bloqueo, dias]) {
      c.dispose();
    }
    super.dispose();
  }

  String? Function(String?) _rango(num min, num max) => (v) {
        final n = num.tryParse((v ?? '').trim());
        if (n == null) return 'Ingresa un número';
        if (n < min || n > max) return 'Debe estar entre $min y $max';
        return null;
      };

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final anterior = p.toJson();
    p
      ..tasaMaxima = double.parse(tasa.text.trim())
      ..cuotasMaximas = int.parse(cuotas.text.trim())
      ..montoMaximo = double.parse(monto.text.trim())
      ..intentosLogin = int.parse(intentos.text.trim())
      ..segundosBloqueo = int.parse(bloqueo.text.trim())
      ..diasAvisoVencimiento = int.parse(dias.text.trim())
      ..registroAbierto = registroAbierto
      ..recordatoriosAutomaticos = recordatorios;
    try {
      await adminStore.guardarParametros();
    } catch (e) {
      // No se guardó en Supabase: se vuelve a los valores anteriores.
      p.cargarDesde(anterior);
      if (!mounted) return;
      aviso(context, 'No se guardaron los parámetros: ${mensajeErrorAdmin(e)}');
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    aviso(context, 'Parámetros guardados. Ya se aplican a los préstamos y al acceso.');
  }

  @override
  Widget build(BuildContext context) {
    final enteros = [FilteringTextInputFormatter.digitsOnly];
    final decimales = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ];

    return Scaffold(
      appBar: barra('Parámetros del sistema'),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Seccion('Préstamos'),
            Campo(
              label: 'Tasa de interés máxima',
              controller: tasa,
              suffix: '%',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: decimales,
              validator: _rango(0, 100),
            ),
            Campo(
              label: 'Número máximo de cuotas',
              controller: cuotas,
              keyboard: TextInputType.number,
              inputFormatters: enteros,
              validator: _rango(1, 120),
            ),
            Campo(
              label: 'Monto máximo por préstamo',
              controller: monto,
              suffix: 'S/',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: decimales,
              ayuda: 'Cada préstamo nuevo, hasta S/ 10,000. No es el total de la cartera.',
              validator: _rango(1, 10000),
            ),
            const _Seccion('Seguridad'),
            Campo(
              label: 'Intentos de login antes de bloquear',
              controller: intentos,
              keyboard: TextInputType.number,
              inputFormatters: enteros,
              validator: _rango(1, 10),
            ),
            Campo(
              label: 'Tiempo de bloqueo',
              controller: bloqueo,
              suffix: 'segundos',
              keyboard: TextInputType.number,
              inputFormatters: enteros,
              validator: _rango(10, 3600),
            ),
            Tarjeta(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: CrediColors.vino,
                title: const Text('Permitir registro de nuevos prestamistas',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(
                    'Si lo desactivas, solo el admin podrá crear cuentas'),
                value: registroAbierto,
                onChanged: (v) => setState(() => registroAbierto = v),
              ),
            ),
            const _Seccion('Notificaciones'),
            Tarjeta(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: CrediColors.vino,
                title: const Text('Recordatorios automáticos',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(
                    'Avisar a los prestamistas antes del vencimiento'),
                value: recordatorios,
                onChanged: (v) => setState(() => recordatorios = v),
              ),
            ),
            const SizedBox(height: 14),
            Campo(
              label: 'Días de anticipación del aviso',
              controller: dias,
              keyboard: TextInputType.number,
              inputFormatters: enteros,
              validator: _rango(1, 15),
            ),
            const SizedBox(height: 8),
            BotonVino(texto: 'Guardar parámetros', onPressed: _guardar),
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
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        texto.toUpperCase(),
        style: const TextStyle(
          color: CrediColors.vino,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
