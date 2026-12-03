import 'package:crediapp/validaciones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El monto del préstamo explica qué falta', () {
    expect(errorMontoPrestamo('', 10000), contains('cuánto'));
    expect(errorMontoPrestamo('abc', 10000), contains('números'));
    expect(errorMontoPrestamo('0', 10000), contains('mínimo'));
    expect(errorMontoPrestamo('10001', 10000), contains('máximo'));
    expect(errorMontoPrestamo('1000', 10000), isNull);
    expect(errorMontoPrestamo('1000,50', 10000), isNull);
    expect(errorMontoPrestamo('1.2.3', 10000), isNotNull);
  });

  test('El interés acepta 0 y rechaza lo que pasa el máximo', () {
    expect(errorTasa('', 100), isNotNull);
    expect(errorTasa('0', 100), isNull);
    expect(errorTasa('20', 100), isNull);
    expect(errorTasa('101', 100), isNotNull);
    expect(errorTasa('-5', 100), isNotNull);
  });

  test('Las cuotas dependen de la frecuencia y del tope del administrador', () {
    expect(errorCuotas('4', 'Semanal', 52), isNull);
    expect(errorCuotas('53', 'Semanal', 52), isNotNull);
    expect(errorCuotas('13', 'Mensual', 52), contains('12'));
    expect(errorCuotas('25', 'Quincenal', 52), contains('24'));
    expect(errorCuotas('30', 'Semanal', 20), contains('20'));
    expect(errorCuotas('0', 'Semanal', 52), isNotNull);
    expect(errorCuotas('', 'Semanal', 52), isNotNull);
    expect(errorCuotas('2.5', 'Semanal', 52), isNotNull);
    expect(maximoDeCuotas('Mensual', 52), 12);
    expect(maximoDeCuotas('Semanal', 0), 52);
  });

  test('El pago no puede pasar lo que falta más el recargo', () {
    expect(errorMontoPago('', 300), isNotNull);
    expect(errorMontoPago('0', 300), isNotNull);
    expect(errorMontoPago('300', 300), isNull);
    expect(errorMontoPago('310', 310), isNull);
    expect(errorMontoPago('310', 300), contains('Supera'));
    expect(errorMontoPago('1.2.3', 300), isNotNull);
  });

  test('El recargo puede quedar vacío o en cero', () {
    expect(errorRecargo(''), isNull);
    expect(errorRecargo('0'), isNull);
    expect(errorRecargo('10'), isNull);
    expect(errorRecargo('abc'), isNotNull);
    expect(errorRecargo('-1'), isNotNull);
    expect(errorRecargo('1001'), isNotNull);
  });

  test('El celular dice cuántos dígitos faltan', () {
    expect(errorCelular('987654321'), isNull);
    expect(errorCelular('', obligatorio: false), isNull);
    expect(errorCelular(''), isNotNull);
    expect(errorCelular('98765'), contains('faltan 4'));
    expect(errorCelular('887654321'), contains('empieza con 9'));
    expect(errorCelular('98a654321'), contains('Solo números'));
  });

  test('La hora se escribe igual en cualquier teléfono', () {
    expect(horaEnTexto(8, 0), '08:00 a. m.');
    expect(horaEnTexto(0, 5), '12:05 a. m.');
    expect(horaEnTexto(12, 0), '12:00 p. m.');
    expect(horaEnTexto(21, 30), '09:30 p. m.');
  });

  test('El aviso no puede quedar en el pasado', () {
    final ahora = DateTime(2026, 12, 2, 12);
    expect(errorMomentoAviso(null, ahora), isNotNull);
    expect(
      errorMomentoAviso(DateTime(2026, 12, 2, 11), ahora),
      contains('ya pasó'),
    );
    expect(errorMomentoAviso(DateTime(2026, 12, 2, 12), ahora), isNotNull);
    expect(errorMomentoAviso(DateTime(2026, 12, 2, 13), ahora), isNull);
  });

  test('La dirección del cliente es obligatoria', () {
    expect(errorDireccion(''), isNotNull);
    expect(errorDireccion('  '), isNotNull);
    expect(errorDireccion('Av.'), isNotNull);
    expect(errorDireccion('Av. Lima 123'), isNull);
  });
}
