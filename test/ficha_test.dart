import 'package:crediapp/ficha.dart';
import 'package:crediapp/validaciones.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Quién puede eliminar un cliente', () {
    test('El prestamista solo borra clientes sin préstamos', () {
      expect(
        puedeEliminarCliente(tienePrestamos: false, esAdmin: false),
        isTrue,
      );
      expect(
        puedeEliminarCliente(tienePrestamos: true, esAdmin: false),
        isFalse,
      );
    });

    test('El administrador borra cualquier cliente', () {
      expect(puedeEliminarCliente(tienePrestamos: true, esAdmin: true), isTrue);
      expect(
        puedeEliminarCliente(tienePrestamos: false, esAdmin: true),
        isTrue,
      );
    });
  });

  group('Datos que el administrador cambió en una cuenta', () {
    test('Lee la ficha que llega como lista de una fila', () {
      final ficha = leerFicha([
        {
          'nombre': ' Lucía Paredes ',
          'telefono': '911222333',
          'editado_por_admin': true,
        },
      ]);
      expect(ficha, isNotNull);
      expect(ficha!.nombre, 'Lucía Paredes');
      expect(ficha.telefono, '911222333');
      expect(ficha.editadoPorAdmin, isTrue);
    });

    test('También lee la fila sola y tolera vacíos', () {
      final ficha = leerFicha({'nombre': 'Ana', 'telefono': null});
      expect(ficha!.telefono, '');
      expect(ficha.editadoPorAdmin, isFalse);
      expect(leerFicha([]), isNull);
      expect(leerFicha(null), isNull);
      expect(leerFicha('algo raro'), isNull);
    });

    test('Solo se copian al teléfono si el administrador los cambió', () {
      final cambiada = leerFicha([
        {
          'nombre': 'Lucía Paredes',
          'telefono': '911222333',
          'editado_por_admin': true,
        },
      ]);
      expect(datosParaCopiar(cambiada), (
        nombre: 'Lucía Paredes',
        telefono: '911222333',
      ));

      final propia = leerFicha([
        {
          'nombre': 'Lucía Paredes',
          'telefono': '911222333',
          'editado_por_admin': false,
        },
      ]);
      expect(datosParaCopiar(propia), isNull);
    });

    test('Un nombre vacío del servidor nunca pisa el del teléfono', () {
      final sinNombre = leerFicha([
        {'nombre': '  ', 'telefono': '911222333', 'editado_por_admin': true},
      ]);
      expect(datosParaCopiar(sinNombre), isNull);
      expect(datosParaCopiar(null), isNull);
    });
  });

  group('Nombre de una persona', () {
    test('Pide el nombre y que tenga un largo razonable', () {
      expect(errorNombrePersona(null), isNotNull);
      expect(errorNombrePersona('   '), isNotNull);
      expect(errorNombrePersona('Al'), isNotNull);
      expect(errorNombrePersona('x' * 81), isNotNull);
      expect(errorNombrePersona('123456'), 'El nombre debe tener letras');
    });

    test('Acepta nombres con tildes y espacios de más', () {
      expect(errorNombrePersona('María  José Núñez'), isNull);
      expect(errorNombrePersona('Ana'), isNull);
    });
  });
}
