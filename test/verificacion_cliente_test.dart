import 'package:crediapp/data.dart';
import 'package:crediapp/recargo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Solo un cliente verificado puede recibir un préstamo', () {
    expect(errorVerificacionCliente('verificado'), isNull);
    expect(
      errorVerificacionCliente('pendiente'),
      contains('todavía no está verificado'),
    );
    expect(errorVerificacionCliente('rechazado'), contains('rechazó'));
  });

  test('Los clientes de demo y los sin dato salen verificados', () {
    final demo = Cliente(
      id: 'd1',
      nombre: 'Demo',
      dni: '12345678',
      telefono: '',
      direccion: '',
    );
    expect(demo.verificacion, 'verificado');
    expect(errorVerificacionCliente(demo.verificacion), isNull);
  });
}
