import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_data.dart';
import 'avisos_telefono.dart';
import 'contacto.dart';
import 'documentos_cliente.dart';
import 'data.dart';
import 'recargo.dart';
import 'screens.dart';
import 'visor_foto.dart';
import 'seguridad.dart';
import 'supabase_auth_service.dart';
import 'theme.dart';
import 'validaciones.dart';
import 'widgets.dart';

// ===========================================================================
// ROL ADMINISTRADOR · Interfaz
// ===========================================================================
// Pestañas: Panel · Prestamistas · Clientes · Reportes · Más
// Datos reales: listar_prestamistas(), detalle_prestamista(),
// cambiar_estado_prestamista() (ver admin_data.dart).

Color get _ambar => CrediColors.ambar;
Color get _ambarSuave => CrediColors.ambarSuave;
Color get _rojo => CrediColors.rojo;
Color get _rojoSuave => CrediColors.rojoSuave;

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
    adminStore.cargarClientes();
  }

  void _ir(int i) {
    // Al abrir Actividad se traen los cambios hechos desde otros dispositivos.
    if (i == 2 && adminStore.clientes.isEmpty) adminStore.cargarClientes();
    setState(() => index = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: adminStore,
        builder: (context, _) => [
          AdminPanelPage(onIr: _ir),
          AdminUsuariosPage(),
          AdminClientesPage(),
          AdminReportesPage(),
          AdminPerfilPage(),
        ][index],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        height: 68,
        backgroundColor: CrediColors.superficie,
        indicatorColor: CrediColors.rosaSuave,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: _ir,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: CrediColors.vino),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            selectedIcon: Icon(Icons.badge, color: CrediColors.vino),
            label: 'Prestamistas',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: CrediColors.vino),
            label: 'Clientes',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: CrediColors.vino),
            label: 'Reportes',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            selectedIcon: Icon(Icons.menu_open, color: CrediColors.vino),
            label: 'Más',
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
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
    this.colorValor,
    this.onTap,
  });

  final IconData icono;
  final String valor;
  final String etiqueta;
  final Color? colorValor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = colorValor ?? CrediColors.texto;
    return Tarjeta(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: CrediColors.vino, size: 22),
          SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valor,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          SizedBox(height: 2),
          Text(
            etiqueta,
            style: TextStyle(color: CrediColors.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _Atajo extends StatelessWidget {
  const _Atajo(this.icono, this.texto, this.onTap);

  final IconData icono;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icono, color: CrediColors.vino),
          SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(fontWeight: FontWeight.w700)),
          ),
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
      padding: EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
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
    this.colorAviso,
    this.fondoAviso,
    this.onTap,
    this.accion,
  });

  final String texto;
  final IconData icono;
  final Color? colorAviso;
  final Color? fondoAviso;
  final VoidCallback? onTap;
  final String? accion;

  @override
  Widget build(BuildContext context) {
    final color = colorAviso ?? CrediColors.vino;
    final fondo = fondoAviso ?? CrediColors.rosaSuave;
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        color: fondo,
        onTap: onTap,
        child: Row(
          children: [
            Icon(icono, color: color),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            if (accion != null)
              Text(
                accion!,
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              )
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
    return Padding(
      padding: EdgeInsets.all(32),
      child: Center(child: CircularProgressIndicator()),
    );
  }
  if (s.error != null) {
    return _Aviso(
      texto: s.error!,
      icono: Icons.error_outline,
      colorAviso: _rojo,
      fondoAviso: _rojoSuave,
      accion: 'Reintentar',
      onTap: s.cargar,
    );
  }
  if (s.prestamistas.isEmpty) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(vacio, style: TextStyle(color: CrediColors.muted)),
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
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AdminPrestamistaPage(p: p)),
        ),
        child: Row(
          children: [
            AvatarIni(texto: p.iniciales),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${p.clientes} clientes · ${p.prestamosActivos} préstamos activos',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8),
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
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: CrediColors.rosaSuave,
              child: Icon(
                seguridad
                    ? Icons.shield_outlined
                    : Icons.manage_accounts_outlined,
                size: 18,
                color: CrediColors.vino,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.accion, style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text(
                    '${a.fecha} · ${a.hora}',
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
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
    final conSegundo = s.clientes.where((c) => c.enSegundoPrestamo).length;

    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: s.cargar,
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Panel de control',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Vista general de los prestamistas',
                        style: TextStyle(color: CrediColors.muted),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  customBorder: CircleBorder(),
                  onTap: () => onIr(4),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: CrediColors.vinoBoton,
                    child: Icon(
                      Icons.admin_panel_settings,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            ?estado,
            if (estado == null) ...[
              CuadriculaAdaptable(
                proporcion: 1.35,
                altoMinimo: 110,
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
                    onTap: () => onIr(2),
                  ),
                  _Kpi(
                    icono: Icons.account_balance_wallet_outlined,
                    valor: soles(s.montoColocado),
                    etiqueta: 'Monto colocado',
                    onTap: () => onIr(3),
                  ),
                  _Kpi(
                    icono: Icons.warning_amber_rounded,
                    valor: '${s.cuotasVencidas}',
                    etiqueta: 'Cuotas vencidas',
                    colorValor: s.cuotasVencidas > 0
                        ? _rojo
                        : CrediColors.verde,
                    onTap: () => onIr(3),
                  ),
                ],
              ),
              _Titulo('Ir a'),
              CuadriculaAdaptable(
                proporcion: 2.4,
                altoMinimo: 56,
                children: [
                  _Atajo(Icons.badge_outlined, 'Prestamistas', () => onIr(1)),
                  _Atajo(Icons.people_outline, 'Clientes', () => onIr(2)),
                  _Atajo(Icons.bar_chart_outlined, 'Reportes', () => onIr(3)),
                  _Atajo(
                    Icons.history,
                    'Actividad',
                    () => abrirActividad(context),
                  ),
                ],
              ),
              if (suspendidos > 0 || conSegundo > 0) ...[
                _Titulo('Requiere atención'),
                if (suspendidos > 0)
                  _Aviso(
                    texto: suspendidos == 1
                        ? '1 cuenta suspendida'
                        : '$suspendidos cuentas suspendidas',
                    icono: Icons.pause_circle_outline,
                    colorAviso: _ambar,
                    fondoAviso: _ambarSuave,
                    onTap: () => onIr(1),
                  ),
                if (conSegundo > 0)
                  _Aviso(
                    texto: conSegundo == 1
                        ? '1 cliente va por su 2.º préstamo'
                        : '$conSegundo clientes van por su 2.º préstamo',
                    icono: Icons.copy_all_outlined,
                    colorAviso: _ambar,
                    fondoAviso: _ambarSuave,
                    onTap: () => onIr(2),
                  ),
              ],
              _Titulo(
                'Prestamistas con cuotas vencidas',
                accion: 'Ver todos',
                onAccion: () => onIr(1),
              ),
              if (vencidas.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Ningún prestamista tiene cuotas vencidas',
                      style: TextStyle(color: CrediColors.muted),
                    ),
                  ),
                ),
              ...vencidas
                  .take(3)
                  .map(
                    (p) => _FilaPrestamista(
                      p: p,
                      extra: Text(
                        p.cuotasVencidas == 1
                            ? '1 vencida'
                            : '${p.cuotasVencidas} vencidas',
                        style: TextStyle(
                          color: _rojo,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
            ],
            if (s.actividad.isNotEmpty) ...[
              _Titulo(
                'Tus últimas acciones',
                accion: 'Ver todo',
                onAccion: () => abrirActividad(context),
              ),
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
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Center(
              child: Text(
                'Prestamistas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Buscar por nombre o correo',
              ),
            ),
            SizedBox(height: 12),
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
            SizedBox(height: 12),
            ?estado,
            if (estado == null) ...[
              Text(
                lista.length == 1
                    ? '1 prestamista'
                    : '${lista.length} prestamistas',
                style: TextStyle(
                  color: CrediColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8),
              if (lista.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Nadie coincide con la búsqueda',
                      style: TextStyle(color: CrediColors.muted),
                    ),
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
// 2.0 Clientes (de todos los prestamistas)
// ---------------------------------------------------------------------------

class _FilaCliente extends StatelessWidget {
  const _FilaCliente({required this.c, this.mostrarPrestamista = true});

  final ClienteAdmin c;
  final bool mostrarPrestamista;

  @override
  Widget build(BuildContext context) {
    final detalle = [
      if (mostrarPrestamista) 'De ${c.prestamista}',
      c.prestamosActivos == 1
          ? '1 préstamo activo'
          : '${c.prestamosActivos} préstamos activos',
    ].join(' · ');
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        color: c.enSegundoPrestamo ? _ambarSuave : null,
        franja: c.cuotasVencidas > 0
            ? _rojo
            : (c.enSegundoPrestamo ? _ambar : null),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AdminClientePage(c: c)),
        ),
        child: Row(
          children: [
            AvatarIni(texto: c.iniciales),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    detalle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                  if (c.enSegundoPrestamo)
                    Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text(
                        'Va por su 2.º préstamo · ver observación',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _ambar,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (!c.docVerificado)
                    Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text(
                        c.docRechazado
                            ? 'Documento rechazado'
                            : 'Documento sin revisar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: c.docRechazado ? _rojo : _ambar,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  soles(c.saldo),
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                if (c.cuotasVencidas > 0)
                  Text(
                    c.cuotasVencidas == 1
                        ? '1 vencida'
                        : '${c.cuotasVencidas} vencidas',
                    style: TextStyle(
                      color: _rojo,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  Text(
                    'Al día',
                    style: TextStyle(
                      color: CrediColors.verde,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            Icon(Icons.chevron_right, color: CrediColors.muted),
          ],
        ),
      ),
    );
  }
}

class AdminClientesPage extends StatefulWidget {
  const AdminClientesPage({super.key});

  @override
  State<AdminClientesPage> createState() => _AdminClientesPageState();
}

class _AdminClientesPageState extends State<AdminClientesPage> {
  String q = '';
  bool soloVencidos = false;
  bool soloSegundo = false;

  @override
  void initState() {
    super.initState();
    if (adminStore.clientes.isEmpty) adminStore.cargarClientes();
  }

  @override
  Widget build(BuildContext context) {
    final s = adminStore;
    final t = q.trim().toLowerCase();
    final lista = s.clientes.where((c) {
      if (soloVencidos && c.cuotasVencidas == 0) return false;
      if (soloSegundo && !c.enSegundoPrestamo) return false;
      return c.textoBusqueda.contains(t);
    }).toList();
    final vencidos = s.clientes.where((c) => c.cuotasVencidas > 0).length;
    final conSegundo = s.clientes.where((c) => c.enSegundoPrestamo).length;

    Widget cuerpo;
    if (s.cargandoClientes && s.clientes.isEmpty) {
      cuerpo = Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (s.errorClientes != null && s.clientes.isEmpty) {
      cuerpo = _Aviso(
        texto: s.errorClientes!,
        icono: Icons.error_outline,
        colorAviso: _rojo,
        fondoAviso: _rojoSuave,
        accion: 'Reintentar',
        onTap: s.cargarClientes,
      );
    } else if (s.clientes.isEmpty) {
      cuerpo = Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Aún no hay clientes registrados',
            style: TextStyle(color: CrediColors.muted),
          ),
        ),
      );
    } else {
      cuerpo = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lista.length == 1 ? '1 cliente' : '${lista.length} clientes',
            style: TextStyle(
              color: CrediColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          if (lista.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'Nadie coincide con la búsqueda',
                  style: TextStyle(color: CrediColors.muted),
                ),
              ),
            ),
          ...lista.map((c) => _FilaCliente(c: c)),
        ],
      );
    }

    return SafeArea(
      child: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: s.cargarClientes,
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Center(
              child: Text(
                'Clientes',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            SizedBox(height: 4),
            Center(
              child: Text(
                'De todos los prestamistas',
                style: TextStyle(color: CrediColors.muted),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre, documento, celular o prestamista',
              ),
            ),
            SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FiltroChip(
                    texto: 'Todos',
                    activo: !soloVencidos && !soloSegundo,
                    onTap: () => setState(() {
                      soloVencidos = false;
                      soloSegundo = false;
                    }),
                  ),
                  FiltroChip(
                    texto: 'Con 2.º préstamo ($conSegundo)',
                    activo: soloSegundo,
                    onTap: () => setState(() {
                      soloSegundo = true;
                      soloVencidos = false;
                    }),
                  ),
                  FiltroChip(
                    texto: 'Con cuotas vencidas ($vencidos)',
                    activo: soloVencidos,
                    onTap: () => setState(() {
                      soloVencidos = true;
                      soloSegundo = false;
                    }),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),
            cuerpo,
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2.0.1 Detalle del cliente
// ---------------------------------------------------------------------------

class AdminClientePage extends StatefulWidget {
  const AdminClientePage({super.key, required this.c});

  final ClienteAdmin c;

  @override
  State<AdminClientePage> createState() => _AdminClientePageState();
}

class _AdminClientePageState extends State<AdminClientePage> {
  bool _borrando = false;

  Future<void> _eliminarCliente() async {
    final c = widget.c;
    final tieneDeudas = c.prestamos > 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Eliminar cliente'),
        content: Text(
          tieneDeudas
              ? '${c.nombre} tiene ${c.prestamos} préstamo${c.prestamos == 1 ? '' : 's'}. Se borran también sus cuotas, pagos, comprobantes y foto del documento. No se puede deshacer.'
              : '${c.nombre} se borra con su foto del documento. No se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _rojo),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _borrando = true);
    try {
      await adminStore.eliminarCliente(c);
      if (!mounted) return;
      aviso(context, 'Cliente eliminado');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      aviso(context, mensajeErrorAdmin(e));
    } finally {
      if (mounted) setState(() => _borrando = false);
    }
  }

  late Future<HistorialClienteAdmin> _historial = adminStore.historialDe(
    widget.c,
  );
  late String _verificacion = widget.c.verificacion;

  ClienteAdmin get c => widget.c;

  Prestamista? get _dueno {
    for (final p in adminStore.prestamistas) {
      if (p.id == c.prestamistaId) return p;
    }
    return null;
  }

  Widget _dato(
    IconData icono,
    String etiqueta,
    String valor, {
    bool ultimo = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20, color: CrediColors.muted),
          SizedBox(width: 10),
          Text(etiqueta, style: TextStyle(color: CrediColors.muted)),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              valor.isEmpty ? '—' : valor,
              textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filaPrestamo(PrestamoAdmin x) {
    final fechas = [
      if (x.fecha.isNotEmpty) 'Prestado el ${x.fecha}',
      if (x.proximo.isNotEmpty) 'Próxima cuota ${x.proximo}',
      '${x.pagadas}/${x.cuotas} cuotas',
      if (x.frecuenciaTexto.isNotEmpty) x.frecuenciaTexto,
    ].join(' · ');
    final segundo = x.esSegundo;
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        color: segundo ? _ambarSuave : null,
        franja: segundo ? _ambar : null,
        onTap: x.id.isEmpty
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminCronogramaPage(prestamo: x),
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        segundo
                            ? '#${x.codigo} · 2.º préstamo'
                            : x.orden == 1
                            ? '#${x.codigo} · 1.er préstamo'
                            : '#${x.codigo}',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        fechas,
                        style: TextStyle(
                          color: CrediColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      soles(x.saldo),
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    ChipEstado(texto: x.estado.toUpperCase()),
                  ],
                ),
                Icon(Icons.chevron_right, color: CrediColors.muted),
              ],
            ),
            if (segundo)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Observación: segundo préstamo vigente de este cliente con ${c.prestamista}.',
                  style: TextStyle(
                    color: _ambar,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ...x.observaciones.map(
              (o) => Padding(
                padding: EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      size: 16,
                      color: CrediColors.muted,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${c.prestamista}: ${o.texto}${o.fecha.isEmpty ? '' : ' (${o.fecha})'}',
                        style: TextStyle(
                          color: CrediColors.muted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaPago(PagoAdmin g) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: CrediColors.verdeSuave,
              child: Icon(
                Icons.payments_outlined,
                size: 18,
                color: CrediColors.verde,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cuota ${g.cuota} · préstamo #${g.codigo}',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${g.fecha} · cobrado por ${c.prestamista}${g.observacion.isEmpty ? '' : ' · ${g.observacion}'}',
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8),
            Text(soles(g.monto), style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dueno = _dueno;
    return Scaffold(
      appBar: barra('Cliente'),
      body: RefreshIndicator(
        color: CrediColors.vino,
        onRefresh: () async {
          setState(() => _historial = adminStore.historialDe(c));
          await _historial;
        },
        child: ListView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(child: AvatarIni(texto: c.iniciales, radio: 36)),
            SizedBox(height: 10),
            Center(
              child: Text(
                c.nombre,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            SizedBox(height: 16),
            if (c.enSegundoPrestamo)
              _Aviso(
                texto:
                    'Observación: este cliente ya va por su SEGUNDO préstamo vigente con ${c.prestamista}. Es el máximo permitido: no puede tener un tercero hasta terminar de pagar uno.',
                icono: Icons.warning_amber_rounded,
                colorAviso: _ambar,
                fondoAviso: _ambarSuave,
              ),
            Tarjeta(
              child: Column(
                children: [
                  _dato(Icons.badge_outlined, 'Documento', c.documento),
                  _dato(Icons.phone_outlined, 'Celular', c.telefono),
                  _dato(Icons.home_outlined, 'Dirección', c.direccion),
                  _dato(
                    Icons.person_outline,
                    'Prestamista',
                    c.prestamista,
                    ultimo: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: c.telefono.isEmpty
                        ? null
                        : () => llamarCliente(context, c.telefono),
                    icon: Icon(Icons.call_outlined, size: 18),
                    label: Text('Llamar'),
                  ),
                ),
                if (dueno != null) ...[
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AdminPrestamistaPage(p: dueno),
                        ),
                      ),
                      icon: Icon(Icons.badge_outlined, size: 18),
                      label: Text('Ver prestamista'),
                    ),
                  ),
                ],
              ],
            ),
            _BloqueDocumento(
              c: c,
              estado: _verificacion,
              onCambio: (nuevo) => setState(() => _verificacion = nuevo),
            ),
            _Titulo('Resumen'),
            CuadriculaAdaptable(
              proporcion: 1.6,
              altoMinimo: 100,
              children: [
                _Kpi(
                  icono: Icons.credit_card,
                  valor: '${c.prestamos}',
                  etiqueta: 'Préstamos en total',
                ),
                _Kpi(
                  icono: Icons.timelapse,
                  valor: '${c.prestamosActivos} de $maximoPrestamosPorCliente',
                  etiqueta: 'Vigentes (máximo $maximoPrestamosPorCliente)',
                  colorValor: c.enSegundoPrestamo ? _ambar : null,
                ),
                _Kpi(
                  icono: Icons.savings_outlined,
                  valor: soles(c.saldo),
                  etiqueta: 'Saldo por cobrar',
                ),
                _Kpi(
                  icono: Icons.warning_amber_rounded,
                  valor: '${c.cuotasVencidas}',
                  etiqueta: 'Cuotas vencidas',
                  colorValor: c.cuotasVencidas > 0 ? _rojo : CrediColors.verde,
                ),
              ],
            ),
            FutureBuilder<HistorialClienteAdmin>(
              future: _historial,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: _Aviso(
                      texto: mensajeErrorAdmin(snap.error!),
                      icono: Icons.error_outline,
                      colorAviso: _rojo,
                      fondoAviso: _rojoSuave,
                      accion: 'Reintentar',
                      onTap: () => setState(
                        () => _historial = adminStore.historialDe(c),
                      ),
                    ),
                  );
                }
                final h = snap.data ?? HistorialClienteAdmin();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Titulo('Préstamos de ${c.prestamista}'),
                    if (h.prestamos.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'Este cliente aún no tiene préstamos',
                            style: TextStyle(color: CrediColors.muted),
                          ),
                        ),
                      ),
                    ...h.prestamos.map(_filaPrestamo),
                    _Titulo('Historial de pagos'),
                    if (h.pagos.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'Todavía no hay pagos anotados',
                            style: TextStyle(color: CrediColors.muted),
                          ),
                        ),
                      ),
                    ...h.pagos.map(_filaPago),
                  ],
                );
              },
            ),
            SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _borrando ? null : _eliminarCliente,
              icon: Icon(Icons.delete_outline, color: _rojo),
              label: Text('Eliminar cliente', style: TextStyle(color: _rojo)),
            ),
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
  late Future<List<ClienteAdmin>> _clientes = adminStore.clientesDe(widget.p);
  bool _procesando = false;

  Prestamista get p => widget.p;

  Future<bool> _confirmar(
    String titulo,
    String mensaje,
    String boton, {
    bool peligro = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            style: peligro
                ? FilledButton.styleFrom(backgroundColor: _ambar)
                : null,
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

  Future<void> _editar() async {
    final datos = await showDialog<({String nombre, String telefono})>(
      context: context,
      builder: (_) =>
          _EditarPrestamistaDialog(nombre: p.nombre, telefono: p.telefono),
    );
    if (datos == null) return;
    await _ejecutar(
      () => adminStore.editarPrestamista(
        p,
        nombre: datos.nombre,
        telefono: datos.telefono,
      ),
      'Datos actualizados',
    );
  }

  Future<void> _eliminar() async {
    if (!await _confirmar(
      'Eliminar cuenta',
      'Se borra la cuenta de ${p.nombre} (${p.correo}) con todos sus clientes, préstamos, pagos y fotos. No se puede deshacer.',
      'Eliminar',
      peligro: true,
    )) {
      return;
    }
    setState(() => _procesando = true);
    try {
      await adminStore.eliminarPrestamista(p);
      if (!mounted) return;
      aviso(context, 'Cuenta eliminada');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        aviso(context, mensajeErrorAdmin(e));
      }
    }
  }

  Future<void> _recuperar() async {
    if (!await _confirmar(
      'Restablecer contraseña',
      'Se enviará un correo “Reset your password” a ${p.correo}. '
          'La persona debe abrir el botón del correo con CrediAPP abierta para elegir su nueva contraseña.',
      'Enviar',
    )) {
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
            setState(() {
              _prestamos = adminStore.detalle(p);
              _clientes = adminStore.clientesDe(p);
            });
            await _prestamos;
          },
          child: ListView(
            physics: AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Center(child: AvatarIni(texto: p.iniciales, radio: 36)),
              SizedBox(height: 10),
              Center(
                child: Text(
                  p.nombre,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              SizedBox(height: 6),
              Center(child: ChipCuenta(estado: p.estado)),
              SizedBox(height: 16),
              Tarjeta(
                child: Column(
                  children: [
                    _dato(Icons.mail_outline, 'Correo', p.correo),
                    _dato(
                      Icons.phone_outlined,
                      'Teléfono',
                      p.telefono.isEmpty ? '—' : p.telefono,
                      ultimo: true,
                    ),
                  ],
                ),
              ),
              _Titulo('Cartera'),
              CuadriculaAdaptable(
                proporcion: 1.6,
                altoMinimo: 100,
                children: [
                  _Kpi(
                    icono: Icons.people_outline,
                    valor: '${p.clientes}',
                    etiqueta: 'Clientes',
                  ),
                  _Kpi(
                    icono: Icons.credit_card,
                    valor: '${p.prestamosActivos}',
                    etiqueta: 'Préstamos activos',
                  ),
                  _Kpi(
                    icono: Icons.account_balance_wallet_outlined,
                    valor: soles(p.montoColocado),
                    etiqueta: 'Monto colocado',
                  ),
                  _Kpi(
                    icono: Icons.warning_amber_rounded,
                    valor: '${p.cuotasVencidas}',
                    etiqueta: 'Cuotas vencidas',
                    colorValor: p.cuotasVencidas > 0
                        ? _rojo
                        : CrediColors.verde,
                  ),
                ],
              ),
              _Titulo('Acciones'),
              _accion(
                Icons.edit_outlined,
                'Editar datos',
                'Cambia el nombre y el teléfono, por ejemplo si la cuenta pasa a otra persona',
                CrediColors.vino,
                _editar,
              ),
              _accion(
                p.suspendido
                    ? Icons.play_circle_outline
                    : Icons.pause_circle_outline,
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
              _accion(
                Icons.delete_outline,
                'Eliminar cuenta',
                'Borra la cuenta y todos sus datos',
                _rojo,
                _eliminar,
              ),
              const _Titulo('Clientes de este prestamista'),
              FutureBuilder<List<ClienteAdmin>>(
                future: _clientes,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return _Aviso(
                      texto: mensajeErrorAdmin(snap.error!),
                      icono: Icons.error_outline,
                      colorAviso: _rojo,
                      fondoAviso: _rojoSuave,
                      accion: 'Reintentar',
                      onTap: () =>
                          setState(() => _clientes = adminStore.clientesDe(p)),
                    );
                  }
                  final lista = snap.data ?? <ClienteAdmin>[];
                  if (lista.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'Este prestamista aún no tiene clientes',
                          style: TextStyle(color: CrediColors.muted),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: lista
                        .map(
                          (c) => _FilaCliente(c: c, mostrarPrestamista: false),
                        )
                        .toList(),
                  );
                },
              ),
              const _Titulo('Préstamos y fechas'),
              FutureBuilder<List<PrestamoAdmin>>(
                future: _prestamos,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return _Aviso(
                      texto: mensajeErrorAdmin(snap.error!),
                      icono: Icons.error_outline,
                      colorAviso: _rojo,
                      fondoAviso: _rojoSuave,
                      accion: 'Reintentar',
                      onTap: () =>
                          setState(() => _prestamos = adminStore.detalle(p)),
                    );
                  }
                  final lista = snap.data ?? <PrestamoAdmin>[];
                  if (lista.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'Este prestamista aún no tiene préstamos',
                          style: TextStyle(color: CrediColors.muted),
                        ),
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
    final fechas = [
      if (x.fecha.isNotEmpty) 'Prestado el ${x.fecha}',
      if (x.proximo.isNotEmpty) 'Próxima cuota ${x.proximo}',
      '${x.pagadas}/${x.cuotas} cuotas',
      if (x.frecuenciaTexto.isNotEmpty) x.frecuenciaTexto,
    ].join(' · ');
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        onTap: () {
          if (x.id.isEmpty) {
            aviso(context, 'Actualiza la cartera para ver las letras.');
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AdminCronogramaPage(prestamo: x)),
          );
        },
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${x.codigo} · ${x.cliente}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    fechas,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  soles(x.saldo),
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                ChipEstado(texto: x.estado.toUpperCase()),
              ],
            ),
            Icon(Icons.chevron_right, color: CrediColors.muted),
          ],
        ),
      ),
    );
  }

  Widget _dato(
    IconData icono,
    String etiqueta,
    String valor, {
    bool ultimo = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: ultimo ? 0 : 12),
      child: Row(
        children: [
          Icon(icono, size: 20, color: CrediColors.muted),
          SizedBox(width: 10),
          Text(etiqueta, style: TextStyle(color: CrediColors.muted)),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _accion(
    IconData icono,
    String titulo,
    String sub,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        onTap: _procesando ? null : onTap,
        child: Row(
          children: [
            Icon(icono, color: color),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(fontWeight: FontWeight.w700, color: color),
                  ),
                  Text(
                    sub,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            _procesando
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class AdminCronogramaPage extends StatefulWidget {
  const AdminCronogramaPage({super.key, required this.prestamo});

  final PrestamoAdmin prestamo;

  @override
  State<AdminCronogramaPage> createState() => _AdminCronogramaPageState();
}

class _AdminCronogramaPageState extends State<AdminCronogramaPage> {
  late Future<CronogramaAdmin> _cronograma = adminStore.cronograma(
    widget.prestamo.id,
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.prestamo;
    return Scaffold(
      appBar: barra(p.cliente),
      body: FutureBuilder<CronogramaAdmin>(
        future: _cronograma,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              padding: EdgeInsets.all(16),
              children: [
                _Aviso(
                  texto: mensajeErrorAdmin(snap.error!),
                  icono: Icons.error_outline,
                  colorAviso: _rojo,
                  fondoAviso: _rojoSuave,
                  accion: 'Reintentar',
                  onTap: () =>
                      setState(() => _cronograma = adminStore.cronograma(p.id)),
                ),
              ],
            );
          }
          final c = snap.data!;
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text(
                '#${p.codigo}',
                style: TextStyle(fontSize: 13, color: CrediColors.muted),
              ),
              SizedBox(height: 4),
              Text(
                p.fecha.isEmpty ? 'Préstamo' : 'Prestado el ${p.fecha}',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
              ),
              if (p.frecuenciaTexto.isNotEmpty)
                Text(
                  p.frecuenciaTexto,
                  style: TextStyle(color: CrediColors.muted),
                ),
              SizedBox(height: 12),
              _marcaFoto(
                'Documento del cliente',
                c.tieneDocumento,
                'DNI o carné. La foto no se abre aquí.',
              ),
              _marcaFoto(
                'Captura de Yape',
                c.tieneComprobante,
                'Del desembolso o de alguna cuota. Se ven abajo.',
              ),
              if (c.tieneComprobante) _CapturasPago(prestamoId: p.id),
              _marcaFoto(
                'Compromiso de pago',
                c.tieneCompromiso,
                'Firmado en el teléfono o PDF subido por el prestamista.',
              ),
              _Titulo('Letras'),
              if (c.letras.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'Este préstamo no tiene letras',
                      style: TextStyle(color: CrediColors.muted),
                    ),
                  ),
                ),
              ...c.letras.map(_letra),
            ],
          );
        },
      ),
    );
  }

  Widget _marcaFoto(String titulo, bool hay, String ayuda) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            Icon(
              hay ? Icons.check_circle : Icons.radio_button_unchecked,
              color: hay ? CrediColors.verde : _ambar,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    ayuda,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              hay ? 'Sí' : 'No',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: hay ? CrediColors.verde : _ambar,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _letra(LetraAdmin letra) {
    final estado = letra.pagada
        ? 'PAGADA'
        : letra.vencida
        ? 'VENCIDA'
        : 'PENDIENTE';
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Tarjeta(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cuota ${letra.numero.toString().padLeft(2, '0')}',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    letra.fecha.isEmpty ? 'Sin fecha' : letra.fecha,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  letra.pagada ? 'Pagada' : soles(letra.saldo),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: letra.vencida ? _rojo : CrediColors.texto,
                  ),
                ),
                SizedBox(height: 2),
                ChipEstado(texto: estado),
              ],
            ),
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
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Center(
              child: Text(
                'Reportes',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            SizedBox(height: 12),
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
                  SizedBox(width: 10),
                  Expanded(
                    child: _Kpi(
                      icono: Icons.credit_card,
                      valor: '${s.prestamosActivos}',
                      etiqueta: 'Préstamos activos',
                    ),
                  ),
                ],
              ),
              _Titulo('Estado de los prestamistas'),
              Tarjeta(
                child: Column(
                  children: [
                    _barraEstado('Activos', activos, total, CrediColors.verde),
                    SizedBox(height: 12),
                    _barraEstado('Suspendidos', suspendidos, total, _ambar),
                  ],
                ),
              ),
              _Titulo('Monto colocado por prestamista'),
              Tarjeta(
                child: Column(
                  children: ranking.map((p) {
                    final pct = maximo <= 0 ? 0.0 : (p.montoColocado / maximo);
                    return Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.nombre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                soles(p.montoColocado),
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct.clamp(0.0, 1.0),
                              minHeight: 10,
                              backgroundColor: CrediColors.superficieAlt,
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
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'No hay cuotas vencidas',
                      style: TextStyle(color: CrediColors.muted),
                    ),
                  ),
                ),
              ...s.conVencidas.map(
                (p) => _FilaPrestamista(
                  p: p,
                  extra: Text(
                    '${p.cuotasVencidas}',
                    style: TextStyle(
                      color: _rojo,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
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
              child: Text(
                etiqueta,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            Text(
              '$valor · ${(pct * 100).round()} %',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: CrediColors.superficieAlt,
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

void abrirActividad(BuildContext context) {
  adminStore.cargarActividad();
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: barra('Actividad'),
        body: const AdminActividadPage(),
      ),
    ),
  );
}

class AdminActividadPage extends StatelessWidget {
  const AdminActividadPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: adminStore,
      builder: (context, _) => _contenido(),
    );
  }

  Widget _contenido() {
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
            Center(
              child: Text(
                'Se ve igual en todos los dispositivos',
                style: TextStyle(color: CrediColors.muted),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: CrediColors.vino),
              ),
            ],
            const SizedBox(height: 12),
            if (lista.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Aún no hay cambios registrados',
                    style: TextStyle(color: CrediColors.muted),
                  ),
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
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _cerrando = true);
    try {
      await cancelarAvisosTelefono();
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
    final nombreMeta =
        usuario?.userMetadata?['nombre']?.toString().trim() ?? '';
    final nombre = nombreMeta.isEmpty ? 'Administrador' : nombreMeta;
    final correo = usuario?.email ?? correoAdministrador;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
            child: Text(
              'Más opciones',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: CrediColors.vinoBoton,
              child: Icon(
                Icons.admin_panel_settings,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              nombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          Center(
            child: Text(
              'Administrador',
              style: TextStyle(color: CrediColors.muted),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              correo,
              style: TextStyle(color: CrediColors.muted, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          _opcion(
            Icons.history,
            'Actividad',
            'Lo que has hecho como administrador',
            () => abrirActividad(context),
          ),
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
          ListenableBuilder(
            listenable: temaOscuro,
            builder: (context, _) => Tarjeta(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  temaOscuro.value
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  color: CrediColors.vino,
                ),
                title: const Text(
                  'Modo oscuro',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                value: temaOscuro.value,
                onChanged: (valor) async {
                  cambiarModoOscuro(valor);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('tema_oscuro', valor);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _cerrando ? null : _salir,
            child: Text(
              _cerrando ? 'Cerrando sesión...' : 'Cerrar sesión',
              style: TextStyle(
                color: CrediColors.vino,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcion(
    IconData icono,
    String titulo,
    String sub,
    VoidCallback onTap,
  ) {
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
                  Text(
                    titulo,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    sub,
                    style: TextStyle(color: CrediColors.muted, fontSize: 12),
                  ),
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
    aviso(
      context,
      'Parámetros guardados. Ya se aplican a los préstamos y al acceso.',
    );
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
              ayuda:
                  'Cada préstamo nuevo, hasta S/ 10,000. No es el total de la cartera.',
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
                title: const Text(
                  'Permitir registro de nuevos prestamistas',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Si lo desactivas, solo el admin podrá crear cuentas',
                ),
                value: registroAbierto,
                onChanged: (v) => setState(() => registroAbierto = v),
              ),
            ),
            const _Seccion('Notificaciones'),
            Tarjeta(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: CrediColors.vino,
                title: const Text(
                  'Recordatorios automáticos',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Avisar a los prestamistas antes del vencimiento',
                ),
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
        style: TextStyle(
          color: CrediColors.vino,
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Capturas de pago del préstamo. Se piden aparte porque pesan.
class _CapturasPago extends StatefulWidget {
  const _CapturasPago({required this.prestamoId});

  final String prestamoId;

  @override
  State<_CapturasPago> createState() => _CapturasPagoState();
}

class _CapturasPagoState extends State<_CapturasPago> {
  late Future<List<FotoPagoAdmin>> _fotos = adminStore.comprobantes(
    widget.prestamoId,
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FotoPagoAdmin>>(
      future: _fotos,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: LinearProgressIndicator(minHeight: 2),
          );
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _Aviso(
              texto: mensajeErrorAdmin(snap.error!),
              icono: Icons.error_outline,
              colorAviso: _rojo,
              fondoAviso: _rojoSuave,
              accion: 'Reintentar',
              onTap: () => setState(
                () => _fotos = adminStore.comprobantes(widget.prestamoId),
              ),
            ),
          );
        }
        final fotos = (snap.data ?? const <FotoPagoAdmin>[])
            .where((f) => f.bytes != null)
            .toList();
        if (fotos.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Titulo('Capturas de pago'),
            ...fotos.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Tarjeta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.titulo,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        f.fecha,
                        style: TextStyle(
                          color: CrediColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FotoGuardada(
                        bytes: f.bytes!,
                        titulo: f.titulo,
                        nombreArchivo: 'crediapp-pago-${f.id}',
                        alto: 200,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Revisión del documento del cliente (solo administrador)
// ---------------------------------------------------------------------------

class _BloqueDocumento extends StatefulWidget {
  const _BloqueDocumento({
    required this.c,
    required this.estado,
    required this.onCambio,
  });

  final ClienteAdmin c;
  final String estado;
  final ValueChanged<String> onCambio;

  @override
  State<_BloqueDocumento> createState() => _BloqueDocumentoState();
}

class _BloqueDocumentoState extends State<_BloqueDocumento> {
  bool _guardando = false;

  Color get _color => switch (widget.estado) {
    'verificado' => CrediColors.verde,
    'rechazado' => _rojo,
    _ => _ambar,
  };

  String get _titulo => switch (widget.estado) {
    'verificado' => 'Verificado',
    'rechazado' => 'Rechazado',
    _ => 'Pendiente de revisar',
  };

  String get _explicacion => switch (widget.estado) {
    'verificado' => 'Revisaste la foto y el número coincide con el cliente.',
    'rechazado' =>
      'La foto no es válida o no coincide. Revisa las fotos antes de seguir con este cliente.',
    _ => 'Mira las fotos y confirma que el número y la persona coinciden.',
  };

  Future<void> _cambiar(
    String nuevo,
    String titulo,
    String mensaje,
    String boton, {
    bool peligro = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(titulo),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: Text('Cancelar'),
          ),
          FilledButton(
            style: peligro
                ? FilledButton.styleFrom(backgroundColor: _rojo)
                : null,
            onPressed: () => Navigator.pop(d, true),
            child: Text(boton),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _guardando = true);
    try {
      await adminStore.verificarCliente(widget.c, nuevo);
      if (mounted) widget.onCambio(nuevo);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensajeErrorAdmin(e))));
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = widget.estado;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Titulo('Documento de identidad'),
        Tarjeta(
          franja: _color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.badge_outlined, color: _color),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _titulo,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _color,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6),
              Text(
                _explicacion,
                style: TextStyle(color: CrediColors.muted, fontSize: 12.5),
              ),
              SizedBox(height: 4),
              Text(
                widget.c.consentimiento.isEmpty
                    ? 'Autorización del cliente: sin constancia (cliente anterior).'
                    : 'Autorización del cliente: ${widget.c.consentimiento}',
                style: TextStyle(color: CrediColors.muted, fontSize: 12.5),
              ),
              SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _FotosDocumentoPage(c: widget.c),
                  ),
                ),
                icon: Icon(Icons.photo_library_outlined, size: 18),
                label: Text('Ver fotos del documento'),
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: CrediColors.verde,
                      ),
                      onPressed: _guardando || estado == 'verificado'
                          ? null
                          : () => _cambiar(
                              'verificado',
                              '¿Verificar este documento?',
                              'Confirma que la foto corresponde a ${widget.c.nombre} y que el número coincide.',
                              'Verificar',
                            ),
                      child: Text('Verificar'),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: _rojo),
                      onPressed: _guardando || estado == 'rechazado'
                          ? null
                          : () => _cambiar(
                              'rechazado',
                              '¿Rechazar este documento?',
                              'Úsalo si la foto no es válida, no coincide o parece falsa.',
                              'Rechazar',
                              peligro: true,
                            ),
                      child: Text('Rechazar'),
                    ),
                  ),
                ],
              ),
              if (estado != 'pendiente')
                TextButton(
                  onPressed: _guardando
                      ? null
                      : () => _cambiar(
                          'pendiente',
                          '¿Dejar pendiente?',
                          'El cliente vuelve a quedar sin revisar.',
                          'Dejar pendiente',
                        ),
                  child: Text('Dejar pendiente'),
                ),
              if (_guardando) LinearProgressIndicator(minHeight: 2),
            ],
          ),
        ),
      ],
    );
  }
}

class _FotosDocumentoPage extends StatefulWidget {
  const _FotosDocumentoPage({required this.c});

  final ClienteAdmin c;

  @override
  State<_FotosDocumentoPage> createState() => _FotosDocumentoPageState();
}

class _FotosDocumentoPageState extends State<_FotosDocumentoPage> {
  late Future<List<DocumentoCliente>> _docs = adminStore.documentosDe(widget.c);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: barra('Documento de ${widget.c.nombre}'),
      body: FutureBuilder<List<DocumentoCliente>>(
        future: _docs,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Padding(
              padding: EdgeInsets.all(16),
              child: _Aviso(
                texto: mensajeErrorAdmin(snap.error!),
                icono: Icons.error_outline,
                colorAviso: _rojo,
                fondoAviso: _rojoSuave,
                accion: 'Reintentar',
                onTap: () =>
                    setState(() => _docs = adminStore.documentosDe(widget.c)),
              ),
            );
          }
          final docs = snap.data ?? const <DocumentoCliente>[];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No hay fotos del documento de este cliente',
                style: TextStyle(color: CrediColors.muted),
              ),
            );
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              for (var i = 0; i < docs.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Tarjeta(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${docs[i].etiqueta} · foto ${i + 1}',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        SizedBox(height: 8),
                        FotoGuardada(
                          bytes: base64Decode(docs[i].contenido),
                          titulo: '${docs[i].etiqueta} · foto ${i + 1}',
                          nombreArchivo:
                              'crediapp-documento-${widget.c.id}-${i + 1}',
                          alto: 260,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Formulario para cambiar el nombre y el teléfono de una cuenta.
class _EditarPrestamistaDialog extends StatefulWidget {
  const _EditarPrestamistaDialog({
    required this.nombre,
    required this.telefono,
  });

  final String nombre;
  final String telefono;

  @override
  State<_EditarPrestamistaDialog> createState() =>
      _EditarPrestamistaDialogState();
}

class _EditarPrestamistaDialogState extends State<_EditarPrestamistaDialog> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.nombre);
  late final _telefono = TextEditingController(text: widget.telefono);

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (
      nombre: _nombre.text.trim(),
      telefono: _telefono.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar datos'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Campo(
                label: 'Nombre completo',
                controller: _nombre,
                validator: errorNombrePersona,
              ),
              Campo(
                label: 'Celular (opcional)',
                controller: _telefono,
                keyboard: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) => errorCelular(v, obligatorio: false),
              ),
              Text(
                'El correo de acceso no se cambia desde aquí. La persona verá estos datos la próxima vez que abra la app.',
                style: TextStyle(
                  color: CrediColors.muted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}
