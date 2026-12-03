import 'dart:convert';

import 'package:crediapp/compromiso.dart';
import 'package:crediapp/data.dart';
import 'package:crediapp/docx_compromiso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'El compromiso nombra al cliente, el monto y dice que no es un certificado',
    () {
      final texto = textoCompromiso(
        prestamista: 'Rosa',
        cliente: 'Ana López',
        documento: '12345678',
        monto: 1000,
        tasa: 20,
        frecuencia: 'Semanal',
        cuotas: [
          Cuota(
            numero: 1,
            fecha: '09/12/2026 17:40',
            monto: 300,
            estado: EstadoCuota.pendiente,
          ),
          Cuota(
            numero: 2,
            fecha: '16/12/2026 17:40',
            monto: 300,
            estado: EstadoCuota.pendiente,
          ),
        ],
        firmadoEn: DateTime(2026, 12, 2, 18, 30),
      );
      expect(texto, contains('Ana López'));
      expect(texto, contains('DNI 12345678'));
      expect(texto, contains('Rosa'));
      expect(texto, contains('Cuota 01'));
      expect(texto, contains('02/12/2026 18:30'));
      expect(texto, contains('No es un certificado digital'));
      final word = docxDeTexto(texto);
      expect(utf8.decode(word, allowMalformed: true), contains('Ana López'));
      expect(
        utf8.decode(word, allowMalformed: true),
        contains('word/document.xml'),
      );
    },
  );

  test('El compromiso lleva el número del préstamo cuando se conoce', () {
    final con = textoCompromiso(
      prestamista: 'Ana',
      cliente: 'Luis Pérez',
      documento: '12345678',
      monto: 500,
      tasa: 10,
      frecuencia: 'Semanal',
      cuotas: const [],
      codigo: '3',
    );
    final sin = textoCompromiso(
      prestamista: 'Ana',
      cliente: 'Luis Pérez',
      documento: '12345678',
      monto: 500,
      tasa: 10,
      frecuencia: 'Semanal',
      cuotas: const [],
    );
    expect(con, contains('Préstamo N.º 3'));
    expect(sin, isNot(contains('Préstamo N.º')));
  });

  test('registrarPrestamo usa el número que asigna la base', () {
    final tienda = AppStore();
    final p = tienda.registrarPrestamo(
      clienteId: 'c1',
      monto: 400,
      tasa: 10,
      nCuotas: 4,
      frecuencia: 'Semanal',
      fecha: '02/12/2026',
      id: 'abc',
      codigo: '7',
    );
    expect(p.codigo, '7');
  });
}
