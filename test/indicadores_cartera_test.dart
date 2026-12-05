import 'package:crediapp/data.dart';
import 'package:flutter_test/flutter_test.dart';

AppStore _storeVacio() => AppStore(nombre: 'Test', correo: 't@t.pe');

void main() {
  test('Letra pagada a tiempo y con retraso según último abono', () {
    final store = _storeVacio();
    store.prestamos.add(
      Prestamo(
        id: 'p1',
        codigo: '0001',
        clienteId: 'c1',
        monto: 200,
        tasa: 10,
        frecuencia: 'Semanal',
        fecha: '01/11/2026',
        estado: EstadoPrestamo.activo,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '08/11/2026',
            monto: 100,
            montoPagado: 100,
            estado: EstadoCuota.pagada,
          ),
          Cuota(
            numero: 2,
            fecha: '15/11/2026',
            monto: 100,
            montoPagado: 100,
            estado: EstadoCuota.pagada,
          ),
        ],
      ),
    );
    store.pagos.addAll([
      Pago(
        clienteNombre: 'Ana',
        detalle: 'Cuota 1',
        fecha: '08/11/2026',
        monto: 100,
        prestamoId: 'p1',
        cuotaNumero: 1,
      ),
      Pago(
        clienteNombre: 'Ana',
        detalle: 'Cuota 2',
        fecha: '18/11/2026',
        monto: 100,
        prestamoId: 'p1',
        cuotaNumero: 2,
      ),
    ]);

    final i = IndicadoresCartera.desde(store);
    expect(i.letrasPagadasATiempo, 1);
    expect(i.letrasPagadasConRetraso, 1);
    expect(i.porcentajePuntualidad, 50);
    expect(pagoFueConRetraso(store.pagos[0], store.prestamos.first), isFalse);
    expect(pagoFueConRetraso(store.pagos[1], store.prestamos.first), isTrue);
  });

  test('Cuota vencida abierta cuenta en mora y créditos en atraso', () {
    final store = _storeVacio();
    store.clientes.add(
      Cliente(
        id: 'c2',
        nombre: 'Luis',
        dni: '12345678',
        telefono: '987654321',
        direccion: 'Lima',
      ),
    );
    store.prestamos.add(
      Prestamo(
        id: 'p2',
        codigo: '0002',
        clienteId: 'c2',
        monto: 120,
        tasa: 10,
        frecuencia: 'Semanal',
        fecha: '01/10/2026',
        estado: EstadoPrestamo.atrasado,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '08/10/2026',
            monto: 120,
            montoPagado: 0,
            estado: EstadoCuota.vencida,
          ),
        ],
      ),
    );

    final i = IndicadoresCartera.desde(store);
    expect(i.creditosEnCurso, 1);
    expect(i.creditosAlDia, 0);
    expect(i.creditosEnAtraso, 1);
    expect(i.cuotasVencidasPendientes, 1);
    expect(i.montoEnMora, 120);
    expect(i.clientesEnMora, 1);
    expect(i.letrasPagadasATiempo, 0);
    expect(i.letrasPagadasConRetraso, 0);
  });

  test('Crédito activo sin mora cuenta como en curso al día', () {
    final store = _storeVacio();
    store.prestamos.add(
      Prestamo(
        id: 'p3',
        codigo: '0003',
        clienteId: 'c3',
        monto: 100,
        tasa: 10,
        frecuencia: 'Semanal',
        fecha: '01/12/2026',
        estado: EstadoPrestamo.activo,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '20/12/2026',
            monto: 100,
            estado: EstadoCuota.pendiente,
          ),
        ],
      ),
    );

    final i = IndicadoresCartera.desde(store);
    expect(i.creditosEnCurso, 1);
    expect(i.creditosAlDia, 1);
    expect(i.creditosEnAtraso, 0);
    expect(i.cuotasVencidasPendientes, 0);
    expect(i.montoEnMora, 0);
  });
}
