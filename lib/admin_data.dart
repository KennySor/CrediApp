import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'avisos_telefono.dart';
import 'data.dart';
import 'documentos_cliente.dart';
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
    final resultado = await Supabase.instance.client.rpc('es_administrador');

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
  String nombre;
  final String correo;
  String telefono;
  EstadoPrestamista estado;
  final int clientes;
  final int prestamosActivos;
  final double montoColocado;
  final int cuotasVencidas;

  bool get suspendido => estado == EstadoPrestamista.suspendido;

  String get iniciales {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }
}

/// KPIs de un prestamista (RPC `indicadores_admin`).
class IndicadoresPrestamistaAdmin {
  const IndicadoresPrestamistaAdmin({
    required this.id,
    required this.nombre,
    this.clientes = 0,
    this.creditosEnCurso = 0,
    this.creditosAlDia = 0,
    this.creditosEnAtraso = 0,
    this.montoColocado = 0,
    this.cuotasVencidas = 0,
    this.montoEnMora = 0,
    this.clientesEnMora = 0,
    this.letrasATiempo = 0,
    this.letrasConRetraso = 0,
    this.cobradoMes = 0,
    this.porCobrarHoy = 0,
  });

  factory IndicadoresPrestamistaAdmin.fromJson(Map<String, dynamic> j) =>
      IndicadoresPrestamistaAdmin(
        id: _texto(j['id']),
        nombre: _texto(j['nombre'], 'Prestamista'),
        clientes: _entero(j['clientes']),
        creditosEnCurso: _entero(j['creditos_en_curso']),
        creditosAlDia: _entero(j['creditos_al_dia']),
        creditosEnAtraso: _entero(j['creditos_en_atraso']),
        montoColocado: _decimal(j['monto_colocado']),
        cuotasVencidas: _entero(j['cuotas_vencidas']),
        montoEnMora: _decimal(j['monto_en_mora']),
        clientesEnMora: _entero(j['clientes_en_mora']),
        letrasATiempo: _entero(j['letras_a_tiempo']),
        letrasConRetraso: _entero(j['letras_con_retraso']),
        cobradoMes: _decimal(j['cobrado_mes']),
        porCobrarHoy: _decimal(j['por_cobrar_hoy']),
      );

  final String id;
  final String nombre;
  final int clientes;
  final int creditosEnCurso;
  final int creditosAlDia;
  final int creditosEnAtraso;
  final double montoColocado;
  final int cuotasVencidas;
  final double montoEnMora;
  final int clientesEnMora;
  final int letrasATiempo;
  final int letrasConRetraso;
  final double cobradoMes;
  final double porCobrarHoy;

  double get porcentajePuntualidad {
    final total = letrasATiempo + letrasConRetraso;
    if (total == 0) return 0;
    return (letrasATiempo * 100) / total;
  }
}

/// Un mes de cobros en los indicadores del administrador.
class CobroMesAdmin {
  const CobroMesAdmin({
    required this.anio,
    required this.mes,
    required this.total,
  });

  factory CobroMesAdmin.fromJson(Map<String, dynamic> j) => CobroMesAdmin(
    anio: _entero(j['anio']),
    mes: _entero(j['mes']),
    total: _decimal(j['total']),
  );

  final int anio;
  final int mes;
  final double total;

  DateTime get fecha => DateTime(anio, mes, 1);
}

/// Totales de plataforma + detalle por prestamista (`indicadores_admin`).
class IndicadoresAdmin {
  const IndicadoresAdmin({
    this.prestamistasActivos = 0,
    this.clientes = 0,
    this.creditosEnCurso = 0,
    this.creditosAlDia = 0,
    this.creditosEnAtraso = 0,
    this.montoColocado = 0,
    this.cuotasVencidas = 0,
    this.montoEnMora = 0,
    this.clientesEnMora = 0,
    this.letrasATiempo = 0,
    this.letrasConRetraso = 0,
    this.cobradoMes = 0,
    this.porCobrarHoy = 0,
    this.cobradoPorMes = const [],
    this.porPrestamista = const [],
  });

  factory IndicadoresAdmin.fromJson(Map<String, dynamic> j) {
    final plat = j['plataforma'] is Map
        ? Map<String, dynamic>.from(j['plataforma'] as Map)
        : const <String, dynamic>{};
    final lista = (j['prestamistas'] is List ? j['prestamistas'] as List : const [])
        .whereType<Map>()
        .map(
          (f) => IndicadoresPrestamistaAdmin.fromJson(
            Map<String, dynamic>.from(f),
          ),
        )
        .toList();
    final meses = (plat['cobrado_por_mes'] is List
            ? plat['cobrado_por_mes'] as List
            : const [])
        .whereType<Map>()
        .map((f) => CobroMesAdmin.fromJson(Map<String, dynamic>.from(f)))
        .toList();
    return IndicadoresAdmin(
      prestamistasActivos: _entero(plat['prestamistas_activos']),
      clientes: _entero(plat['clientes']),
      creditosEnCurso: _entero(plat['creditos_en_curso']),
      creditosAlDia: _entero(plat['creditos_al_dia']),
      creditosEnAtraso: _entero(plat['creditos_en_atraso']),
      montoColocado: _decimal(plat['monto_colocado']),
      cuotasVencidas: _entero(plat['cuotas_vencidas']),
      montoEnMora: _decimal(plat['monto_en_mora']),
      clientesEnMora: _entero(plat['clientes_en_mora']),
      letrasATiempo: _entero(plat['letras_a_tiempo']),
      letrasConRetraso: _entero(plat['letras_con_retraso']),
      cobradoMes: _decimal(plat['cobrado_mes']),
      porCobrarHoy: _decimal(plat['por_cobrar_hoy']),
      cobradoPorMes: meses,
      porPrestamista: lista,
    );
  }

  final int prestamistasActivos;
  final int clientes;
  final int creditosEnCurso;
  final int creditosAlDia;
  final int creditosEnAtraso;
  final double montoColocado;
  final int cuotasVencidas;
  final double montoEnMora;
  final int clientesEnMora;
  final int letrasATiempo;
  final int letrasConRetraso;
  final double cobradoMes;
  final double porCobrarHoy;
  final List<CobroMesAdmin> cobradoPorMes;
  final List<IndicadoresPrestamistaAdmin> porPrestamista;

  double get porcentajePuntualidad {
    final total = letrasATiempo + letrasConRetraso;
    if (total == 0) return 0;
    return (letrasATiempo * 100) / total;
  }

  IndicadoresPrestamistaAdmin? dePrestamista(String id) {
    for (final p in porPrestamista) {
      if (p.id == id) return p;
    }
    return null;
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
    this.proximo = '',
    this.id = '',
    this.orden = 0,
    this.observaciones = const [],
  });

  factory PrestamoAdmin.fromJson(Map<String, dynamic> j) => PrestamoAdmin(
    id: _texto(j['id']),
    codigo: _texto(j['codigo'], '----'),
    cliente: _texto(j['cliente'], 'Cliente'),
    frecuencia: _texto(j['frecuencia']),
    fecha: _texto(j['fecha']),
    estado: _texto(j['estado'], 'activo').toLowerCase(),
    cuotas: _entero(j['cuotas']),
    pagadas: _entero(j['pagadas']),
    saldo: _decimal(j['saldo']),
    proximo: _texto(j['proximo_vencimiento']),
    orden: _entero(j['orden']),
    observaciones:
        (j['observaciones'] is List ? j['observaciones'] as List : const [])
            .whereType<Map>()
            .map(
              (o) => ObservacionAdmin(
                texto: _texto(o['texto']),
                fecha: _texto(o['fecha']),
              ),
            )
            .where((o) => o.texto.isNotEmpty)
            .toList(),
  );

  /// 1 = primer préstamo vigente del cliente, 2 = segundo, 0 = ya terminó.
  final int orden;

  /// Notas que escribió el prestamista sobre este préstamo.
  final List<ObservacionAdmin> observaciones;

  bool get esSegundo => orden == 2;

  final String id;
  final String codigo;
  final String cliente;
  final String frecuencia;
  final String fecha;
  final String proximo;
  final String estado;
  final int cuotas;
  final int pagadas;
  final double saldo;

  String get frecuenciaTexto => frecuencia.isEmpty
      ? ''
      : frecuencia[0].toUpperCase() + frecuencia.substring(1).toLowerCase();
}

class ObservacionAdmin {
  const ObservacionAdmin({required this.texto, this.fecha = ''});

  final String texto;
  final String fecha;
}

/// Un pago que el prestamista anotó a este cliente.
class PagoAdmin {
  PagoAdmin({
    required this.fecha,
    required this.monto,
    required this.codigo,
    required this.cuota,
    this.tipo = '',
    this.observacion = '',
    this.fechaVence = '',
  });

  factory PagoAdmin.fromJson(Map<String, dynamic> j) => PagoAdmin(
    fecha: _texto(j['fecha']),
    monto: _decimal(j['monto']),
    codigo: _texto(j['codigo'], '----'),
    cuota: _entero(j['cuota']),
    tipo: _texto(j['tipo']),
    observacion: _texto(j['observacion']),
    fechaVence: _texto(j['fecha_vence']),
  );

  final String fecha;
  final double monto;
  final String codigo;
  final int cuota;
  final String tipo;
  final String observacion;

  /// Vencimiento de la cuota (para AL DÍA / CON RETRASO).
  final String fechaVence;

  /// true = pagó después del vencimiento; false = a tiempo; null = no comparable.
  bool? get conRetraso {
    final pago = parseFecha(fecha);
    final vence = parseFecha(fechaVence);
    if (pago == null || vence == null) return null;
    final diaPago = DateTime(pago.year, pago.month, pago.day);
    final diaVence = DateTime(vence.year, vence.month, vence.day);
    return diaPago.isAfter(diaVence);
  }
}

/// Todo lo que el administrador ve de un cliente: préstamos y pagos.
class HistorialClienteAdmin {
  HistorialClienteAdmin({this.prestamos = const [], this.pagos = const []});

  factory HistorialClienteAdmin.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> filas(dynamic v) => (v is List ? v : const [])
        .whereType<Map>()
        .map((f) => Map<String, dynamic>.from(f))
        .toList();
    return HistorialClienteAdmin(
      prestamos: filas(j['prestamos']).map(PrestamoAdmin.fromJson).toList(),
      pagos: filas(j['pagos']).map(PagoAdmin.fromJson).toList(),
    );
  }

  final List<PrestamoAdmin> prestamos;
  final List<PagoAdmin> pagos;

  /// Cuántos préstamos tiene vigentes (activos o atrasados).
  int get vigentes => prestamos.where((p) => p.orden > 0).length;
}

/// Fila de `clientes_admin()`: un cliente y a qué prestamista pertenece.
class ClienteAdmin {
  ClienteAdmin({
    required this.id,
    required this.prestamistaId,
    required this.prestamista,
    required this.nombre,
    this.documento = '',
    this.telefono = '',
    this.direccion = '',
    this.prestamos = 0,
    this.prestamosActivos = 0,
    this.saldo = 0,
    this.cuotasVencidas = 0,
    this.verificacion = 'pendiente',
    this.consentimiento = '',
  });

  factory ClienteAdmin.fromJson(Map<String, dynamic> j) => ClienteAdmin(
    id: _texto(j['id']),
    prestamistaId: _texto(j['prestamista_id']),
    prestamista: _texto(j['prestamista'], 'Prestamista'),
    nombre: _texto(j['nombre'], 'Cliente'),
    documento: _texto(j['documento']),
    telefono: _texto(j['telefono']),
    direccion: _texto(j['direccion']),
    prestamos: _entero(j['prestamos']),
    prestamosActivos: _entero(j['prestamos_activos']),
    saldo: _decimal(j['saldo']),
    cuotasVencidas: _entero(j['cuotas_vencidas']),
    verificacion: _texto(j['verificacion'], 'pendiente'),
    consentimiento: _texto(j['consentimiento']),
  );

  final String id;
  final String prestamistaId;
  String prestamista;
  final String nombre;
  final String documento;
  final String telefono;
  final String direccion;
  final int prestamos;
  final int prestamosActivos;
  final double saldo;
  final int cuotasVencidas;

  /// 'pendiente', 'verificado' o 'rechazado' (lo marca el administrador
  /// después de revisar la foto del documento).
  final String verificacion;

  /// Fecha y hora en que el prestamista confirmó que el cliente autorizó
  /// guardar su documento. Vacío en clientes anteriores a esa constancia.
  final String consentimiento;

  bool get docPendiente => verificacion == 'pendiente';
  bool get docVerificado => verificacion == 'verificado';
  bool get docRechazado => verificacion == 'rechazado';

  ClienteAdmin conVerificacion(String nuevo) => ClienteAdmin(
    id: id,
    prestamistaId: prestamistaId,
    prestamista: prestamista,
    nombre: nombre,
    documento: documento,
    telefono: telefono,
    direccion: direccion,
    prestamos: prestamos,
    prestamosActivos: prestamosActivos,
    saldo: saldo,
    cuotasVencidas: cuotasVencidas,
    verificacion: nuevo,
    consentimiento: consentimiento,
  );

  String get iniciales {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) return partes.first[0].toUpperCase();
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }

  /// Tiene dos préstamos vigentes: va por el segundo y es el máximo permitido.
  bool get enSegundoPrestamo => prestamosActivos >= 2;

  /// Texto para buscar: nombre, documento, teléfono y prestamista.
  String get textoBusqueda =>
      '$nombre $documento $telefono $prestamista'.toLowerCase();
}

/// Una letra del cronograma que ve el administrador. Sin fotos.
class LetraAdmin {
  LetraAdmin({
    required this.numero,
    required this.fecha,
    required this.estado,
    required this.monto,
    required this.saldo,
  });

  factory LetraAdmin.fromJson(Map<String, dynamic> j) => LetraAdmin(
    numero: _entero(j['numero']),
    fecha: _texto(j['fecha']),
    estado: _texto(j['estado'], 'pendiente').toLowerCase(),
    monto: _decimal(j['monto']),
    saldo: _decimal(j['saldo']),
  );

  final int numero;
  final String fecha;
  final String estado;
  final double monto;
  final double saldo;

  bool get pagada => estado == 'pagada' || saldo <= 0.001;
  bool get vencida => !pagada && estado == 'vencida';
}

/// Captura de pago que el prestamista guardó (Yape u otra foto).
class FotoPagoAdmin {
  const FotoPagoAdmin({
    required this.id,
    required this.fecha,
    required this.contenido,
    this.cuotaNumero,
  });

  factory FotoPagoAdmin.fromJson(Map<String, dynamic> j) => FotoPagoAdmin(
    id: (j['id'] ?? '').toString(),
    fecha: (j['fecha'] ?? '').toString(),
    contenido: (j['contenido'] ?? '').toString(),
    cuotaNumero: (j['cuota_numero'] as num?)?.toInt(),
  );

  final String id;
  final String fecha;
  final String contenido;

  /// null = foto de cuando se entregó el préstamo.
  final int? cuotaNumero;

  Uint8List? get bytes {
    try {
      final b = base64Decode(contenido);
      return b.length >= 100 ? b : null;
    } catch (_) {
      return null;
    }
  }

  String get titulo => cuotaNumero == null
      ? 'Entrega del préstamo'
      : 'Cobro de la cuota $cuotaNumero';
}

/// Cronograma de un préstamo: letras y si el prestamista adjuntó fotos.
class CronogramaAdmin {
  CronogramaAdmin({
    required this.tieneDocumento,
    required this.tieneComprobante,
    this.tieneCompromiso = false,
    required this.letras,
  });

  factory CronogramaAdmin.fromJson(Map<String, dynamic> j) {
    final lista = j['letras'];
    return CronogramaAdmin(
      tieneDocumento: j['tiene_documento'] == true,
      tieneComprobante: j['tiene_comprobante'] == true,
      tieneCompromiso: j['tiene_compromiso'] == true,
      letras: (lista is List ? lista : const [])
          .whereType<Map>()
          .map((f) => LetraAdmin.fromJson(Map<String, dynamic>.from(f)))
          .toList(),
    );
  }

  final bool tieneDocumento;
  final bool tieneComprobante;
  final bool tieneCompromiso;
  final List<LetraAdmin> letras;
}

enum TipoActividad { cuenta, seguridad }

/// Acción del administrador. Se guarda en la tabla `actividad_admin`
/// de Supabase, así que se ve igual en todos los dispositivos.
class Actividad {
  Actividad({
    required this.accion,
    required this.fecha,
    required this.hora,
    required this.tipo,
  });

  factory Actividad.fromJson(Map<String, dynamic> json) => Actividad(
    accion: (json['accion'] ?? '').toString(),
    fecha: (json['fecha'] ?? '').toString(),
    hora: (json['hora'] ?? '').toString(),
    tipo: (json['tipo'] ?? '') == 'seguridad'
        ? TipoActividad.seguridad
        : TipoActividad.cuenta,
  );

  final String accion;
  final String fecha;
  final String hora;
  final TipoActividad tipo;

  Map<String, dynamic> toJson() => {
    'accion': accion,
    'fecha': fecha,
    'hora': hora,
    'tipo': tipo == TipoActividad.seguridad ? 'seguridad' : 'cuenta',
  };
}

/// Límites que el administrador define y la app aplica a los prestamistas.
class ParametrosSistema {
  double tasaMaxima = 100;
  int cuotasMaximas = 52;
  double montoMaximo = 10000;
  int intentosLogin = 5;
  int segundosBloqueo = 30;
  bool registroAbierto = true;
  bool recordatoriosAutomaticos = true;
  int diasAvisoVencimiento = 3;

  Map<String, dynamic> toJson() => {
    'tasaMaxima': tasaMaxima,
    'cuotasMaximas': cuotasMaximas,
    'montoMaximo': montoMaximo,
    'intentosLogin': intentosLogin,
    'segundosBloqueo': segundosBloqueo,
    'registroAbierto': registroAbierto,
    'recordatoriosAutomaticos': recordatoriosAutomaticos,
    'diasAvisoVencimiento': diasAvisoVencimiento,
  };

  void cargarDesde(Map<String, dynamic> json) {
    tasaMaxima = _decimal(json['tasaMaxima']);
    if (tasaMaxima <= 0) tasaMaxima = 100;
    cuotasMaximas = _entero(json['cuotasMaximas']);
    if (cuotasMaximas <= 0) cuotasMaximas = 52;
    montoMaximo = _decimal(json['montoMaximo']);
    if (montoMaximo <= 0 || montoMaximo > AppStore.maximoPorPrestamo) {
      montoMaximo = AppStore.maximoPorPrestamo;
    }
    intentosLogin = _entero(json['intentosLogin']);
    if (intentosLogin <= 0) intentosLogin = 5;
    segundosBloqueo = _entero(json['segundosBloqueo']);
    if (segundosBloqueo < 0) segundosBloqueo = 30;
    registroAbierto = json['registroAbierto'] != false;
    recordatoriosAutomaticos = json['recordatoriosAutomaticos'] != false;
    diasAvisoVencimiento = _entero(json['diasAvisoVencimiento']);
    if (diasAvisoVencimiento <= 0) diasAvisoVencimiento = 3;
  }
}

// ---------------------------------------------------------------------------
// Acceso a datos
// ---------------------------------------------------------------------------

abstract class AdminApi {
  Future<List<Prestamista>> listarPrestamistas();
  Future<List<PrestamoAdmin>> detallePrestamista(String id);
  Future<CronogramaAdmin> cronogramaPrestamo(String prestamoId);
  Future<List<FotoPagoAdmin>> comprobantesPrestamo(String prestamoId);

  /// Clientes de un prestamista, o de todos si [prestamistaId] es null.
  Future<List<ClienteAdmin>> clientes({String? prestamistaId});
  Future<HistorialClienteAdmin> historialCliente(String clienteId);
  Future<void> cambiarEstado(String id, EstadoPrestamista estado);
  Future<void> eliminarPrestamista(String id);

  /// Cambia el nombre y el teléfono de la cuenta de un prestamista.
  Future<void> editarPrestamista(String id, String nombre, String telefono);

  /// Borra un cliente y, si tiene préstamos, todo lo que cuelga de ellos.
  Future<void> eliminarCliente(String clienteId);
  Future<void> enviarRecuperacion(String correo);

  /// Fotos del documento de un cliente (solo las ve el administrador).
  Future<List<DocumentoCliente>> documentosCliente(String clienteId);

  /// Marca la foto del documento como 'verificado', 'rechazado' o 'pendiente'.
  Future<void> verificarCliente(String clienteId, String estado);

  /// Historial compartido (tabla `actividad_admin`), del más reciente al más antiguo.
  Future<List<Actividad>> listarActividad({int limite = 100});
  Future<void> registrarActividad(Actividad a);

  /// Límites compartidos (tabla `parametros_sistema`, columna `datos`).
  /// Devuelve null si todavía no hay ninguno guardado.
  Future<Map<String, dynamic>?> leerParametros();
  Future<void> guardarParametros(Map<String, dynamic> datos);

  /// Totales de cartera y KPIs por prestamista.
  Future<IndicadoresAdmin> indicadores();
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
  Future<List<FotoPagoAdmin>> comprobantesPrestamo(String prestamoId) async {
    final r = _json(
      await _db.rpc(
        'comprobantes_admin',
        params: {'p_prestamo_id': prestamoId},
      ),
    );
    if (r is! List) return const [];
    return r
        .whereType<Map>()
        .map((f) => FotoPagoAdmin.fromJson(Map<String, dynamic>.from(f)))
        .toList();
  }

  @override
  Future<CronogramaAdmin> cronogramaPrestamo(String prestamoId) async {
    final r = _json(
      await _db.rpc('cronograma_admin', params: {'p_prestamo_id': prestamoId}),
    );
    if (r is Map) return CronogramaAdmin.fromJson(Map<String, dynamic>.from(r));
    return CronogramaAdmin(
      tieneDocumento: false,
      tieneComprobante: false,
      letras: const [],
    );
  }

  @override
  Future<List<ClienteAdmin>> clientes({String? prestamistaId}) async {
    final r = _json(
      await _db.rpc('clientes_admin', params: {'p_prestamista': prestamistaId}),
    );
    return (r as List? ?? const [])
        .map((f) => ClienteAdmin.fromJson(Map<String, dynamic>.from(f as Map)))
        .toList();
  }

  @override
  Future<HistorialClienteAdmin> historialCliente(String clienteId) async {
    final r = _json(
      await _db.rpc(
        'historial_cliente_admin',
        params: {'p_cliente_id': clienteId},
      ),
    );
    if (r is Map) {
      return HistorialClienteAdmin.fromJson(Map<String, dynamic>.from(r));
    }
    return HistorialClienteAdmin();
  }

  @override
  Future<void> cambiarEstado(String id, EstadoPrestamista estado) async {
    await _db.rpc(
      'cambiar_estado_prestamista',
      params: {'p_id': id, 'p_estado': estadoATexto(estado)},
    );
  }

  @override
  Future<List<DocumentoCliente>> documentosCliente(String clienteId) async {
    final r = _json(
      await _db.rpc(
        'documentos_cliente_admin',
        params: {'p_cliente_id': clienteId},
      ),
    );
    if (r is! List) return const [];
    return r
        .whereType<Map>()
        .map(
          (f) => DocumentoCliente(
            id: (f['id'] ?? '').toString(),
            tipo: (f['tipo'] ?? 'dni').toString(),
            contenido: (f['contenido'] ?? '').toString(),
          ),
        )
        .where((d) => d.contenido.isNotEmpty)
        .toList();
  }

  @override
  Future<void> verificarCliente(String clienteId, String estado) async {
    await _db.rpc(
      'verificar_cliente_admin',
      params: {'p_cliente_id': clienteId, 'p_estado': estado},
    );
  }

  @override
  Future<void> eliminarPrestamista(String id) async {
    await _db.rpc('eliminar_prestamista', params: {'p_id': id});
  }

  @override
  Future<void> eliminarCliente(String clienteId) async {
    await _db.rpc('eliminar_cliente', params: {'p_id': clienteId});
  }

  @override
  Future<void> editarPrestamista(
    String id,
    String nombre,
    String telefono,
  ) async {
    await _db.rpc(
      'editar_prestamista',
      params: {'p_id': id, 'p_nombre': nombre, 'p_telefono': telefono},
    );
  }

  @override
  Future<void> enviarRecuperacion(String correo) =>
      supabaseAuthService.recuperarClave(correo);

  // Funciones SQL ya existentes en Supabase (validan el rol en el servidor):
  //   listar_actividad_admin()                            -> historial
  //   registrar_actividad_admin(p_accion, p_tipo, p_fecha, p_hora)
  //   leer_parametros()                                   -> json ({} si no hay)
  //   guardar_parametros(p_datos json)

  @override
  Future<List<Actividad>> listarActividad({int limite = 100}) async {
    final r = _json(await _db.rpc('listar_actividad_admin'));
    final lista = (r as List? ?? const [])
        .whereType<Map>()
        .map((f) => Actividad.fromJson(Map<String, dynamic>.from(f)))
        .toList();
    return lista.length > limite ? lista.sublist(0, limite) : lista;
  }

  @override
  Future<void> registrarActividad(Actividad a) async {
    await _db.rpc(
      'registrar_actividad_admin',
      params: {
        'p_accion': a.accion,
        'p_tipo': a.toJson()['tipo'],
        'p_fecha': a.fecha,
        'p_hora': a.hora,
      },
    );
  }

  @override
  Future<Map<String, dynamic>?> leerParametros() async {
    final r = _json(await _db.rpc('leer_parametros'));
    return r is Map ? Map<String, dynamic>.from(r) : null;
  }

  @override
  Future<void> guardarParametros(Map<String, dynamic> datos) async {
    await _db.rpc('guardar_parametros', params: {'p_datos': datos});
  }

  @override
  Future<IndicadoresAdmin> indicadores() async {
    final r = _json(await _db.rpc('indicadores_admin'));
    if (r is Map) {
      return IndicadoresAdmin.fromJson(Map<String, dynamic>.from(r));
    }
    return const IndicadoresAdmin();
  }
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
  if (t.contains('socket') ||
      t.contains('failed host') ||
      t.contains('network')) {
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
  IndicadoresAdmin indicadoresCartera = const IndicadoresAdmin();

  bool cargando = false;
  bool cargado = false;
  String? error;

  /// Si el historial no se pudo leer o guardar en Supabase.
  String? errorActividad;

  /// Si falló la carga de indicadores (p. ej. falta el script SQL).
  String? errorIndicadores;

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

  List<Prestamista> get rankingColocado =>
      [...prestamistas]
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
      await programarAvisosAdmin(hayVencidas: cuotasVencidas > 0);
    } catch (e, st) {
      debugPrint('Error al cargar prestamistas: $e');
      debugPrintStack(stackTrace: st);
      error = mensajeErrorAdmin(e);
    } finally {
      cargando = false;
      notifyListeners();
    }
    await Future.wait([cargarActividad(), cargarIndicadores()]);
  }

  /// Carga KPIs de plataforma y por prestamista.
  Future<void> cargarIndicadores() async {
    try {
      indicadoresCartera = await api.indicadores();
      errorIndicadores = null;
    } catch (e, st) {
      debugPrint('Error al cargar indicadores admin: $e');
      debugPrintStack(stackTrace: st);
      errorIndicadores = mensajeErrorAdmin(e);
    }
    notifyListeners();
  }

  /// Trae el historial compartido desde Supabase.
  Future<void> cargarActividad() async {
    try {
      final lista = await api.listarActividad();
      actividad
        ..clear()
        ..addAll(lista);
      errorActividad = null;
    } catch (e) {
      debugPrint('No se pudo leer el historial del administrador: $e');
      errorActividad = mensajeErrorAdmin(e);
    }
    notifyListeners();
  }

  /// Trae los límites desde Supabase. Si no hay conexión usa la última
  /// copia guardada en el teléfono.
  Future<void> cargarParametros() async {
    try {
      final datos = await api.leerParametros();
      if (datos != null && datos.isNotEmpty) {
        parametros.cargarDesde(datos);
        await _guardarCopiaParametros();
      }
    } catch (e) {
      debugPrint('No se pudieron leer los parámetros de Supabase: $e');
      await _leerCopiaParametros();
    }
    notifyListeners();
  }

  Future<List<PrestamoAdmin>> detalle(Prestamista p) =>
      api.detallePrestamista(p.id);

  Future<CronogramaAdmin> cronograma(String prestamoId) =>
      api.cronogramaPrestamo(prestamoId);

  Future<List<FotoPagoAdmin>> comprobantes(String prestamoId) =>
      api.comprobantesPrestamo(prestamoId);

  Future<List<ClienteAdmin>> clientesDe(Prestamista p) =>
      api.clientes(prestamistaId: p.id);

  Future<HistorialClienteAdmin> historialDe(ClienteAdmin c) =>
      api.historialCliente(c.id);

  /// Todos los clientes de todos los prestamistas (pestaña Clientes).
  final clientes = <ClienteAdmin>[];
  bool cargandoClientes = false;
  String? errorClientes;

  Future<void> cargarClientes() async {
    if (cargandoClientes) return;
    cargandoClientes = true;
    errorClientes = null;
    notifyListeners();
    try {
      final lista = await api.clientes();
      clientes
        ..clear()
        ..addAll(lista);
    } catch (e) {
      debugPrint('Error al cargar clientes: $e');
      errorClientes = mensajeErrorAdmin(e);
    } finally {
      cargandoClientes = false;
      notifyListeners();
    }
  }

  /// Suspende o reactiva. Lanza el error para que la pantalla lo muestre.
  Future<void> cambiarEstado(Prestamista p, EstadoPrestamista nuevo) async {
    if (p.estado == nuevo) return;
    await api.cambiarEstado(p.id, nuevo);
    p.estado = nuevo;
    await _registrar(
      '${nuevo == EstadoPrestamista.suspendido ? 'Suspendió' : 'Reactivó'} la cuenta de ${p.nombre}',
      TipoActividad.cuenta,
    );
    notifyListeners();
  }

  /// Cambia el nombre y el teléfono de una cuenta, por ejemplo cuando pasa a
  /// otra persona. El correo de acceso no se toca desde aquí.
  Future<void> editarPrestamista(
    Prestamista p, {
    required String nombre,
    required String telefono,
  }) async {
    final nuevoNombre = nombre.trim().replaceAll(RegExp(r'\s+'), ' ');
    final nuevoTelefono = telefono.trim();
    if (nuevoNombre == p.nombre && nuevoTelefono == p.telefono) return;
    await api.editarPrestamista(p.id, nuevoNombre, nuevoTelefono);
    final anterior = p.nombre;
    p.nombre = nuevoNombre;
    p.telefono = nuevoTelefono;
    for (final c in clientes) {
      if (c.prestamistaId == p.id) c.prestamista = nuevoNombre;
    }
    await _registrar(
      anterior == nuevoNombre
          ? 'Cambió el teléfono de $nuevoNombre'
          : 'Cambió los datos de la cuenta de $anterior (ahora $nuevoNombre)',
      TipoActividad.cuenta,
    );
    notifyListeners();
  }

  /// Borra la cuenta y todos sus datos. Solo el administrador puede hacerlo.
  Future<void> eliminarPrestamista(Prestamista p) async {
    await api.eliminarPrestamista(p.id);
    prestamistas.removeWhere((x) => x.id == p.id);
    clientes.removeWhere((c) => c.prestamistaId == p.id);
    await _registrar('Eliminó la cuenta de ${p.nombre}', TipoActividad.cuenta);
    notifyListeners();
  }

  /// Borra un cliente de cualquier prestamista. Queda en el historial.
  Future<void> eliminarCliente(ClienteAdmin c) async {
    await api.eliminarCliente(c.id);
    clientes.removeWhere((x) => x.id == c.id);
    final cuantos = c.prestamos > 0
        ? ' con ${c.prestamos} préstamo${c.prestamos == 1 ? '' : 's'}'
        : '';
    await _registrar(
      'Eliminó al cliente ${c.nombre}$cuantos de ${c.prestamista}',
      TipoActividad.cuenta,
    );
    notifyListeners();
  }

  /// Fotos del documento de un cliente. Cada vez que se abren queda en el
  /// historial, porque son datos personales.
  Future<List<DocumentoCliente>> documentosDe(ClienteAdmin c) async {
    final documentos = await api.documentosCliente(c.id);
    await _registrar(
      'Vio el documento de ${c.nombre}',
      TipoActividad.seguridad,
    );
    notifyListeners();
    return documentos;
  }

  /// Guarda la revisión del documento y actualiza la lista en memoria.
  Future<void> verificarCliente(ClienteAdmin c, String estado) async {
    await api.verificarCliente(c.id, estado);
    final i = clientes.indexWhere((x) => x.id == c.id);
    if (i >= 0) clientes[i] = clientes[i].conVerificacion(estado);
    final texto = switch (estado) {
      'verificado' => 'Verificó el documento de ${c.nombre}',
      'rechazado' => 'Rechazó el documento de ${c.nombre}',
      _ => 'Dejó pendiente el documento de ${c.nombre}',
    };
    await _registrar(texto, TipoActividad.cuenta);
    notifyListeners();
  }

  Future<void> enviarRecuperacion(Prestamista p) async {
    await api.enviarRecuperacion(p.correo);
    await _registrar(
      'Envió enlace de recuperación a ${p.correo}',
      TipoActividad.seguridad,
    );
    notifyListeners();
  }

  /// Guarda los límites en Supabase. Lanza el error para que la pantalla
  /// lo muestre (si falla, los demás dispositivos no verían el cambio).
  Future<void> guardarParametros() async {
    await api.guardarParametros(parametros.toJson());
    await _guardarCopiaParametros();
    await _registrar(
      'Actualizó los parámetros del sistema',
      TipoActividad.seguridad,
    );
    notifyListeners();
  }

  /// Cierra la sesión del panel. El historial y los límites quedan en Supabase.
  void reiniciar() {
    prestamistas.clear();
    clientes.clear();
    cargado = false;
    cargando = false;
    error = null;
    notifyListeners();
  }

  /// Registra la acción en Supabase. La acción principal ya se hizo, así que
  /// si el registro falla no se lanza el error: se avisa en Actividad.
  Future<void> _registrar(String accion, TipoActividad tipo) async {
    final ahora = DateTime.now();
    final nueva = Actividad(
      accion: accion,
      fecha: hoyTexto(),
      hora:
          '${ahora.hour.toString().padLeft(2, '0')}:${ahora.minute.toString().padLeft(2, '0')}',
      tipo: tipo,
    );
    actividad.insert(0, nueva);
    if (actividad.length > 100) {
      actividad.removeRange(100, actividad.length);
    }
    try {
      await api.registrarActividad(nueva);
      errorActividad = null;
    } catch (e) {
      debugPrint('No se pudo guardar el historial en Supabase: $e');
      errorActividad = mensajeErrorAdmin(e);
    }
  }

  // Copia local de los límites: solo como respaldo sin conexión.
  Future<void> _guardarCopiaParametros() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_claveParametros, jsonEncode(parametros.toJson()));
    } catch (e) {
      debugPrint('No se pudo guardar la copia de los parámetros: $e');
    }
  }

  Future<void> _leerCopiaParametros() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final reglas = prefs.getString(_claveParametros);
      if (reglas == null || reglas.isEmpty) return;
      final mapa = jsonDecode(reglas);
      if (mapa is Map) parametros.cargarDesde(Map<String, dynamic>.from(mapa));
    } catch (e) {
      debugPrint('No se pudo leer la copia de los parámetros: $e');
    }
  }
}

const _claveParametros = 'crediapp_admin_parametros';

/// Instancia única del panel de administración.
final adminStore = AdminStore();
