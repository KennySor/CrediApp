/// Letras que se van a cobrar, con la misma cuenta que al guardar el préstamo.
/// El interés es del plazo completo: total = monto × (1 + tasa / 100).
class LetraPrevista {
  const LetraPrevista({
    required this.numero,
    required this.fecha,
    required this.monto,
  });

  final int numero;
  final DateTime fecha;
  final double monto;
}

int topeCuotas(String frecuencia) {
  if (frecuencia == 'Diaria') return 60;
  if (frecuencia == 'Quincenal') return 24;
  if (frecuencia == 'Mensual') return 12;
  return 52;
}

DateTime sumarMeses(DateTime fecha, int meses) {
  final mes = fecha.month + meses;
  final anio = fecha.year + ((mes - 1) ~/ 12);
  final mesFinal = ((mes - 1) % 12) + 1;
  final ultimoDia = DateTime(anio, mesFinal + 1, 0).day;
  final dia = fecha.day > ultimoDia ? ultimoDia : fecha.day;
  return DateTime(anio, mesFinal, dia, fecha.hour, fecha.minute);
}

List<LetraPrevista> letrasDelPrestamo({
  required double monto,
  required double tasa,
  required int cuotas,
  required String frecuencia,
  required DateTime emision,
}) {
  if (!monto.isFinite || monto <= 0) return const [];
  if (!tasa.isFinite || tasa < 0) return const [];
  if (cuotas < 1 || cuotas > topeCuotas(frecuencia)) return const [];
  final cuota = double.parse(
    ((monto * (1 + tasa / 100)) / cuotas).toStringAsFixed(2),
  );
  final inicio = DateTime(
    emision.year,
    emision.month,
    emision.day,
    emision.hour,
    emision.minute,
  );
  return List.generate(cuotas, (i) {
    final DateTime fecha;
    if (frecuencia == 'Diaria') {
      fecha = inicio.add(Duration(days: i + 1));
    } else if (frecuencia == 'Quincenal') {
      fecha = inicio.add(Duration(days: 14 * (i + 1)));
    } else if (frecuencia == 'Mensual') {
      fecha = sumarMeses(inicio, i + 1);
    } else {
      fecha = inicio.add(Duration(days: 7 * (i + 1)));
    }
    return LetraPrevista(numero: i + 1, fecha: fecha, monto: cuota);
  });
}

double totalADevolver(List<LetraPrevista> letras) {
  final suma = letras.fold<double>(0, (total, letra) => total + letra.monto);
  return double.parse(suma.toStringAsFixed(2));
}

String fechaLetra(DateTime fecha) {
  const dias = [
    '',
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];
  const meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'set',
    'oct',
    'nov',
    'dic',
  ];
  final dia = fecha.day.toString().padLeft(2, '0');
  final texto =
      '${dias[fecha.weekday]}, $dia ${meses[fecha.month - 1]}. ${fecha.year}';
  if (fecha.hour == 0 && fecha.minute == 0) return texto;
  final hora = fecha.hour.toString().padLeft(2, '0');
  final minuto = fecha.minute.toString().padLeft(2, '0');
  return '$texto, $hora:$minuto';
}

String avisoPrimeraCuota(String frecuencia) {
  if (frecuencia == 'Diaria')
    return 'La primera cuota vence 1 día después, a la misma hora.';
  if (frecuencia == 'Quincenal')
    return 'La primera cuota vence 14 días después, a la misma hora.';
  if (frecuencia == 'Mensual')
    return 'La primera cuota vence un mes después, a la misma hora.';
  return 'La primera cuota vence 7 días después, a la misma hora.';
}
