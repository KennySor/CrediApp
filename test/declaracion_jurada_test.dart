import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crediapp/declaracion_jurada.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('errorPdfDeclaracionParaAlta', () {
    test('exige un PDF válido para el alta', () {
      expect(errorPdfDeclaracionParaAlta(null), contains('PDF firmado'));
      expect(
        errorPdfDeclaracionParaAlta(Uint8List.fromList([1, 2, 3])),
        contains('1.4 MB'),
      );
      final pdf = Uint8List.fromList([
        0x25, 0x50, 0x44, 0x46, // %PDF
        ...List<int>.filled(120, 0),
      ]);
      expect(errorPdfDeclaracionParaAlta(pdf), isNull);
    });
  });

  group('errorListoParaDeclaracion', () {
    test('exige nombre, documento y dirección válidos', () {
      expect(
        errorListoParaDeclaracion(
          nombre: '',
          documento: '12345678',
          tipoDocumento: 'dni',
          direccion: 'Av. Lima 123',
        ),
        isNotNull,
      );
      expect(
        errorListoParaDeclaracion(
          nombre: 'Ana López',
          documento: '123',
          tipoDocumento: 'dni',
          direccion: 'Av. Lima 123',
        ),
        isNotNull,
      );
      expect(
        errorListoParaDeclaracion(
          nombre: 'Ana López',
          documento: '12345678',
          tipoDocumento: 'dni',
          direccion: '',
        ),
        isNotNull,
      );
      expect(
        errorListoParaDeclaracion(
          nombre: 'Ana López Pérez',
          documento: '12345678',
          tipoDocumento: 'dni',
          direccion: 'Av. Lima 123, San Isidro',
        ),
        isNull,
      );
    });
  });

  group('errorDeclaracionJurada', () {
    tearDown(() {
      clientesConDeclaracion.value = <String>{};
    });

    test('bloquea préstamo sin PDF y lo permite con PDF en memoria', () {
      expect(
        errorDeclaracionJurada('c1'),
        contains('declaración jurada'),
      );
      clientesConDeclaracion.value = {'c1'};
      expect(errorDeclaracionJurada('c1'), isNull);
      expect(clienteTieneDeclaracion('c1'), isTrue);
      expect(errorDeclaracionJurada('c2'), isNotNull);
    });

    test('id vacío no bloquea', () {
      expect(errorDeclaracionJurada(''), isNull);
    });
  });

  test('lugarFechaDeclaracion usa Lima y la fecha dada', () {
    expect(
      lugarFechaDeclaracion(DateTime(2026, 3, 5)),
      'Lima, 05/03/2026',
    );
  });

  test('generarDocxDeclaracion rellena los marcadores del Word', () async {
    final bytes = await generarDocxDeclaracion(
      nombre: 'Ana López Pérez',
      documento: '12345678',
      direccion: 'Av. Lima 123, San Isidro',
      tipoDocumento: 'dni',
      ahora: DateTime(2026, 3, 5),
    );
    expect(bytes.length, greaterThan(100));
    final zip = ZipDecoder().decodeBytes(bytes);
    final xml = utf8.decode(
      zip.findFile('word/document.xml')!.content,
    );
    expect(xml, contains('Ana López Pérez'));
    expect(xml, contains('12345678'));
    expect(xml, contains('Av. Lima 123, San Isidro'));
    expect(xml, contains('Lima, 05/03/2026'));
    expect(xml, isNot(contains('{{NOMBRE}}')));
    expect(xml, isNot(contains('{{DOCUMENTO}}')));
  });
}
