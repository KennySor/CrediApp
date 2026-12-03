import 'dart:typed_data';

import 'package:crediapp/data.dart';
import 'package:crediapp/documentos_cliente.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El DNI tiene 8 dígitos y el carné 9 caracteres', () {
    expect(validarNumeroDocumento('dni', '12345678'), isNull);
    expect(validarNumeroDocumento('dni', '1234567'), isNotNull);
    expect(validarNumeroDocumento('carnet', '001234567'), isNull);
    expect(validarNumeroDocumento('carnet', '12345678'), isNotNull);
    expect(validarNumeroDocumento('dni', '12345678', repetido: true), contains('registrado'));
    expect(etiquetaDocumento('12345678'), 'DNI 12345678');
    expect(etiquetaDocumento('001234567'), 'Carné 001234567');
  });

  test('Registrar un cliente pide las dos caras o un PDF', () {
    expect(validarArchivosDocumento(fotos: 0, tienePdf: false), isNotNull);
    expect(validarArchivosDocumento(fotos: 1, tienePdf: false), isNotNull);
    expect(validarArchivosDocumento(fotos: 2, tienePdf: false), isNull);
    expect(validarArchivosDocumento(fotos: 3, tienePdf: false), isNull);
    expect(validarArchivosDocumento(fotos: 4, tienePdf: false), isNotNull);
    expect(validarArchivosDocumento(fotos: 0, tienePdf: true, modoPdf: true), isNull);
    expect(validarArchivosDocumento(fotos: 0, tienePdf: false, modoPdf: true), isNotNull);
    expect(esPdf(Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d])), isTrue);
  });

  test('El perfil avisa la cuota que sigue de cada préstamo', () {
    final prestamos = [
      Prestamo(
        id: 'p1',
        codigo: '0001',
        clienteId: 'c1',
        monto: 200,
        tasa: 0,
        frecuencia: 'Semanal',
        fecha: '01/11/2026',
        estado: EstadoPrestamo.activo,
        cuotas: [
          Cuota(numero: 1, fecha: '01/01/2020', monto: 100, estado: EstadoCuota.pendiente),
          Cuota(numero: 2, fecha: '01/12/2026', monto: 100, estado: EstadoCuota.pendiente),
        ],
      ),
      Prestamo(
        id: 'p2',
        codigo: '0002',
        clienteId: 'c2',
        monto: 100,
        tasa: 0,
        frecuencia: 'Mensual',
        fecha: '01/11/2026',
        estado: EstadoPrestamo.finalizado,
        cuotas: [
          Cuota(numero: 1, fecha: '01/11/2026', monto: 100, estado: EstadoCuota.pagada),
        ],
      ),
    ];

    final avisos = vencimientosPorPrestamo(prestamos);
    expect(avisos, hasLength(1));
    expect(avisos.single.cuota.numero, 1);
    expect(avisos.single.vencido, isTrue);
  });
}
