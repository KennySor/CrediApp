import 'data.dart';
import 'recargo.dart';

/// Número listo para WhatsApp (51 + 9 dígitos). Null si el celular no sirve.
String? telefonoParaWhatsapp(String texto) {
  final digitos = texto.replaceAll(RegExp(r'\D'), '');
  if (RegExp(r'^9\d{8}$').hasMatch(digitos)) return '51$digitos';
  if (RegExp(r'^519\d{8}$').hasMatch(digitos)) return digitos;
  return null;
}

String primerNombre(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (partes.isEmpty) return '';
  final p = partes.first;
  return p[0].toUpperCase() + p.substring(1).toLowerCase();
}

String _dosDecimales(double v) => 'S/ ${v.toStringAsFixed(2)}';

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

/// Mensaje para recordar una cuota. El prestamista puede corregirlo antes de enviar.
String mensajeRecordatorio({
  required String cliente,
  required String prestamista,
  required String codigo,
  required int cuotaNumero,
  required DateTime vence,
  required double saldo,
  required DateTime ahora,
}) {
  final saludo = primerNombre(cliente).isEmpty
      ? 'Hola'
      : 'Hola ${primerNombre(cliente)}';
  final firma = primerNombre(prestamista).isEmpty
      ? 'te escribo por tu préstamo.'
      : 'te escribe ${primerNombre(prestamista)}.';
  final dif = _dia(vence).difference(_dia(ahora)).inDays;
  final fecha = fechaTexto(vence);
  final cuota = 'la cuota $cuotaNumero del préstamo #$codigo';
  final monto = _dosDecimales(saldo);

  if (dif < 0) {
    final recargo = recargoSugerido(vence, ahora);
    final extra = recargo > 0
        ? ' Por los días de atraso se suma un recargo de ${_dosDecimales(recargo)}, en total ${_dosDecimales(saldo + recargo)}.'
        : '';
    return '$saludo, $firma Te recuerdo que $cuota venció el $fecha y quedan $monto pendientes.$extra '
        '¿Me confirmas cuándo puedes pagarla? Gracias.';
  }
  if (dif == 0) {
    return '$saludo, $firma Te recuerdo que $cuota vence hoy ($fecha) por $monto. '
        '¿Coordinamos el pago? Gracias.';
  }
  final cuando = dif == 1 ? 'mañana ($fecha)' : 'el $fecha';
  return '$saludo, $firma Te recuerdo con tiempo que $cuota vence $cuando por $monto. '
      'Cualquier consulta me avisas. Gracias.';
}

/// Recibo corto para mandar al cliente después de cobrar.
String mensajeRecibo({
  required String cliente,
  required String prestamista,
  required String codigo,
  int? cuotaNumero,
  required double monto,
  required String fecha,
  double? saldoPrestamo,
}) {
  final saludo = primerNombre(cliente).isEmpty
      ? 'Hola'
      : 'Hola ${primerNombre(cliente)}';
  final firma = primerNombre(prestamista).isEmpty
      ? ''
      : ' Te saluda ${primerNombre(prestamista)}.';
  final cuota = cuotaNumero == null || cuotaNumero < 1
      ? 'del préstamo #$codigo'
      : 'de la cuota $cuotaNumero del préstamo #$codigo';
  final base =
      '$saludo, recibí tu pago de ${_dosDecimales(monto)} $cuota el $fecha.';
  String cierre;
  if (saldoPrestamo == null) {
    cierre = ' Gracias por tu pago.';
  } else if (saldoPrestamo <= 0.001) {
    cierre = ' Con este pago tu préstamo queda cancelado. ¡Gracias!';
  } else {
    cierre =
        ' Te queda un saldo de ${_dosDecimales(saldoPrestamo)} en este préstamo. Gracias por tu pago.';
  }
  return '$base$cierre$firma';
}

/// Texto simple para llevar los cobros a Excel. Usa ; y BOM para que Excel en español lo abra bien.
String csvCobros(List<Pago> pagos) {
  String celda(String t) => '"${t.replaceAll('"', '""')}"';
  final filas = <String>[
    'Fecha;Cliente;Detalle;Monto (S/)',
    ...pagos.map(
      (p) => [
        celda(p.fecha),
        celda(p.clienteNombre),
        celda(p.detalle),
        p.monto.toStringAsFixed(2).replaceAll('.', ','),
      ].join(';'),
    ),
  ];
  return '\uFEFF${filas.join('\r\n')}\r\n';
}

/// Total cobrado en cada uno de los últimos [meses] meses, del más antiguo al actual.
List<({DateTime mes, double total})> cobradoPorMes(
  List<Pago> pagos,
  DateTime ahora, {
  int meses = 6,
}) {
  final salida = <({DateTime mes, double total})>[];
  for (var i = meses - 1; i >= 0; i--) {
    final mes = DateTime(ahora.year, ahora.month - i, 1);
    var total = 0.0;
    for (final p in pagos) {
      final d = parseFecha(p.fecha);
      if (d != null && d.year == mes.year && d.month == mes.month)
        total += p.monto;
    }
    salida.add((mes: mes, total: double.parse(total.toStringAsFixed(2))));
  }
  return salida;
}

/// Resumen de la cartera para Excel: indicadores y cobrado por mes.
String csvResumen({
  required List<(String, double)> indicadores,
  required List<({DateTime mes, double total})> meses,
}) {
  String num(double v) => v.toStringAsFixed(2).replaceAll('.', ',');
  final filas = <String>[
    'Indicador;Valor (S/)',
    ...indicadores.map((i) => '"${i.$1.replaceAll('"', '""')}";${num(i.$2)}'),
    '',
    'Mes;Cobrado (S/)',
    ...meses.map(
      (m) =>
          '${m.mes.month.toString().padLeft(2, '0')}/${m.mes.year};${num(m.total)}',
    ),
  ];
  return '\uFEFF${filas.join('\r\n')}\r\n';
}
