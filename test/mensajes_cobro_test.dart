import 'package:crediapp/data.dart';
import 'package:crediapp/mensajes_cobro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('El celular se prepara para WhatsApp con el código de Perú', () {
    expect(telefonoParaWhatsapp('987654321'), '51987654321');
    expect(telefonoParaWhatsapp('987 654 321'), '51987654321');
    expect(telefonoParaWhatsapp('+51 987 654 321'), '51987654321');
    expect(telefonoParaWhatsapp('51987654321'), '51987654321');
    expect(telefonoParaWhatsapp('887654321'), isNull);
    expect(telefonoParaWhatsapp('9876'), isNull);
    expect(telefonoParaWhatsapp(''), isNull);
  });

  test(
    'El recordatorio cambia según la cuota esté vencida, sea hoy o futura',
    () {
      final ahora = DateTime(2026, 12, 2, 10);
      final vencida = mensajeRecordatorio(
        cliente: 'MARÍA LÓPEZ',
        prestamista: 'valery terrones',
        codigo: '12',
        cuotaNumero: 3,
        vence: DateTime(2026, 11, 20, 8),
        saldo: 150,
        ahora: ahora,
      );
      expect(vencida, startsWith('Hola María'));
      expect(vencida, contains('te escribe Valery'));
      expect(vencida, contains('venció el 20/11/2026'));
      expect(vencida, contains('S/ 150.00'));
      expect(vencida, contains('recargo'));

      final hoy = mensajeRecordatorio(
        cliente: 'María',
        prestamista: 'Valery',
        codigo: '12',
        cuotaNumero: 3,
        vence: DateTime(2026, 12, 2, 18),
        saldo: 150,
        ahora: ahora,
      );
      expect(hoy, contains('vence hoy'));
      expect(hoy, isNot(contains('recargo')));

      final manana = mensajeRecordatorio(
        cliente: 'María',
        prestamista: '',
        codigo: '12',
        cuotaNumero: 3,
        vence: DateTime(2026, 12, 3, 8),
        saldo: 150,
        ahora: ahora,
      );
      expect(manana, contains('mañana (03/12/2026)'));
      expect(manana, contains('te escribo por tu préstamo'));

      final luego = mensajeRecordatorio(
        cliente: 'María',
        prestamista: 'Valery',
        codigo: '12',
        cuotaNumero: 3,
        vence: DateTime(2026, 12, 9, 8),
        saldo: 150.5,
        ahora: ahora,
      );
      expect(luego, contains('vence el 09/12/2026'));
      expect(luego, contains('S/ 150.50'));
    },
  );

  test('El recibo dice el saldo o que el préstamo quedó cancelado', () {
    final conSaldo = mensajeRecibo(
      cliente: 'María López',
      prestamista: 'Valery',
      codigo: '12',
      cuotaNumero: 3,
      monto: 150,
      fecha: '02/12/2026',
      saldoPrestamo: 450,
    );
    expect(conSaldo, contains('recibí tu pago de S/ 150.00'));
    expect(conSaldo, contains('saldo de S/ 450.00'));

    final cancelado = mensajeRecibo(
      cliente: 'María',
      prestamista: 'Valery',
      codigo: '12',
      cuotaNumero: 4,
      monto: 150,
      fecha: '02/12/2026',
      saldoPrestamo: 0,
    );
    expect(cancelado, contains('queda cancelado'));
  });

  test('El archivo para Excel separa con ; y protege las comillas', () {
    final texto = csvCobros([
      Pago(
        clienteNombre: 'Ana "la mejor"',
        detalle: 'Cuota 1',
        fecha: '01/12/2026',
        monto: 100.5,
      ),
    ]);
    expect(texto.startsWith('\uFEFF'), isTrue);
    expect(texto, contains('Fecha;Cliente;Detalle;Monto (S/)'));
    expect(texto, contains('"Ana ""la mejor"""'));
    expect(texto, contains('100,50'));
  });

  test('El cobrado por mes reparte los pagos en los últimos 6 meses', () {
    final pagos = [
      Pago(clienteNombre: 'A', detalle: '', fecha: '05/12/2026', monto: 100),
      Pago(clienteNombre: 'A', detalle: '', fecha: '20/12/2026', monto: 50),
      Pago(clienteNombre: 'A', detalle: '', fecha: '10/11/2026', monto: 70),
      Pago(clienteNombre: 'A', detalle: '', fecha: '10/01/2026', monto: 999),
    ];
    final meses = cobradoPorMes(pagos, DateTime(2026, 12, 2));
    expect(meses.length, 6);
    expect(meses.last.mes.month, 12);
    expect(meses.last.total, 150);
    expect(meses[4].total, 70);
    expect(meses.first.mes.month, 7);
    expect(meses.first.total, 0);
  });

  test('El resumen para Excel trae indicadores y meses', () {
    final texto = csvResumen(
      indicadores: [('Por cobrar', 1200.5), ('En mora', 0)],
      meses: [(mes: DateTime(2026, 12, 1), total: 150)],
    );
    expect(texto, contains('"Por cobrar";1200,50'));
    expect(texto, contains('12/2026;150,00'));
  });
}
