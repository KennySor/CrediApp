import 'package:crediapp/validaciones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Se muestra tal cual el mensaje de las reglas de la base', () {
    const error =
        'PostgrestException(message: CrediAPP: Este cliente ya tiene 2 préstamos vigentes (el máximo). Podrás darle otro, luego., code: P0001, details: , hint: null)';
    expect(
      mensajeReglaServidor(error),
      'Este cliente ya tiene 2 préstamos vigentes (el máximo). Podrás darle otro, luego.',
    );
    expect(
      mensajeReglaServidor('CrediAPP: El monto mínimo es S/ 1'),
      'El monto mínimo es S/ 1',
    );
  });

  test('Otros errores no se tocan', () {
    expect(mensajeReglaServidor('SocketException: sin red'), isNull);
    expect(mensajeReglaServidor(Exception('x')), isNull);
  });
}
