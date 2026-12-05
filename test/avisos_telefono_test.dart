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

    final avisos = avisosDeRecordatorios([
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
    ], DateTime(2026, 12, 2, 12));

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

  test('Un solo aviso por día lista todas las letras de ese día', () {
    final p1 = Prestamo(
      id: 'p1',
      codigo: '1',
      clienteId: 'c1',
      monto: 1000,
      tasa: 20,
      frecuencia: 'Semanal',
      fecha: '01/12/2026',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(
          numero: 1,
          fecha: '03/12/2026 15:30',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
        Cuota(
          numero: 2,
          fecha: '04/12/2026 15:30',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    final p2 = Prestamo(
      id: 'p2',
      codigo: '2',
      clienteId: 'c2',
      monto: 500,
      tasa: 10,
      frecuencia: 'Semanal',
      fecha: '01/12/2026',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(
          numero: 5,
          fecha: '03/12/2026 10:00',
          monto: 50,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    final avisos = avisosPorCuota(
      [p1, p2],
      DateTime(2026, 12, 2, 12),
      nombresClientes: {'c1': 'Juan', 'c2': 'María'},
    );

    expect(avisos, hasLength(2));
    expect(avisos.map((a) => a.cuando).toList(), [
      DateTime(2026, 12, 3, 8),
      DateTime(2026, 12, 4, 8),
    ]);
    expect(avisos.first.titulo, 'Letras del 03/12/2026');
    expect(avisos.first.cuerpo, startsWith('2 letras:'));
    expect(avisos.first.cuerpo, contains('Juan · #1 · Cuota 1'));
    expect(avisos.first.cuerpo, contains('María · #2 · Cuota 5'));
    expect(avisos.first.cuerpo, isNot(contains('100')));
    expect(avisos.last.cuerpo, startsWith('1 letra:'));
    expect(avisos.first.id, idDeDiaLetras(DateTime(2026, 12, 3)));
    expect(avisos.last.id, idDeDiaLetras(DateTime(2026, 12, 4)));
  });

  test('La hora del préstamo no cierra el plazo: el día sigue abierto', () {
    final prestamo = _prestamo(
      id: 'hoy',
      estado: EstadoPrestamo.activo,
      cuotas: [
        Cuota(
          numero: 1,
          fecha: '02/12/2026 09:00',
          monto: 100,
          estado: EstadoCuota.pendiente,
        ),
      ],
    );
    final ahora = DateTime(2026, 12, 2, 12);
    expect(plazoCerrado(DateTime(2026, 12, 2, 9), ahora), isFalse);
    expect(plazoCerrado(DateTime(2026, 12, 1, 9), ahora), isTrue);
    // A las 12 ya pasó la 8:00 del mismo día: no se reprograma ese aviso.
    expect(avisosPorCuota([prestamo], ahora), isEmpty);
    final plan = planAvisosTelefono(
      ahora: ahora,
      diasAviso: 3,
      prestamos: [prestamo],
    );
    expect(plan.single.tono, TonoAviso.hoy);
    expect(plan.single.dia, DateTime(2026, 12, 2));
  });

  test('Un préstamo cancelado no avisa; un día genera un solo recordatorio', () {
    final cuotas = [
      for (var i = 1; i <= 10; i++)
        Cuota(
          numero: i,
          fecha: '${(i + 3).toString().padLeft(2, '0')}/12/2026 10:00',
          monto: 10,
          estado: EstadoCuota.pendiente,
        ),
    ];
    final activo = _prestamo(
      id: 'a',
      estado: EstadoPrestamo.activo,
      cuotas: cuotas,
    );
    final cancelado = _prestamo(
      id: 'b',
      estado: EstadoPrestamo.cancelado,
      cuotas: cuotas,
    );
    final avisos = avisosPorCuota([activo, cancelado], DateTime(2026, 12, 2));
    // 10 días distintos → 10 avisos (uno por día), el cancelado no suma.
    expect(avisos.length, 10);
    expect(avisos.every((a) => a.cuando.hour == 8), isTrue);
  });

  group('Atajos para elegir cuándo suena un recordatorio', () {
    final ahora = DateTime(2026, 12, 3, 10, 0, 40);

    test('Sin cuota solo ofrece momentos relativos a ahora', () {
      final o = opcionesDeMomento(ahora: ahora);
      expect(o.map((e) => e.etiqueta).toList(), [
        'En 5 segundos',
        'En 2 minutos',
        'En 1 hora',
        'Mañana 8:00',
      ]);
      expect(o[0].cuando, DateTime(2026, 12, 3, 10, 0, 45));
      expect(o[1].cuando, DateTime(2026, 12, 3, 10, 2, 40));
      expect(o[2].cuando, DateTime(2026, 12, 3, 11, 0));
      expect(o[3].cuando, DateTime(2026, 12, 4, 8));
    });

    test(
      'En 2 minutos queda siempre en el futuro, aunque sea el minuto final',
      () {
        final tarde = DateTime(2026, 12, 3, 10, 0, 59);
        final o = opcionesDeMomento(ahora: tarde);
        final dosMin = o.firstWhere((e) => e.etiqueta == 'En 2 minutos');
        expect(dosMin.cuando.isAfter(tarde), isTrue);
        expect(dosMin.cuando.difference(tarde).inSeconds, 120);
      },
    );

    test('Con una cuota ofrece el mismo momento y avisos antes', () {
      final vence = DateTime(2026, 12, 10, 14, 30);
      final o = opcionesDeMomento(ahora: ahora, vence: vence);
      final por = {for (final e in o) e.etiqueta: e.cuando};
      expect(por['A la hora del préstamo'], vence);
      expect(por['1 hora antes'], DateTime(2026, 12, 10, 13, 30));
      expect(por['3 horas antes'], DateTime(2026, 12, 10, 11, 30));
      expect(por['1 día antes'], DateTime(2026, 12, 9, 14, 30));
      expect(por['2 días antes'], DateTime(2026, 12, 8, 14, 30));
      expect(por['En 5 segundos'], DateTime(2026, 12, 3, 10, 0, 45));
      expect(por['En 2 minutos'], DateTime(2026, 12, 3, 10, 2, 40));
    });

    test('No ofrece momentos que ya pasaron', () {
      final vence = DateTime(2026, 12, 3, 10, 30);
      final o = opcionesDeMomento(ahora: ahora, vence: vence);
      final etiquetas = o.map((e) => e.etiqueta).toList();
      expect(etiquetas, contains('A la hora del préstamo'));
      expect(etiquetas, isNot(contains('1 hora antes')));
      expect(etiquetas, isNot(contains('1 día antes')));
      expect(o.every((e) => e.cuando.isAfter(ahora)), isTrue);
    });

    test('Una cuota ya vencida no ofrece nada antes ni al vencer', () {
      final o = opcionesDeMomento(
        ahora: ahora,
        vence: DateTime(2026, 12, 1, 9),
      );
      expect(o.map((e) => e.etiqueta).toList(), [
        'En 5 segundos',
        'En 2 minutos',
        'En 1 hora',
        'Mañana 8:00',
      ]);
    });
  });

  test('Un recordatorio de 5 segundos conserva los segundos', () {
    expect(
      momentoRecordatorio('03/12/2026', '10:00:45 a. m.'),
      DateTime(2026, 12, 3, 10, 0, 45),
    );
    final avisos = avisosDeRecordatorios([
      Recordatorio(
        id: 'corto',
        titulo: 'Aviso',
        motivo: 'Probar',
        fecha: '03/12/2026',
        hora: '10:00:45 a. m.',
      ),
    ], DateTime(2026, 12, 3, 10, 0, 40));
    expect(avisos.single.cuando, DateTime(2026, 12, 3, 10, 0, 45));
  });
}
