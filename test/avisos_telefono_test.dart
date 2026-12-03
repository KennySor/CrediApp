import 'package:crediapp/avisos_telefono.dart';
import 'package:crediapp/data.dart';
import 'package:flutter_test/flutter_test.dart';

Prestamo _prestamo({
  required String id,
  required EstadoPrestamo estado,
  required List<Cuota> cuotas,
}) {
  return Prestamo(
    id: id,
    codigo: id,
    clienteId: 'c1',
    monto: 1000,
    tasa: 20,
    frecuencia: 'Semanal',
    fecha: '02/12/2026',
    estado: estado,
    cuotas: cuotas,
  );
}

void main() {
  test('El aviso del teléfono es a las 8:00 del día que vence', () {
    final plan = planAvisosTelefono(
      ahora: DateTime(2026, 12, 2, 9),
      diasAviso: 3,
      prestamos: [
        _prestamo(
          id: 'lejos',
          estado: EstadoPrestamo.activo,
          cuotas: [
            Cuota(
              numero: 1,
              fecha: '09/12/2026',
              monto: 300,
              estado: EstadoCuota.pendiente,
            ),
          ],
        ),
      ],
    );

    expect(plan.map((a) => a.dia).toList(), [DateTime(2026, 12, 9)]);
    expect(plan.single.tono, TonoAviso.hoy);
    expect(plan.single.cuerpo, 'Hoy tienes cuotas por anotar.');
    expect(plan.single.cuerpo, isNot(contains('c1')));
  });

  test('Una cuota vencida avisa hoy y los dos días siguientes', () {
    final plan = planAvisosTelefono(
      ahora: DateTime(2026, 12, 2, 9),
      diasAviso: 3,
      prestamos: [
        _prestamo(
          id: 'tarde',
          estado: EstadoPrestamo.atrasado,
          cuotas: [
            Cuota(
              numero: 1,
              fecha: '20/11/2026',
              monto: 300,
              estado: EstadoCuota.vencida,
            ),
          ],
        ),
        _prestamo(
          id: 'cerrado',
          estado: EstadoPrestamo.cancelado,
          cuotas: [
            Cuota(
              numero: 1,
              fecha: '01/12/2026',
              monto: 100,
              estado: EstadoCuota.pendiente,
            ),
          ],
        ),
      ],
    );

    expect(plan.map((a) => '${a.dia.day}:${a.tono.name}').toList(), [
      '2:vencida',
      '3:vencida',
      '4:vencida',
    ]);
  });

  test('Un recordatorio pendiente suena a la hora elegida', () {
    expect(
      momentoRecordatorio('02/12/2026', '09:00 a. m.'),
      DateTime(2026, 12, 2, 9),
    );
    expect(
      momentoRecordatorio('02/12/2026', '09:30 p. m.'),
      DateTime(2026, 12, 2, 21, 30),
    );
    expect(
      momentoRecordatorio('02/12/2026', '14:05'),
      DateTime(2026, 12, 2, 14, 5),
    );

    final avisos = avisosDeRecordatorios(
      [
        Recordatorio(
          id: 'abc',
          titulo: 'María · #0001',
          motivo: 'Cuota próxima a vencer',
          fecha: '03/12/2026',
          hora: '18:15',
        ),
        Recordatorio(
          id: 'ya',
          titulo: 'Hecho',
          motivo: 'Confirmar pago',
          fecha: '03/12/2026',
          hora: '19:00',
          cumplido: true,
        ),
        Recordatorio(
          id: 'pasado',
          titulo: 'Ayer',
          motivo: 'Cuota vencida',
          fecha: '01/12/2026',
          hora: '08:00',
        ),
      ],
      DateTime(2026, 12, 2, 12),
    );

    expect(avisos, hasLength(1));
    expect(avisos.single.cuando, DateTime(2026, 12, 3, 18, 15));
    expect(avisos.single.titulo, 'Cuota próxima a vencer');
    expect(avisos.single.cuerpo, isNot(contains('María')));
  });

  test('El administrador avisa tres mañanas si hay cuotas vencidas', () {
    final vacio = planAvisosAdmin(
      hayVencidas: false,
      ahora: DateTime(2026, 12, 2, 9),
    );
    expect(vacio, isEmpty);

    final plan = planAvisosAdmin(
      hayVencidas: true,
      ahora: DateTime(2026, 12, 2, 9),
    );
    expect(plan.map((a) => a.dia.day).toList(), [2, 3, 4]);
    expect(plan.first.cuerpo.contains('S/'), isFalse);
    expect(plan.first.titulo, 'Cuotas vencidas');
  });

  test('Cada cuota futura avisa a la hora exacta en que vence', () {
    final prestamo = _prestamo(
      id: 'p9',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(numero: 1, fecha: '02/12/2026 09:00', monto: 100, estado: EstadoCuota.vencida),
        Cuota(numero: 2, fecha: '03/12/2026 15:30', monto: 100, estado: EstadoCuota.pendiente),
        Cuota(numero: 3, fecha: '04/12/2026 15:30', monto: 100, estado: EstadoCuota.pendiente),
      ],
    );
    final avisos = avisosPorCuota([prestamo], DateTime(2026, 12, 2, 12));

    expect(avisos.map((a) => a.cuando).toList(), [
      DateTime(2026, 12, 3, 15, 30),
      DateTime(2026, 12, 4, 15, 30),
    ]);
    expect(avisos.first.titulo, 'Cuota por cobrar');
    expect(avisos.first.cuerpo, isNot(contains('100')));
    expect(avisos.first.id, isNot(avisos.last.id));
    expect(avisos.first.id, idDeCuota('p9', 2));
  });

  test('Un préstamo cancelado no avisa y el tope por préstamo se respeta', () {
    final cuotas = [
      for (var i = 1; i <= 10; i++)
        Cuota(numero: i, fecha: '${(i + 3).toString().padLeft(2, '0')}/12/2026 10:00', monto: 10, estado: EstadoCuota.pendiente),
    ];
    final activo = _prestamo(id: 'a', estado: EstadoPrestamo.activo, cuotas: cuotas);
    final cancelado = _prestamo(id: 'b', estado: EstadoPrestamo.cancelado, cuotas: cuotas);
    final avisos = avisosPorCuota([activo, cancelado], DateTime(2026, 12, 2));
    expect(avisos.length, 5);
  });
}
