import 'dart:typed_data';

import 'package:crediapp/ocr_documento.dart';
import 'package:flutter_test/flutter_test.dart';

const _frente = '''
REPÚBLICA DEL PERÚ
DOCUMENTO NACIONAL DE IDENTIDAD
DNI 61422510 - 1
Primer apellido
BRILLYT
Segundo apellido
TERRONES
Pre nombres
VALERY
''';

void main() {
  group('Foto del documento', () {
    test('coincide cuando sale el mismo número y se reconoce el nombre', () {
      final l = analizarTextoDocumento(
        texto: _frente,
        documento: '61422510',
        nombre: 'Valery Brillyt Terrones Pérez',
      );
      expect(l.estado, EstadoFotoDocumento.coincide);
      expect(l.nombreCoincide, isTrue);
    });

    test('lee el número aunque el OCR lo parta con espacios o puntos', () {
      expect(
        analizarTextoDocumento(
          texto: 'DNI 6142 2510-1',
          documento: '61422510',
          nombre: 'Ana',
        ).estado,
        EstadoFotoDocumento.coincide,
      );
      expect(
        analizarTextoDocumento(
          texto: 'DNI 6142.2510',
          documento: '61422510',
          nombre: 'Ana',
        ).estado,
        EstadoFotoDocumento.coincide,
      );
    });

    test('no coincide si la foto trae otro número', () {
      final l = analizarTextoDocumento(
        texto: 'DNI 45678912 - 3\nGARCIA LOPEZ',
        documento: '61422510',
        nombre: 'Valery Brillyt',
      );
      expect(l.estado, EstadoFotoDocumento.noCoincide);
    });

    test('no confunde el número con parte de uno más largo', () {
      final l = analizarTextoDocumento(
        texto: 'CODIGO 9614225101',
        documento: '61422510',
        nombre: 'Ana',
      );
      expect(l.estado, isNot(EstadoFotoDocumento.coincide));
    });

    test('es ilegible si no hay ningún número', () {
      final l = analizarTextoDocumento(
        texto: 'REPUBLICA DEL PERU',
        documento: '61422510',
        nombre: 'Ana',
      );
      expect(l.estado, EstadoFotoDocumento.ilegible);
      expect(errorFotoDocumento(l), contains('No pude leer'));
    });

    test('la parte de atrás sin número no pesa si el frente sí coincide', () {
      final frente = analizarTextoDocumento(
        texto: _frente,
        documento: '61422510',
        nombre: 'Valery',
      );
      final atras = analizarTextoDocumento(
        texto: 'Domicilio Av. Lima',
        documento: '61422510',
        nombre: 'Valery',
      );
      expect(
        mejorLectura([atras, frente]).estado,
        EstadoFotoDocumento.coincide,
      );
      expect(mejorLectura([atras]).estado, EstadoFotoDocumento.ilegible);
    });

    test('un carné de extranjería se busca como texto', () {
      final l = analizarTextoDocumento(
        texto: 'CARNET DE EXTRANJERIA N° 001234567',
        documento: '001234567',
        nombre: 'Ana',
      );
      expect(l.estado, EstadoFotoDocumento.coincide);
    });

    test('revisarFotosDocumento bloquea si el número no coincide', () async {
      final foto = Uint8List.fromList(List<int>.filled(200, 1));
      final r = await revisarFotosDocumento(
        fotos: [foto],
        documento: '61422510',
        nombre: 'Ana',
        lector: (_) async => 'DNI 11111111',
      );
      expect(r.bloqueo, isNotNull);
      expect(r.coincide, isFalse);
    });

    test('si coincide, el cliente se puede verificar solo', () async {
      final foto = Uint8List.fromList(List<int>.filled(200, 1));
      final r = await revisarFotosDocumento(
        fotos: [foto],
        documento: '61422510',
        nombre: 'Ana',
        lector: (_) async => _frente,
      );
      expect(r.bloqueo, isNull);
      expect(r.coincide, isTrue);
    });

    test('si la foto es ilegible no bloquea, pero no verifica', () async {
      final foto = Uint8List.fromList(List<int>.filled(200, 1));
      final r = await revisarFotosDocumento(
        fotos: [foto],
        documento: '61422510',
        nombre: 'Ana',
        lector: (_) async => 'REPUBLICA DEL PERU',
      );
      expect(r.bloqueo, isNull);
      expect(r.coincide, isFalse);
    });

    test(
      'si el teléfono no puede leer fotos, no bloquea ni verifica',
      () async {
        final foto = Uint8List.fromList(List<int>.filled(200, 1));
        final r = await revisarFotosDocumento(
          fotos: [foto],
          documento: '61422510',
          nombre: 'Ana',
          lector: (_) async => throw UnsupportedError('sin ocr'),
        );
        expect(r.bloqueo, isNull);
        expect(r.coincide, isFalse);
      },
    );
  });
}
