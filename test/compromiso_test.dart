import 'dart:convert';

import 'package:crediapp/compromiso.dart';
import 'package:crediapp/data.dart';
import 'package:crediapp/docx_compromiso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El compromiso nombra al cliente, el monto y dice que no es un certificado', () {
    final texto = textoCompromiso(
      prestamista: 'Rosa',
      cliente: 'Ana López',
      documento: '12345678',
      monto: 1000,
      tasa: 20,
      frecuencia: 'Semanal',
      cuotas: [
        Cuota(numero: 1, fecha: '09/12/2026 17:40', monto: 300, estado: EstadoCuota.pendiente),
        Cuota(numero: 2, fecha: '16/12/2026 17:40', monto: 300, estado: EstadoCuota.pendiente),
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
    expect(utf8.decode(word, allowMalformed: true), contains('word/document.xml'));
  });
}
