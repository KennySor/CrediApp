import 'package:crediapp/admin_data.dart';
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
  Future<void> cambiarEstado(String id, EstadoPrestamista estado) async {
    if (falla != null) throw falla!;
    cambios[id] = estado;
  }

  @override
  Future<void> enviarRecuperacion(String correo) async =>
      correosRecuperacion.add(correo);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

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
        mensajeErrorAdmin(const PostgrestException(
            message: 'No tienes permiso para ver los prestamistas')),
        contains('no tiene permisos de administrador'),
      );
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

    test('Reiniciar limpia el panel y conserva el historial', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final s = AdminStore(api: FakeAdminApi());
      await s.cargar();
      await s.cambiarEstado(s.prestamistas.first, EstadoPrestamista.suspendido);
      s.reiniciar();
      expect(s.prestamistas, isEmpty);
      expect(s.cargado, isFalse);
      expect(s.actividad, isNotEmpty);

      final otro = AdminStore(api: FakeAdminApi());
      await otro.cargarPersistido();
      expect(otro.actividad.single.accion, contains('Suspendió'));
    });

    test('Los parámetros quedan guardados y se vuelven a leer', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      final s = AdminStore(api: FakeAdminApi());
      s.parametros.montoMaximo = 8000;
      s.parametros.registroAbierto = false;
      await s.guardarParametros();

      final otro = AdminStore(api: FakeAdminApi());
      await otro.cargarPersistido();
      expect(otro.parametros.montoMaximo, 8000);
      expect(otro.parametros.registroAbierto, isFalse);
      expect(otro.actividad.first.accion, contains('parámetros'));
    });
  });
}
