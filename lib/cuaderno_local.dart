import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';

/// Copia del cuaderno y anotaciones hechas sin señal.
/// Se suben cuando vuelve internet. No reemplaza a Supabase.

bool esFalloDeRed(Object error) {
  final texto = error.toString().toLowerCase();
  return texto.contains('socketexception') ||
      texto.contains('clientexception') ||
      texto.contains('failed host lookup') ||
      texto.contains('network') ||
      texto.contains('connection refused') ||
      texto.contains('connection abort') ||
      texto.contains('connection timed out') ||
      texto.contains('xmlhttprequest') ||
      texto.contains('timeoutexception');
}

/// Un préstamo se tacha solo si todavía no tiene cobros anotados.
bool sePuedeTachar(Prestamo prestamo) {
  if (prestamo.estado == EstadoPrestamo.cancelado ||
      prestamo.estado == EstadoPrestamo.finalizado) {
    return false;
  }
  return prestamo.cuotas.every((c) => c.montoPagado <= 0.001);
}

class AnotacionPendiente {
  const AnotacionPendiente({required this.tipo, required this.datos});

  final String tipo;
  final Map<String, dynamic> datos;

  Map<String, dynamic> toJson() => {'tipo': tipo, 'datos': datos};

  factory AnotacionPendiente.fromJson(Map<String, dynamic> json) => AnotacionPendiente(
        tipo: (json['tipo'] ?? '').toString(),
        datos: json['datos'] is Map
            ? Map<String, dynamic>.from(json['datos'] as Map)
            : <String, dynamic>{},
      );
}

typedef SubirAnotacion = Future<void> Function(AnotacionPendiente anotacion);

Future<void> guardarCopia(String usuarioId) async {
  if (usuarioId.isEmpty) return;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('$_copia$usuarioId', jsonEncode(_snapshot()));
}

Future<bool> restaurarCopia(String usuarioId) async {
  if (usuarioId.isEmpty) return false;
  try {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString('$_copia$usuarioId');
    if (crudo == null || crudo.isEmpty) return false;
    final mapa = jsonDecode(crudo);
    if (mapa is! Map) return false;
    _volcar(Map<String, dynamic>.from(mapa));
    return true;
  } catch (_) {
    return false;
  }
}

Future<int> contarPendientes(String usuarioId) async {
  return (await leerPendientes(usuarioId)).length;
}

Future<List<AnotacionPendiente>> leerPendientes(String usuarioId) async {
  if (usuarioId.isEmpty) return [];
  try {
    final prefs = await SharedPreferences.getInstance();
    final crudo = prefs.getString('$_cola$usuarioId');
    if (crudo == null || crudo.isEmpty) return [];
    final lista = jsonDecode(crudo);
    if (lista is! List) return [];
    return lista
        .whereType<Map>()
        .map((e) => AnotacionPendiente.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  } catch (_) {
    return const [];
  }
}

Future<void> encolar(String usuarioId, AnotacionPendiente anotacion) async {
  if (usuarioId.isEmpty) return;
  final lista = await leerPendientes(usuarioId);
  lista.add(anotacion);
  await _guardarPendientes(usuarioId, lista);
}

Future<void> subirPendientes(String usuarioId, SubirAnotacion subir) async {
  final lista = await leerPendientes(usuarioId);
  if (lista.isEmpty) return;
  final quedan = <AnotacionPendiente>[];
  var cortar = false;
  for (final anotacion in lista) {
    if (cortar) {
      quedan.add(anotacion);
      continue;
    }
    try {
      await subir(anotacion);
    } catch (e) {
      quedan.add(anotacion);
      if (esFalloDeRed(e)) cortar = true;
    }
  }
  await _guardarPendientes(usuarioId, quedan);
}

void anotarCobroEnCuaderno({
  required Prestamo prestamo,
  required Cuota cuota,
  required double monto,
  required String fechaTexto,
}) {
  store.aplicarAbono(cuota, monto);
  if (prestamo.cuotas.every((c) => c.saldoPendiente <= 0.001)) {
    prestamo.estado = EstadoPrestamo.finalizado;
  } else if (prestamo.cuotas.any(
    (c) => c.estado == EstadoCuota.vencida && c.saldoPendiente > 0.001,
  )) {
    prestamo.estado = EstadoPrestamo.atrasado;
  } else {
    prestamo.estado = EstadoPrestamo.activo;
  }
  final cliente = store.clienteDe(prestamo.clienteId);
  store.pagos.insert(
    0,
    Pago(
      clienteNombre: cliente.nombre,
      detalle: 'Anotado sin señal · cuota ${cuota.numero}',
      fecha: fechaTexto,
      monto: monto,
      prestamoId: prestamo.id,
      cuotaNumero: cuota.numero,
    ),
  );
  store.copiaLocal = true;
  store.notificarCambios();
}

void tacharEnCuaderno(Prestamo prestamo) {
  prestamo.estado = EstadoPrestamo.cancelado;
  store.recordatorios.removeWhere((r) => r.prestamoId == prestamo.id);
  store.notificarCambios();
}

const _copia = 'crediapp_cuaderno_';
const _cola = 'crediapp_cola_';

Future<void> borrarCopiaLocal(String usuarioId) async {
  if (usuarioId.isEmpty) return;
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('$_copia$usuarioId');
  await prefs.remove('$_cola$usuarioId');
}

Future<void> _guardarPendientes(String usuarioId, List<AnotacionPendiente> lista) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    '$_cola$usuarioId',
    jsonEncode(lista.map((a) => a.toJson()).toList()),
  );
}

Map<String, dynamic> _snapshot() => {
      'clientes': store.clientes
          .map((c) => {
                'id': c.id,
                'nombre': c.nombre,
                'dni': c.dni,
                'telefono': c.telefono,
                'direccion': c.direccion,
              })
          .toList(),
      'prestamos': store.prestamos
          .map((p) => {
                'id': p.id,
                'codigo': p.codigo,
                'clienteId': p.clienteId,
                'monto': p.monto,
                'tasa': p.tasa,
                'frecuencia': p.frecuencia,
                'fecha': p.fecha,
                'estado': p.estado.name,
                'observaciones': p.observaciones,
                'cuotas': p.cuotas
                    .map((c) => {
                          'id': c.id,
                          'numero': c.numero,
                          'fecha': c.fecha,
                          'monto': c.monto,
                          'montoPagado': c.montoPagado,
                          'estado': c.estado.name,
                        })
                    .toList(),
              })
          .toList(),
      'pagos': store.pagos
          .map((p) => {
                'clienteNombre': p.clienteNombre,
                'detalle': p.detalle,
                'fecha': p.fecha,
                'monto': p.monto,
                'prestamoId': p.prestamoId,
                'cuotaNumero': p.cuotaNumero,
              })
          .toList(),
      'recordatorios': store.recordatorios
          .map((r) => {
                'id': r.id,
                'prestamoId': r.prestamoId,
                'titulo': r.titulo,
                'motivo': r.motivo,
                'fecha': r.fecha,
                'hora': r.hora,
                'cumplido': r.cumplido,
              })
          .toList(),
      'avisos': store.avisos
          .map((a) => {
                'tipo': a.tipo.name,
                'texto': a.texto,
                'fecha': a.fecha,
                'leido': a.leido,
              })
          .toList(),
    };

void _volcar(Map<String, dynamic> mapa) {
  EstadoPrestamo estadoPrestamo(Object? valor) {
    return EstadoPrestamo.values.firstWhere(
      (e) => e.name == valor,
      orElse: () => EstadoPrestamo.activo,
    );
  }

  EstadoCuota estadoCuota(Object? valor) {
    return EstadoCuota.values.firstWhere(
      (e) => e.name == valor,
      orElse: () => EstadoCuota.pendiente,
    );
  }

  TipoAviso tipoAviso(Object? valor) {
    return TipoAviso.values.firstWhere(
      (e) => e.name == valor,
      orElse: () => TipoAviso.pago,
    );
  }

  final clientes = (mapa['clientes'] as List? ?? const [])
      .whereType<Map>()
      .map((f) => Cliente(
            id: (f['id'] ?? '').toString(),
            nombre: (f['nombre'] ?? '').toString(),
            dni: (f['dni'] ?? '').toString(),
            telefono: (f['telefono'] ?? '').toString(),
            direccion: (f['direccion'] ?? '').toString(),
          ))
      .toList();

  final prestamos = (mapa['prestamos'] as List? ?? const [])
      .whereType<Map>()
      .map((f) {
        final cuotas = (f['cuotas'] as List? ?? const []).whereType<Map>().map((c) {
          return Cuota(
            id: c['id']?.toString(),
            numero: (c['numero'] as num?)?.toInt() ?? 1,
            fecha: (c['fecha'] ?? '').toString(),
            monto: (c['monto'] as num?)?.toDouble() ?? 0,
            montoPagado: (c['montoPagado'] as num?)?.toDouble() ?? 0,
            estado: estadoCuota(c['estado']),
          );
        }).toList();
        final notas = (f['observaciones'] as List? ?? const [])
            .map((e) => e.toString())
            .toList();
        return Prestamo(
          id: (f['id'] ?? '').toString(),
          codigo: (f['codigo'] ?? '').toString(),
          clienteId: (f['clienteId'] ?? '').toString(),
          monto: (f['monto'] as num?)?.toDouble() ?? 0,
          tasa: (f['tasa'] as num?)?.toDouble() ?? 0,
          frecuencia: (f['frecuencia'] ?? '').toString(),
          fecha: (f['fecha'] ?? '').toString(),
          estado: estadoPrestamo(f['estado']),
          cuotas: cuotas,
          observaciones: notas,
        );
      })
      .toList();

  final pagos = (mapa['pagos'] as List? ?? const []).whereType<Map>().map((f) {
    return Pago(
      clienteNombre: (f['clienteNombre'] ?? '').toString(),
      detalle: (f['detalle'] ?? '').toString(),
      fecha: (f['fecha'] ?? '').toString(),
      monto: (f['monto'] as num?)?.toDouble() ?? 0,
      prestamoId: f['prestamoId']?.toString(),
      cuotaNumero: (f['cuotaNumero'] as num?)?.toInt(),
    );
  }).toList();

  final recordatorios = (mapa['recordatorios'] as List? ?? const [])
      .whereType<Map>()
      .map((f) => Recordatorio(
            id: f['id']?.toString(),
            prestamoId: f['prestamoId']?.toString(),
            titulo: (f['titulo'] ?? '').toString(),
            motivo: (f['motivo'] ?? '').toString(),
            fecha: (f['fecha'] ?? '').toString(),
            hora: (f['hora'] ?? '').toString(),
            cumplido: f['cumplido'] == true,
          ))
      .toList();

  final avisos = (mapa['avisos'] as List? ?? const []).whereType<Map>().map((f) {
    return Aviso(
      tipo: tipoAviso(f['tipo']),
      texto: (f['texto'] ?? '').toString(),
      fecha: (f['fecha'] ?? '').toString(),
      leido: f['leido'] == true,
    );
  }).toList();

  store.clientes
    ..clear()
    ..addAll(clientes);
  store.prestamos
    ..clear()
    ..addAll(prestamos);
  store.pagos
    ..clear()
    ..addAll(pagos);
  store.recordatorios
    ..clear()
    ..addAll(recordatorios);
  store.avisos
    ..clear()
    ..addAll(avisos);
}

String claveCopiaParaPrueba(String usuarioId) => '$_copia$usuarioId';
