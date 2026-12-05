import 'dart:convert';

import 'package:crediapp/admin_data.dart';
import 'package:crediapp/documentos_cliente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Repositorio falso en memoria (mismo patrón TDD del proyecto).
class FakeAdminApi implements AdminApi {
  FakeAdminApi({this.falla});

  final Object? falla;
  final cambios = <String, EstadoPrestamista>{};
  final correosRecuperacion = <String>[];

  final filas = <Map<String, dynamic>>[
    {
      'id': 'a1',
      'nombre': 'Rosa Delgado',
      'correo': 'rosa@correo.pe',
      'telefono': '987654321',
      'estado': 'activo',
      'clientes': 4,
      'prestamos_activos': 3,
      'monto_colocado': 2350.5,
      'cuotas_vencidas': 2,
    },
    {
      'id': 'a2',
      'nombre': 'Carlos Mendoza',
      'correo': 'carlos@correo.pe',
      'telefono': '',
      'estado': 'suspendido',
      'clientes': 2,
      'prestamos_activos': 1,
      'monto_colocado': 900,
      'cuotas_vencidas': 0,
    },
  ];

  @override
  Future<List<Prestamista>> listarPrestamistas() async {
    if (falla != null) throw falla!;
    return filas.map(Prestamista.fromJson).toList();
  }

  @override
  Future<List<PrestamoAdmin>> detallePrestamista(String id) async => [
    PrestamoAdmin.fromJson({
      'codigo': 'AB12',
      'cliente': 'Ana',
      'frecuencia': 'semanal',
      'fecha': '01/11/2026',
      'estado': 'atrasado',
      'cuotas': 4,
      'pagadas': 1,
      'saldo': 300,
    }),
  ];

  @override
  Future<List<ClienteAdmin>> clientes({String? prestamistaId}) async =>
      [
            ClienteAdmin.fromJson({
              'id': 'c1',
              'prestamista_id': 'a1',
              'prestamista': 'Rosa Delgado',
              'nombre': 'Ana Torres',
              'documento': '12345678',
              'telefono': '987654321',
              'direccion': 'Av. Lima 123',
              'prestamos': 2,
              'prestamos_activos': 1,
              'saldo': 300,
              'cuotas_vencidas': 1,
            }),
          ]
          .where(
            (c) => prestamistaId == null || c.prestamistaId == prestamistaId,
          )
          .toList();

  @override
  Future<HistorialClienteAdmin> historialCliente(String clienteId) async =>
      HistorialClienteAdmin.fromJson({
        'prestamos': [
          {
            'id': 'p2',
            'codigo': 'BB22',
            'cliente': 'Ana Torres',
            'frecuencia': 'diaria',
            'fecha': '02/12/2026 10:00',
            'estado': 'activo',
            'cuotas': 5,
            'pagadas': 0,
            'saldo': 200,
            'orden': 2,
            'observaciones': [
              {
                'texto': 'Pidió otro por una emergencia',
                'fecha': '02/12/2026 10:05',
              },
            ],
          },
          {
            'id': 'p1',
            'codigo': 'AA11',
            'cliente': 'Ana Torres',
            'frecuencia': 'semanal',
            'fecha': '01/12/2026 09:00',
            'estado': 'atrasado',
            'cuotas': 4,
            'pagadas': 1,
            'saldo': 300,
            'orden': 1,
          },
          {
            'id': 'p0',
            'codigo': 'ZZ00',
            'cliente': 'Ana Torres',
            'frecuencia': 'mensual',
            'fecha': '01/10/2026 09:00',
            'estado': 'cancelado',
            'cuotas': 2,
            'pagadas': 2,
            'saldo': 0,
            'orden': 0,
          },
        ],
        'pagos': [
          {
            'fecha': '05/12/2026 10:00',
            'monto': 75.5,
            'codigo': 'AA11',
            'cuota': 1,
            'tipo': 'pago',
            'fecha_vence': '08/12/2026 10:00',
          },
          {
            'fecha': '20/11/2026 10:00',
            'monto': 75.5,
            'codigo': 'AA11',
            'cuota': 2,
            'tipo': 'pago',
            'fecha_vence': '15/11/2026 10:00',
          },
        ],
      });

  @override
  Future<List<FotoPagoAdmin>> comprobantesPrestamo(String prestamoId) async =>
      const [];

  final verificaciones = <String, String>{};

  @override
  Future<List<DocumentoCliente>> documentosCliente(String clienteId) async =>
      const [];

  @override
  Future<void> verificarCliente(String clienteId, String estado) async {
    verificaciones[clienteId] = estado;
  }

  @override
  Future<CronogramaAdmin> cronogramaPrestamo(String prestamoId) async =>
      CronogramaAdmin.fromJson({
        'tiene_documento': true,
        'tiene_comprobante': false,
        'letras': [
          {
            'numero': 1,
            'fecha': '08/11/2026 10:00',
            'estado': 'pagada',
            'monto': 300,
            'saldo': 0,
          },
          {
            'numero': 2,
            'fecha': '15/11/2026 10:00',
            'estado': 'vencida',
            'monto': 300,
            'saldo': 300,
          },
        ],
      });

  @override
  Future<void> cambiarEstado(String id, EstadoPrestamista estado) async {
    if (falla != null) throw falla!;
    cambios[id] = estado;
  }

  final eliminados = <String>[];

  @override
  Future<void> eliminarPrestamista(String id) async {
    if (falla != null) throw falla!;
    eliminados.add(id);
  }

  final ediciones = <String, ({String nombre, String telefono})>{};

  final clientesBorrados = <String>[];

  @override
  Future<void> eliminarCliente(String clienteId) async {
    if (falla != null) throw falla!;
    clientesBorrados.add(clienteId);
  }

  @override
  Future<void> editarPrestamista(
    String id,
    String nombre,
    String telefono,
  ) async {
    if (falla != null) throw falla!;
    ediciones[id] = (nombre: nombre, telefono: telefono);
  }

  @override
  Future<void> enviarRecuperacion(String correo) async =>
      correosRecuperacion.add(correo);

  // Simula las tablas actividad_admin y parametros_sistema de Supabase.
  final actividadGuardada = <Map<String, dynamic>>[];
  Map<String, dynamic>? parametrosGuardados;
  Object? fallaHistorial;

  @override
  Future<List<Actividad>> listarActividad({int limite = 100}) async {
    if (fallaHistorial != null) throw fallaHistorial!;
    return actividadGuardada.reversed
        .take(limite)
        .map(Actividad.fromJson)
        .toList();
  }

  @override
  Future<void> registrarActividad(Actividad a) async {
    if (fallaHistorial != null) throw fallaHistorial!;
    actividadGuardada.add(a.toJson());
  }

  @override
  Future<Map<String, dynamic>?> leerParametros() async {
    if (falla != null) throw falla!;
    return parametrosGuardados;
  }

  @override
  Future<void> guardarParametros(Map<String, dynamic> datos) async {
    if (falla != null) throw falla!;
    parametrosGuardados = Map<String, dynamic>.from(datos);
  }

  Map<String, dynamic> indicadoresJson = {
    'plataforma': {
      'prestamistas_activos': 1,
      'clientes': 6,
      'creditos_en_curso': 4,
      'creditos_al_dia': 3,
      'creditos_en_atraso': 1,
      'monto_colocado': 3250.5,
      'cuotas_vencidas': 2,
      'monto_en_mora': 450,
      'clientes_en_mora': 1,
      'letras_a_tiempo': 8,
      'letras_con_retraso': 2,
      'cobrado_mes': 700,
      'por_cobrar_hoy': 300,
      'cobrado_por_mes': [
        {'anio': 2026, 'mes': 7, 'total': 100},
        {'anio': 2026, 'mes': 8, 'total': 200},
        {'anio': 2026, 'mes': 9, 'total': 150},
        {'anio': 2026, 'mes': 10, 'total': 300},
        {'anio': 2026, 'mes': 11, 'total': 250},
        {'anio': 2026, 'mes': 12, 'total': 700},
      ],
    },
    'prestamistas': [
      {
        'id': 'a1',
        'nombre': 'Rosa Delgado',
        'clientes': 4,
        'creditos_en_curso': 3,
        'creditos_al_dia': 2,
        'creditos_en_atraso': 1,
        'monto_colocado': 2350.5,
        'cuotas_vencidas': 2,
        'monto_en_mora': 450,
        'clientes_en_mora': 1,
        'letras_a_tiempo': 6,
        'letras_con_retraso': 2,
        'cobrado_mes': 500,
        'por_cobrar_hoy': 300,
      },
      {
        'id': 'a2',
        'nombre': 'Carlos Mendoza',
        'clientes': 2,
        'creditos_en_curso': 1,
        'creditos_al_dia': 1,
        'creditos_en_atraso': 0,
        'monto_colocado': 900,
        'cuotas_vencidas': 0,
        'monto_en_mora': 0,
        'clientes_en_mora': 0,
        'letras_a_tiempo': 2,
        'letras_con_retraso': 0,
        'cobrado_mes': 200,
        'por_cobrar_hoy': 0,
      },
    ],
  };

  @override
  Future<IndicadoresAdmin> indicadores() async {
    if (falla != null) throw falla!;
    return IndicadoresAdmin.fromJson(indicadoresJson);
  }
}

void main() {
  _pruebasVerificacionDocumento();
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  group('PagoAdmin · puntualidad', () {
    test('Compara fecha de pago con fecha_vence', () {
      final aTiempo = PagoAdmin.fromJson({
        'fecha': '08/11/2026 10:00',
        'monto': 100,
        'codigo': '1',
        'cuota': 1,
        'fecha_vence': '08/11/2026 17:00',
      });
      final tarde = PagoAdmin.fromJson({
        'fecha': '09/11/2026 08:00',
        'monto': 100,
        'codigo': '1',
        'cuota': 1,
        'fecha_vence': '08/11/2026 17:00',
      });
      final sinVence = PagoAdmin.fromJson({
        'fecha': '08/11/2026',
        'monto': 100,
        'codigo': '1',
        'cuota': 1,
      });
      expect(aTiempo.conRetraso, isFalse);
      expect(tarde.conRetraso, isTrue);
      expect(sinVence.conRetraso, isNull);
    });
  });

  group('IndicadoresAdmin · parseo', () {
    test('Parsea plataforma, puntualidad y detalle por prestamista', () {
      final i = IndicadoresAdmin.fromJson({
        'plataforma': {
          'prestamistas_activos': 2,
          'clientes': 10,
          'creditos_en_curso': 5,
          'creditos_al_dia': 4,
          'creditos_en_atraso': 1,
          'monto_colocado': 1000,
          'cuotas_vencidas': 3,
          'monto_en_mora': 200,
          'clientes_en_mora': 2,
          'letras_a_tiempo': 9,
          'letras_con_retraso': 1,
          'cobrado_mes': 400,
          'por_cobrar_hoy': 150,
        },
        'prestamistas': [
          {
            'id': 'x1',
            'nombre': 'Demo',
            'letras_a_tiempo': 9,
            'letras_con_retraso': 1,
            'monto_en_mora': 200,
          },
        ],
      });
      expect(i.creditosEnCurso, 5);
      expect(i.montoEnMora, 200);
      expect(i.porcentajePuntualidad, 90);
      expect(i.dePrestamista('x1')!.nombre, 'Demo');
      expect(i.dePrestamista('no'), isNull);
    });
  });

  group('Rol administrador · AdminStore', () {
    test('Carga prestamistas y calcula totales', () async {
      final s = AdminStore(api: FakeAdminApi());
      await s.cargar();

      expect(s.cargado, isTrue);
      expect(s.error, isNull);
      expect(s.prestamistas.length, 2);
      expect(s.totalClientes, 6);
      expect(s.prestamosActivos, 4);
      expect(s.montoColocado, 3250.5);
      expect(s.cuotasVencidas, 2);
      expect(s.contar(EstadoPrestamista.suspendido), 1);
      expect(s.conVencidas.single.nombre, 'Rosa Delgado');
      expect(s.errorIndicadores, isNull);
      expect(s.indicadoresCartera.montoEnMora, 450);
      expect(s.indicadoresCartera.porcentajePuntualidad, 80);
      expect(s.indicadoresCartera.dePrestamista('a1')!.letrasConRetraso, 2);
      expect(s.indicadoresCartera.cobradoPorMes.length, 6);
      expect(s.indicadoresCartera.cobradoPorMes.last.total, 700);
      expect(s.rankingColocado.first.id, 'a1');
    });

    test('Suspender llama al SQL y registra la acción', () async {
      final api = FakeAdminApi();
      final s = AdminStore(api: api);
      await s.cargar();
      final rosa = s.prestamistas.first;

      await s.cambiarEstado(rosa, EstadoPrestamista.suspendido);

      expect(api.cambios['a1'], EstadoPrestamista.suspendido);
      expect(rosa.suspendido, isTrue);
      expect(s.actividad.first.accion, contains('Suspendió'));
    });

    test('Si el SQL falla, el estado no cambia', () async {
      final s = AdminStore(api: FakeAdminApi());
      await s.cargar();
      final rosa = s.prestamistas.first;
      final conError = AdminStore(api: FakeAdminApi(falla: Exception('x')));

      await expectLater(
        conError.api.cambiarEstado(rosa.id, EstadoPrestamista.suspendido),
        throwsException,
      );
      expect(rosa.estado, EstadoPrestamista.activo);
    });

    test('Falta el SQL -> mensaje claro', () async {
      final s = AdminStore(
        api: FakeAdminApi(
          falla: const PostgrestException(
            message: 'Could not find the function public.listar_prestamistas',
            code: 'PGRST202',
          ),
        ),
      );
      await s.cargar();
      expect(s.error, contains('Falta ejecutar el script SQL'));
    });

    test('Sin permiso de admin -> mensaje claro', () {
      expect(
        mensajeErrorAdmin(
          const PostgrestException(
            message: 'No tienes permiso para ver los prestamistas',
          ),
        ),
        contains('no tiene permisos de administrador'),
      );
    });

    test(
      'El administrador cambia nombre y teléfono y queda en el historial',
      () async {
        final api = FakeAdminApi();
        final s = AdminStore(api: api);
        await s.cargar();
        await s.cargarClientes();
        final rosa = s.prestamistas.first;

        await s.editarPrestamista(
          rosa,
          nombre: '  Lucía   Paredes ',
          telefono: '911222333',
        );

        expect(api.ediciones['a1'], (
          nombre: 'Lucía Paredes',
          telefono: '911222333',
        ));
        expect(rosa.nombre, 'Lucía Paredes');
        expect(rosa.telefono, '911222333');
        expect(s.actividad.first.accion, contains('Rosa Delgado'));
        expect(s.actividad.first.accion, contains('Lucía Paredes'));
        expect(
          s.clientes
              .where((c) => c.prestamistaId == 'a1')
              .every((c) => c.prestamista == 'Lucía Paredes'),
          isTrue,
        );
      },
    );

    test(
      'Cambiar solo el teléfono lo dice así y sin cambios no llama al SQL',
      () async {
        final api = FakeAdminApi();
        final s = AdminStore(api: api);
        await s.cargar();
        final rosa = s.prestamistas.first;

        await s.editarPrestamista(
          rosa,
          nombre: rosa.nombre,
          telefono: rosa.telefono,
        );
        expect(api.ediciones, isEmpty);

        await s.editarPrestamista(
          rosa,
          nombre: rosa.nombre,
          telefono: '900111222',
        );
        expect(s.actividad.first.accion, startsWith('Cambió el teléfono'));
      },
    );

    test('Si el SQL rechaza la edición, los datos no cambian', () async {
      final s = AdminStore(api: FakeAdminApi(falla: Exception('x')));
      final rosa = Prestamista(
        id: 'a1',
        nombre: 'Rosa Delgado',
        correo: 'r@c.pe',
      );

      await expectLater(
        s.editarPrestamista(rosa, nombre: 'Otra Persona', telefono: ''),
        throwsException,
      );
      expect(rosa.nombre, 'Rosa Delgado');
      expect(s.actividad, isEmpty);
    });

    test('Enviar recuperación usa el correo del prestamista', () async {
      final api = FakeAdminApi();
      final s = AdminStore(api: api);
      await s.cargar();
      await s.enviarRecuperacion(s.prestamistas.first);
      expect(api.correosRecuperacion, ['rosa@correo.pe']);
    });

    test('Lee el detalle de préstamos', () async {
      final s = AdminStore(api: FakeAdminApi());
      await s.cargar();
      final lista = await s.detalle(s.prestamistas.first);
      expect(lista.single.saldo, 300);
      expect(lista.single.frecuenciaTexto, 'Semanal');
    });

    test('Ve los clientes de un prestamista y de todos', () async {
      final s = AdminStore(api: FakeAdminApi());
      await s.cargar();
      final deRosa = await s.clientesDe(s.prestamistas.first);
      expect(deRosa.single.nombre, 'Ana Torres');
      expect(deRosa.single.cuotasVencidas, 1);
      expect(deRosa.single.iniciales, 'AT');
      final deCarlos = await s.clientesDe(s.prestamistas.last);
      expect(deCarlos, isEmpty);
      await s.cargarClientes();
      expect(s.clientes.length, 1);
      expect(s.clientes.first.textoBusqueda, contains('rosa delgado'));
    });

    test(
      'Un cliente con 2 préstamos activos se marca como segundo préstamo',
      () {
        ClienteAdmin con(int activos) => ClienteAdmin.fromJson({
          'id': 'x',
          'nombre': 'Ana',
          'prestamos_activos': activos,
        });
        expect(con(1).enSegundoPrestamo, isFalse);
        expect(con(2).enSegundoPrestamo, isTrue);
      },
    );

    test(
      'El historial del cliente marca el segundo préstamo vigente',
      () async {
        final s = AdminStore(api: FakeAdminApi());
        await s.cargar();
        await s.cargarClientes();
        final h = await s.historialDe(s.clientes.first);
        expect(h.vigentes, 2);
        expect(h.prestamos.where((p) => p.esSegundo).single.codigo, 'BB22');
        expect(
          h.prestamos.first.observaciones.single.texto,
          contains('emergencia'),
        );
        expect(h.prestamos.last.orden, 0);
        expect(h.pagos.length, 2);
        expect(h.pagos.first.monto, 75.5);
        expect(h.pagos.first.codigo, 'AA11');
        expect(h.pagos.first.conRetraso, isFalse);
        expect(h.pagos.last.conRetraso, isTrue);
      },
    );

    test('Convierte números que llegan como texto', () {
      final p = Prestamista.fromJson({
        'id': 'z',
        'nombre': '',
        'correo': 'z@z.pe',
        'clientes': '3',
        'monto_colocado': '150.75',
        'estado': 'SUSPENDIDO',
      });
      expect(p.nombre, 'Prestamista');
      expect(p.clientes, 3);
      expect(p.montoColocado, 150.75);
      expect(p.suspendido, isTrue);
    });

    test('Solo administrador@crediapp.pe es admin', () {
      expect(esCorreoAdmin(' Administrador@CrediApp.pe '), isTrue);
      expect(esCorreoAdmin('admin@crediapp.pe'), isFalse);
      expect(esCorreoAdmin('rosa.delgado@prestamosya.pe'), isFalse);
    });

    test('El historial se ve desde otro dispositivo', () async {
      SharedPreferences.setMockInitialValues({});
      final supabase = FakeAdminApi();
      final s = AdminStore(api: supabase);
      await s.cargar();
      await s.cambiarEstado(s.prestamistas.first, EstadoPrestamista.suspendido);
      s.reiniciar();
      expect(s.prestamistas, isEmpty);
      expect(s.cargado, isFalse);
      expect(s.actividad, isNotEmpty);

      // Otro teléfono con la misma cuenta: mismo Supabase, sin datos locales.
      SharedPreferences.setMockInitialValues({});
      final otro = AdminStore(api: supabase);
      await otro.cargar();
      expect(otro.actividad.single.accion, contains('Suspendió'));
      expect(otro.errorActividad, isNull);
    });

    test('Los parámetros se ven desde otro dispositivo', () async {
      SharedPreferences.setMockInitialValues({});
      final supabase = FakeAdminApi();
      final s = AdminStore(api: supabase);
      s.parametros.montoMaximo = 8000;
      s.parametros.registroAbierto = false;
      await s.guardarParametros();

      SharedPreferences.setMockInitialValues({});
      final otro = AdminStore(api: supabase);
      await otro.cargarParametros();
      await otro.cargarActividad();
      expect(otro.parametros.montoMaximo, 8000);
      expect(otro.parametros.registroAbierto, isFalse);
      expect(otro.actividad.first.accion, contains('parámetros'));
    });

    test('Sin conexión usa la última copia de los parámetros', () async {
      SharedPreferences.setMockInitialValues({});
      final s = AdminStore(api: FakeAdminApi());
      s.parametros.cuotasMaximas = 20;
      await s.guardarParametros();

      final sinRed = AdminStore(api: FakeAdminApi(falla: Exception('network')));
      await sinRed.cargarParametros();
      expect(sinRed.parametros.cuotasMaximas, 20);
    });

    test('Si Supabase rechaza los parámetros, se informa el error', () async {
      final s = AdminStore(api: FakeAdminApi(falla: Exception('x')));
      await expectLater(s.guardarParametros(), throwsException);
      expect(s.actividad, isEmpty);
    });

    test(
      'Si no se puede guardar el historial, se avisa sin bloquear la acción',
      () async {
        final api = FakeAdminApi()
          ..fallaHistorial = const PostgrestException(
            message:
                'Could not find the function public.registrar_actividad_admin',
            code: 'PGRST202',
          );
        final s = AdminStore(api: api);
        await s.cargar();
        await s.cambiarEstado(
          s.prestamistas.first,
          EstadoPrestamista.suspendido,
        );
        expect(api.cambios['a1'], EstadoPrestamista.suspendido);
        expect(s.errorActividad, contains('Falta ejecutar el script SQL'));
      },
    );

    test('El cronograma dice si hay documento y separa la letra vencida', () {
      final c = CronogramaAdmin.fromJson({
        'tiene_documento': true,
        'tiene_comprobante': false,
        'tiene_compromiso': true,
        'letras': [
          {
            'numero': 1,
            'fecha': '09/12/2026 17:40',
            'estado': 'pagada',
            'monto': 300,
            'saldo': 0,
          },
          {
            'numero': 2,
            'fecha': '16/12/2026 17:40',
            'estado': 'vencida',
            'monto': 300,
            'saldo': 300,
          },
        ],
      });
      expect(c.tieneDocumento, isTrue);
      expect(c.tieneComprobante, isFalse);
      expect(c.tieneCompromiso, isTrue);
      expect(c.letras.first.pagada, isTrue);
      expect(c.letras.last.vencida, isTrue);
      expect(c.letras.last.fecha, '16/12/2026 17:40');
    });
  });

  test('La captura de pago dice de qué cuota es y se decodifica', () {
    final entrega = FotoPagoAdmin.fromJson({
      'id': 'f1',
      'fecha': '02/12/2026 10:00',
      'contenido': base64Encode(List<int>.filled(150, 7)),
    });
    final cuota = FotoPagoAdmin.fromJson({
      'id': 'f2',
      'cuota_numero': 2,
      'fecha': '09/12/2026 18:30',
      'contenido': base64Encode(List<int>.filled(150, 7)),
    });
    final rota = FotoPagoAdmin.fromJson({'id': 'f3', 'contenido': 'abc'});
    expect(entrega.titulo, 'Entrega del préstamo');
    expect(cuota.titulo, 'Cobro de la cuota 2');
    expect(cuota.bytes, isNotNull);
    expect(rota.bytes, isNull);
  });

  test(
    'El administrador elimina un prestamista y queda en el historial',
    () async {
      final api = FakeAdminApi();
      final s = AdminStore(api: api);
      await s.cargar();
      final rosa = s.prestamistas.first;
      final antes = s.prestamistas.length;

      await s.eliminarPrestamista(rosa);

      expect(api.eliminados, [rosa.id]);
      expect(s.prestamistas.length, antes - 1);
      expect(s.prestamistas.any((p) => p.id == rosa.id), isFalse);
      expect(s.actividad.first.accion, contains('Eliminó la cuenta'));
    },
  );
}

void _pruebasVerificacionDocumento() {
  test('El cliente llega como pendiente salvo que el admin diga otra cosa', () {
    final c = ClienteAdmin.fromJson({'id': 'c1', 'nombre': 'Ana Ruiz'});
    expect(c.docPendiente, isTrue);
    final r = ClienteAdmin.fromJson({
      'id': 'c2',
      'nombre': 'Luis',
      'verificacion': 'rechazado',
    });
    expect(r.docRechazado, isTrue);
    expect(r.conVerificacion('verificado').docVerificado, isTrue);
    expect(r.conVerificacion('verificado').nombre, 'Luis');
  });

  test('La constancia de consentimiento viaja con el cliente', () {
    final c = ClienteAdmin.fromJson({
      'id': 'c3',
      'nombre': 'Marta',
      'consentimiento': '03/12/2026 00:30',
    });
    expect(c.consentimiento, '03/12/2026 00:30');
    expect(c.conVerificacion('verificado').consentimiento, '03/12/2026 00:30');
    expect(ClienteAdmin.fromJson({'id': 'c4'}).consentimiento, isEmpty);
  });

  test('Abrir el documento de un cliente queda en el historial', () async {
    final api = FakeAdminApi();
    final s = AdminStore(api: api);
    await s.cargar();
    final c = ClienteAdmin.fromJson({'id': 'c9', 'nombre': 'Ana Ruiz'});

    await s.documentosDe(c);

    expect(s.actividad.first.accion, 'Vio el documento de Ana Ruiz');
    expect(s.actividad.first.tipo, TipoActividad.seguridad);
  });

  test(
    'Verificar un cliente guarda el estado y queda en el historial',
    () async {
      final api = FakeAdminApi();
      final s = AdminStore(api: api);
      await s.cargar();
      s.clientes.add(ClienteAdmin.fromJson({'id': 'c9', 'nombre': 'Ana Ruiz'}));

      await s.verificarCliente(s.clientes.first, 'rechazado');

      expect(api.verificaciones['c9'], 'rechazado');
      expect(s.clientes.first.docRechazado, isTrue);
      expect(
        s.actividad.first.accion,
        contains('Rechazó el documento de Ana Ruiz'),
      );
    },
  );

  group('Eliminar cliente', () {
    test(
      'El administrador borra un cliente, lo quita de la lista y lo registra',
      () async {
        final api = FakeAdminApi();
        final s = AdminStore(api: api);
        await s.cargar();
        final cliente = ClienteAdmin(
          id: 'k1',
          prestamistaId: 'a1',
          prestamista: 'Rosa Delgado',
          nombre: 'Juan Pérez',
          prestamos: 2,
        );
        s.clientes.add(cliente);

        await s.eliminarCliente(cliente);

        expect(api.clientesBorrados, ['k1']);
        expect(s.clientes.any((c) => c.id == 'k1'), isFalse);
        expect(
          s.actividad.first.accion,
          'Eliminó al cliente Juan Pérez con 2 préstamos de Rosa Delgado',
        );
      },
    );

    test(
      'Si la base rechaza el borrado, el cliente sigue en la lista',
      () async {
        final s = AdminStore(api: FakeAdminApi(falla: Exception('x')));
        final cliente = ClienteAdmin(
          id: 'k2',
          prestamistaId: 'a1',
          prestamista: 'Rosa',
          nombre: 'Ana',
        );
        s.clientes.add(cliente);

        await expectLater(s.eliminarCliente(cliente), throwsException);
        expect(s.clientes, contains(cliente));
        expect(s.actividad, isEmpty);
      },
    );
  });
}
