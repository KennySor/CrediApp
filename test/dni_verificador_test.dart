import 'package:crediapp/dni_verificador.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Dígito verificador del DNI', () {
    test('calcula el dígito y la letra de ejemplos conocidos', () {
      expect(digitoVerificadorDni('12345678'), '1');
      expect(letraVerificadoraDni('12345678'), 'E');
      expect(digitoVerificadorDni('44444444'), '0');
      expect(letraVerificadoraDni('44444444'), 'D');
      expect(digitoVerificadorDni('10203040'), '6'); // suma múltiplo de 11
      expect(letraVerificadoraDni('10203040'), 'K');
      expect(digitoVerificadorDni('07654321'), '1'); // cero inicial cuenta
      expect(letraVerificadoraDni('07654321'), 'F');
    });

    test('acepta el dígito o la letra correctos', () {
      expect(errorVerificadorDni('12345678', '1'), isNull);
      expect(errorVerificadorDni('12345678', 'E'), isNull);
      expect(errorVerificadorDni('12345678', 'e'), isNull);
      expect(errorVerificadorDni('10203040', '6'), isNull);
    });

    test('rechaza un dígito que no corresponde', () {
      expect(errorVerificadorDni('12345678', '2'), isNotNull);
      expect(errorVerificadorDni('12345678', 'F'), isNotNull);
      // Un dígito cambiado en el número deja de coincidir.
      expect(errorVerificadorDni('12345679', '1'), isNotNull);
    });

    test('lo pide cuando está vacío y no opina si el DNI está incompleto', () {
      expect(errorVerificadorDni('12345678', ''), isNotNull);
      expect(errorVerificadorDni('12345678', null), isNotNull);
      expect(errorVerificadorDni('1234', '1'), isNull);
      expect(digitoVerificadorDni('1234'), isNull);
    });
  });
}
