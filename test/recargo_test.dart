import 'package:crediapp/data.dart';
import 'package:crediapp/recargo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'El primer día de atraso sugiere S/ 10 y cada 14 días suma otra semana',
    () {
      final vence = DateTime(2026, 12, 9, 17, 40);
      expect(recargoSugerido(vence, DateTime(2026, 12, 9, 17, 40)), 0);
      expect(recargoSugerido(vence, DateTime(2026, 12, 9, 18)), 0);
      expect(recargoSugerido(vence, DateTime(2026, 12, 10, 8)), 10);
      expect(recargoSugerido(vence, DateTime(2026, 12, 16, 10)), 10);
      expect(recargoSugerido(vence, DateTime(2026, 12, 23, 10)), 20);
    },
  );

  test('No se presta de nuevo si ese cliente ya tiene una cuota vencida', () {
    final prestamos = [
      Prestamo(
        id: 'p1',
        codigo: '0001',
        clienteId: 'al-dia',
        monto: 100,
        tasa: 20,
        frecuencia: 'Semanal',
        fecha: '02/12/2026 10:00',
        estado: EstadoPrestamo.activo,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '20/12/2026 10:00',
            monto: 120,
            estado: EstadoCuota.pendiente,
          ),
        ],
      ),
      Prestamo(
        id: 'p2',
        codigo: '0002',
        clienteId: 'atrasado',
        monto: 100,
        tasa: 20,
        frecuencia: 'Semanal',
        fecha: '01/11/2026 10:00',
        estado: EstadoPrestamo.atrasado,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '08/11/2026 10:00',
            monto: 120,
            estado: EstadoCuota.vencida,
          ),
          Cuota(
            numero: 2,
            fecha: '15/11/2026 10:00',
            monto: 120,
            estado: EstadoCuota.pendiente,
          ),
        ],
      ),
    ];
    final ahora = DateTime(2026, 12, 2, 12);
    expect(clienteConCuotaVencida(prestamos, 'al-dia', ahora), isFalse);
    expect(clienteConCuotaVencida(prestamos, 'atrasado', ahora), isTrue);
    final hoyTarde = [
      Prestamo(
        id: 'p3',
        codigo: '0003',
        clienteId: 'mismo-dia',
        monto: 100,
        tasa: 20,
        frecuencia: 'Semanal',
        fecha: '02/12/2026 10:00',
        estado: EstadoPrestamo.activo,
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '02/12/2026 10:00',
            monto: 120,
            estado: EstadoCuota.pendiente,
          ),
        ],
      ),
    ];
    expect(
      clienteConCuotaVencida(hoyTarde, 'mismo-dia', DateTime(2026, 12, 2, 18)),
      isFalse,
    );
  });

  Prestamo prestamoDe(String id, String cliente, EstadoPrestamo estado) =>
      Prestamo(
        id: id,
        codigo: id,
        clienteId: cliente,
        monto: 100,
        tasa: 10,
        frecuencia: 'Diaria',
        fecha: '02/12/2026 10:00',
        estado: estado,
        cuotas: [],
      );

  test(
    'Un cliente puede tener máximo 2 préstamos vigentes, aunque no tenga nada vencido',
    () {
      // La lista de la app va del más nuevo al más viejo.
      final nuevo = prestamoDe('segundo', 'ana', EstadoPrestamo.activo);
      final viejo = prestamoDe('primero', 'ana', EstadoPrestamo.activo);

      expect(errorLimitePrestamos([], 'ana'), isNull);
      expect(errorLimitePrestamos([viejo], 'ana'), isNull);
      final dos = [nuevo, viejo];
      expect(errorLimitePrestamos(dos, 'ana'), contains('máximo es 2'));
      expect(errorLimitePrestamos(dos, 'luis'), isNull);
      expect(ordenDelPrestamo(dos, viejo), 1);
      expect(ordenDelPrestamo(dos, nuevo), 2);
    },
  );

  test('Los préstamos terminados no cuentan para el límite', () {
    final pagado = prestamoDe('pagado', 'ana', EstadoPrestamo.cancelado);
    final cerrado = prestamoDe('cerrado', 'ana', EstadoPrestamo.finalizado);
    final vigente = prestamoDe('vigente', 'ana', EstadoPrestamo.atrasado);
    expect(errorLimitePrestamos([vigente, cerrado, pagado], 'ana'), isNull);
    expect(ordenDelPrestamo([vigente, cerrado, pagado], vigente), 1);
    expect(ordenDelPrestamo([vigente, cerrado, pagado], pagado), 0);
  });
}
