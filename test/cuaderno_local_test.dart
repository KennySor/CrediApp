import 'package:crediapp/cuaderno_local.dart';
import 'package:crediapp/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store.clientes.clear();
    store.prestamos.clear();
    store.pagos.clear();
    store.recordatorios.clear();
    store.avisos.clear();
    store.copiaLocal = false;
    store.anotacionesPorSubir = 0;
  });

  test('El cobro sigue el número de cuota', () {
    final prestamo = Prestamo(
      id: 'p1',
      codigo: '0001',
      clienteId: 'c1',
      monto: 300,
      tasa: 0,
      frecuencia: 'Semanal',
      fecha: '01/11/2026',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(
          numero: 1,
          fecha: '08/11/2026',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
        Cuota(
          numero: 2,
          fecha: '15/11/2026',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
        Cuota(
          numero: 4,
          fecha: '29/11/2026',
          monto: 100,
          montoPagado: 20,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    expect(cuotaEnTurno(prestamo)?.numero, 1);

    prestamo.cuotas.first.montoPagado = 100;
    prestamo.cuotas.first.estado = EstadoCuota.pagada;
    expect(cuotaEnTurno(prestamo)?.numero, 2);
  });

  test('Solo se tacha un préstamo sin cobros', () {
    final limpio = Prestamo(
      id: 'p1',
      codigo: '0001',
      clienteId: 'c1',
      monto: 100,
      tasa: 10,
      frecuencia: 'Semanal',
      fecha: '01/11/2026',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(
          numero: 1,
          fecha: '08/11/2026',
          monto: 55,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    expect(sePuedeTachar(limpio), isTrue);

    limpio.cuotas.first.montoPagado = 10;
    expect(sePuedeTachar(limpio), isFalse);

    limpio.cuotas.first.montoPagado = 0;
    limpio.estado = EstadoPrestamo.cancelado;
    expect(sePuedeTachar(limpio), isFalse);
  });

  test('La copia del cuaderno vuelve a cargar la lista del día', () async {
    store.clientes.add(
      Cliente(
        id: 'c1',
        nombre: 'Ana',
        dni: '12345678',
        telefono: '987654321',
        direccion: 'Lima',
      ),
    );
    store.registrarPrestamo(
      clienteId: 'c1',
      monto: 100,
      tasa: 0,
      nCuotas: 1,
      frecuencia: 'Semanal',
      fecha: '01/11/2026',
      id: 'prestamo-1',
      cuotasGeneradas: [
        Cuota(
          id: 'cuota-1',
          numero: 1,
          fecha: '01/01/2020',
          monto: 100,
          estado: EstadoCuota.vencida,
        ),
      ],
    );
    await guardarCopia('usuario-1');

    store.clientes.clear();
    store.prestamos.clear();
    final ok = await restaurarCopia('usuario-1');

    expect(ok, isTrue);
    expect(store.clientes.single.nombre, 'Ana');
    expect(store.paraAnotarHoy, isNotEmpty);
    expect(store.paraAnotarHoy.single.value.id, 'cuota-1');
  });

  test('Sin señal se conservan las anotaciones que faltan subir', () async {
    await encolar(
      'usuario-2',
      const AnotacionPendiente(tipo: 'cobro', datos: {'n': 1}),
    );
    await encolar(
      'usuario-2',
      const AnotacionPendiente(tipo: 'cobro', datos: {'n': 2}),
    );

    await subirPendientes('usuario-2', (anotacion) async {
      if (anotacion.datos['n'] == 1) throw Exception('SocketException');
    });

    final quedan = await leerPendientes('usuario-2');
    expect(quedan.map((a) => a.datos['n']), [1, 2]);

    await subirPendientes('usuario-2', (_) async {});
    expect(await leerPendientes('usuario-2'), isEmpty);
  });

  test('Anotar un cobro baja el saldo de la cuota', () {
    store.clientes.add(
      Cliente(
        id: 'c1',
        nombre: 'Ana',
        dni: '12345678',
        telefono: '987654321',
        direccion: 'Lima',
      ),
    );
    final prestamo = store.registrarPrestamo(
      clienteId: 'c1',
      monto: 100,
      tasa: 0,
      nCuotas: 1,
      frecuencia: 'Semanal',
      fecha: '01/11/2026',
      id: 'prestamo-2',
      cuotasGeneradas: [
        Cuota(
          id: 'cuota-2',
          numero: 1,
          fecha: '01/11/2026',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    anotarCobroEnCuaderno(
      prestamo: prestamo,
      cuota: prestamo.cuotas.single,
      monto: 40,
      fechaTexto: '30/11/2026',
    );
    expect(prestamo.cuotas.single.saldoPendiente, 60);
    expect(store.pagos.single.monto, 40);
    expect(store.copiaLocal, isTrue);
  });
}
