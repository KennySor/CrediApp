import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data.dart';
import 'supabase_auth_service.dart';

// ---------------------------------------------------------------------------
// ROL ADMINISTRADOR · datos
// ---------------------------------------------------------------------------
// Se conecta a las funciones del script SQL "CrediAPP-admin-adaptado-v2.sql":
//   listar_prestamistas()                 -> lista con métricas
//   detalle_prestamista(p_id)             -> préstamos de un prestamista
//   cambiar_estado_prestamista(p_id, ...) -> 'activo' / 'suspendido'
//
// Igual que el resto del proyecto (TDD): AdminApi es el "Repository",
// SupabaseAdminApi la implementación real y en los tests se usa un Fake.

/// Correo del administrador. Debe coincidir con `es_administrador()` del SQL.
const correoAdministrador = 'administrador@crediapp.pe';

bool esCorreoAdmin(String? correo) =>
    (correo ?? '').trim().toLowerCase() == correoAdministrador;

/// Verifica si el usuario autenticado está registrado como administrador
/// en la tabla public.administradores de Supabase.
Future<bool> esAdmin(User? usuario) async {
  if (usuario == null) return false;

  try {
    final resultado =
        await Supabase.instance.client.rpc('es_administrador');

    return resultado == true;
  } catch (e) {
    debugPrint('Error al verificar el rol de administrador: $e');
    return false;
  }
}

enum EstadoPrestamista { activo, suspendido }

EstadoPrestamista estadoDesdeTexto(String? v) =>
    (v ?? '').toLowerCase() == 'suspendido'
        ? EstadoPrestamista.suspendido
        : EstadoPrestamista.activo;

String estadoATexto(EstadoPrestamista e) =>
    e == EstadoPrestamista.suspendido ? 'suspendido' : 'activo';

String etiquetaEstadoPrestamista(EstadoPrestamista e) =>
    e == EstadoPrestamista.suspendido ? 'SUSPENDIDO' : 'ACTIVO';

int _entero(dynamic v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

double _decimal(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

String _texto(dynamic v, [String porDefecto = '']) {
  final t = (v ?? '').toString().trim();
  return t.isEmpty ? porDefecto : t;
}

/// Fila de `listar_prestamistas()`.
class Prestamista {
  Prestamista({
    required this.id,
    required this.nombre,
    required this.correo,
    this.telefono = '',
    this.estado = EstadoPrestamista.activo,
    this.clientes = 0,
    this.prestamosActivos = 0,
    this.montoColocado = 0,
    this.cuotasVencidas = 0,
  });

  factory Prestamista.fromJson(Map<String, dynamic> j) => Prestamista(
        id: _texto(j['id']),
        nombre: _texto(j['nombre'], 'Prestamista'),
        correo: _texto(j['correo']),
        telefono: _texto(j['telefono']),
        estado: estadoDesdeTexto(j['estado']?.toString()),
        clientes: _entero(j['clientes']),
        prestamosActivos: _entero(j['prestamos_activos']),
        montoColocado: _decimal(j['monto_colocado']),
        cuotasVencidas: _entero(j['cuotas_vencidas']),
      );

  final String id;
  final String nombre;
  final String correo;
  final String telefono;
  EstadoPrestamista estado;
  final int clientes;
  final int prestamosActivos;
  final double montoColocado;
  final int cuotasVencidas;

  bool get suspendido => estado == EstadoPrestamista.suspendido;

  String get iniciales {
    final partes =
        nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }
}

/// Fila de `detalle_prestamista()`.
class PrestamoAdmin {
  PrestamoAdmin({
    required this.codigo,
    required this.cliente,
    required this.frecuencia,
    required this.fecha,
    required this.estado,
    required this.cuotas,
    required this.pagadas,
    required this.saldo,
  });

  factory PrestamoAdmin.fromJson(Map<String, dynamic> j) => PrestamoAdmin(
        codigo: _texto(j['codigo'], '----'),
        cliente: _texto(j['cliente'], 'Cliente'),
        frecuencia: _texto(j['frecuencia']),
        fecha: _texto(j['fecha']),
        estado: _texto(j['estado'], 'activo').toLowerCase(),
        cuotas: _entero(j['cuotas']),
        pagadas: _entero(j['pagadas']),
        saldo: _decimal(j['saldo']),
      );

  final String codigo;
  final String cliente;
  final String frecuencia;
  final String fecha;
  final String estado;
  final int cuotas;
  final int pagadas;
  final double saldo;

  String get frecuenciaTexto => frecuencia.isEmpty
      ? ''
      : frecuencia[0].toUpperCase() + frecuencia.substring(1).toLowerCase();
}

enum TipoActividad { cuenta, seguridad }

/// Acción hecha por el admin durante la sesión actual.
class Actividad {
  Actividad({
    required this.accion,
    required this.fecha,
    required this.hora,
    required this.tipo,
  });

  final String accion;
  final String fecha;
  final String hora;
  final TipoActividad tipo;
}

/// Parámetros globales (vista previa: aún no se guardan en Supabase).
class ParametrosSistema {
  double tasaMaxima = 20;
  int cuotasMaximas = 24;
  double montoMaximo = 10000;
  int intentosLogin = 5;
  int segundosBloqueo = 30;
  bool registroAbierto = true;
  bool recordatoriosAutomaticos = true;
  int diasAvisoVencimiento = 3;
}

// ---------------------------------------------------------------------------
// Acceso a datos
// ---------------------------------------------------------------------------

abstract class AdminApi {
  Future<List<Prestamista>> listarPrestamistas();
  Future<List<PrestamoAdmin>> detallePrestamista(String id);
  Future<void> cambiarEstado(String id, EstadoPrestamista estado);
  Future<void> enviarRecuperacion(String correo);
}

class SupabaseAdminApi implements AdminApi {
  SupabaseClient get _db => Supabase.instance.client;

  static dynamic _json(dynamic v) => v is String ? jsonDecode(v) : v;

  @override
  Future<List<Prestamista>> listarPrestamistas() async {
    final r = _json(await _db.rpc('listar_prestamistas'));
    return (r as List? ?? const [])
        .map((f) => Prestamista.fromJson(Map<String, dynamic>.from(f as Map)))
        .toList();
  }

  @override
  Future<List<PrestamoAdmin>> detallePrestamista(String id) async {
    final r = _json(await _db.rpc('detalle_prestamista', params: {'p_id': id}));
    final lista = (r is Map ? r['prestamos'] : null) as List? ?? const [];
    return lista
        .map((f) => PrestamoAdmin.fromJson(Map<String, dynamic>.from(f as Map)))
        .toList();
  }

  @override
  Future<void> cambiarEstado(String id, EstadoPrestamista estado) async {
    await _db.rpc('cambiar_estado_prestamista', params: {
      'p_id': id,
      'p_estado': estadoATexto(estado),
    });
  }

  @override
  Future<void> enviarRecuperacion(String correo) =>
      supabaseAuthService.recuperarClave(correo);
}

/// Traduce errores de Supabase a mensajes entendibles.
String mensajeErrorAdmin(Object e) {
  final texto = e is PostgrestException ? e.message : e.toString();
  final t = texto.toLowerCase();
  final codigo = e is PostgrestException ? e.code : null;
  if (codigo == 'PGRST202' || t.contains('could not find the function')) {
    return 'Falta ejecutar el script SQL de administración en Supabase.';
  }
  if (t.contains('no tienes permiso')) {
    return 'Esta cuenta no tiene permisos de administrador en Supabase.';
  }
  if (t.contains('socket') || t.contains('failed host') || t.contains('network')) {
    return 'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
  }
  return texto;
}

// ---------------------------------------------------------------------------
// Estado del panel de administración
// ---------------------------------------------------------------------------

class AdminStore extends ChangeNotifier {
  AdminStore({AdminApi? api}) : _api = api;

  AdminApi? _api;
  AdminApi get api => _api ??= SupabaseAdminApi();

  final prestamistas = <Prestamista>[];
  final actividad = <Actividad>[];
  final parametros = ParametrosSistema();

  bool cargando = false;
  bool cargado = false;
  String? error;

  // ----------------------------- Consultas -----------------------------

  int contar(EstadoPrestamista e) =>
      prestamistas.where((p) => p.estado == e).length;

  int get totalClientes => prestamistas.fold(0, (s, p) => s + p.clientes);

  int get prestamosActivos =>
      prestamistas.fold(0, (s, p) => s + p.prestamosActivos);

  double get montoColocado =>
      prestamistas.fold(0, (s, p) => s + p.montoColocado);

  int get cuotasVencidas =>
      prestamistas.fold(0, (s, p) => s + p.cuotasVencidas);

  /// Prestamistas con al menos una cuota vencida, de más a menos.
  List<Prestamista> get conVencidas =>
      prestamistas.where((p) => p.cuotasVencidas > 0).toList()
        ..sort((a, b) => b.cuotasVencidas.compareTo(a.cuotasVencidas));

  List<Prestamista> get rankingColocado => [...prestamistas]
    ..sort((a, b) => b.montoColocado.compareTo(a.montoColocado));

  // ----------------------------- Acciones ------------------------------

  Future<void> cargar() async {
    if (cargando) return;
    cargando = true;
    error = null;
    notifyListeners();
    try {
      final lista = await api.listarPrestamistas();
      prestamistas
        ..clear()
        ..addAll(lista);
      cargado = true;
    } catch (e, st) {
      debugPrint('Error al cargar prestamistas: $e');
      debugPrintStack(stackTrace: st);
      error = mensajeErrorAdmin(e);
    } finally {
      cargando = false;
      notifyListeners();
    }
  }

  Future<List<PrestamoAdmin>> detalle(Prestamista p) =>
      api.detallePrestamista(p.id);

  /// Suspende o reactiva. Lanza el error para que la pantalla lo muestre.
  Future<void> cambiarEstado(Prestamista p, EstadoPrestamista nuevo) async {
    if (p.estado == nuevo) return;
    await api.cambiarEstado(p.id, nuevo);
    p.estado = nuevo;
    _registrar(
      '${nuevo == EstadoPrestamista.suspendido ? 'Suspendió' : 'Reactivó'} la cuenta de ${p.nombre}',
      TipoActividad.cuenta,
    );
    notifyListeners();
  }

  Future<void> enviarRecuperacion(Prestamista p) async {
    await api.enviarRecuperacion(p.correo);
    _registrar('Envió enlace de recuperación a ${p.correo}',
        TipoActividad.seguridad);
    notifyListeners();
  }

  void guardarParametros() {
    _registrar('Actualizó los parámetros del sistema (vista previa)',
        TipoActividad.seguridad);
    notifyListeners();
  }

  /// Limpia todo al cerrar sesión.
  void reiniciar() {
    prestamistas.clear();
    actividad.clear();
    cargado = false;
    cargando = false;
    error = null;
    notifyListeners();
  }

  void _registrar(String accion, TipoActividad tipo) {
    final ahora = DateTime.now();
    actividad.insert(
      0,
      Actividad(
        accion: accion,
        fecha: hoyTexto(),
        hora:
            '${ahora.hour.toString().padLeft(2, '0')}:${ahora.minute.toString().padLeft(2, '0')}',
        tipo: tipo,
      ),
    );
  }
}

/// Instancia única del panel de administración.
final adminStore = AdminStore();
