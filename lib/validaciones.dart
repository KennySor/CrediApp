import 'cronograma_preview.dart';
import 'data.dart';

double? numeroDeTexto(String texto) {
  final limpio = texto.trim().replaceAll(',', '.');
  if (limpio.isEmpty) return null;
  final valor = double.tryParse(limpio);
  if (valor == null || !valor.isFinite) return null;
  return valor;
}

/// Monto de un préstamo nuevo. Devuelve null si está bien.
String? errorMontoPrestamo(String texto, double maximo) {
  if (texto.trim().isEmpty) return 'Escribe cuánto vas a prestar';
  final valor = numeroDeTexto(texto);
  if (valor == null) return 'Escribe solo números, por ejemplo 1000';
  if (valor < 1) return 'El monto mínimo es S/ 1';
  if (valor > maximo + 0.001) return 'El máximo por préstamo es ${soles(maximo)}';
  return null;
}

/// Interés del plazo completo, no por semana.
String? errorTasa(String texto, double maximo) {
  if (texto.trim().isEmpty) return 'Escribe el interés. Si no cobras, pon 0';
  final valor = numeroDeTexto(texto);
  if (valor == null) return 'Escribe solo números, por ejemplo 20';
  if (valor < 0) return 'El interés no puede ser negativo';
  if (valor > maximo + 0.001) return 'El máximo permitido es ${soles(maximo)} %';
  return null;
}

int maximoDeCuotas(String frecuencia, int topeAdministrador) {
  final porFrecuencia = topeCuotas(frecuencia);
  if (topeAdministrador < 1) return porFrecuencia;
  return topeAdministrador < porFrecuencia ? topeAdministrador : porFrecuencia;
}

String? errorCuotas(String texto, String frecuencia, int topeAdministrador) {
  if (texto.trim().isEmpty) return 'Escribe cuántas cuotas serán';
  final valor = int.tryParse(texto.trim());
  if (valor == null) return 'Escribe un número entero';
  final tope = maximoDeCuotas(frecuencia, topeAdministrador);
  if (valor < 1) return 'Mínimo 1 cuota';
  if (valor > tope) return '${frecuencia.toLowerCase()}: hasta $tope cuotas';
  return null;
}

String textoAyudaCuotas(String frecuencia, int topeAdministrador) {
  final tope = maximoDeCuotas(frecuencia, topeAdministrador);
  final unidad = frecuencia == 'Mensual'
      ? 'meses'
      : frecuencia == 'Quincenal'
          ? 'quincenas'
          : frecuencia == 'Diaria'
              ? 'días'
              : 'semanas';
  return 'Cuántos pagos serán. Hasta $tope ($unidad).';
}

/// Lo que el cliente entrega en esa cuota, con el recargo ya sumado.
String? errorMontoPago(String texto, double saldoMasRecargo) {
  if (texto.trim().isEmpty) return 'Escribe cuánto recibiste';
  final valor = numeroDeTexto(texto);
  if (valor == null) return 'Escribe solo números, por ejemplo 150.50';
  if (valor <= 0) return 'El monto debe ser mayor que cero';
  if (valor > saldoMasRecargo + 0.001) {
    return 'Supera lo que falta (${soles(saldoMasRecargo)})';
  }
  return null;
}

String? errorRecargo(String texto) {
  if (texto.trim().isEmpty) return null;
  final valor = numeroDeTexto(texto);
  if (valor == null) return 'Escribe solo números, o deja 0';
  if (valor < 0) return 'El recargo no puede ser negativo';
  if (valor > 1000) return 'El máximo es S/ 1,000';
  return null;
}

/// Celular de Perú: 9 dígitos y empieza con 9.
String? errorCelular(String? texto, {bool obligatorio = true}) {
  final limpio = (texto ?? '').trim();
  if (limpio.isEmpty) {
    return obligatorio ? 'Escribe el celular' : null;
  }
  if (!RegExp(r'^\d+$').hasMatch(limpio)) return 'Solo números';
  if (limpio.length != 9) return 'Son 9 dígitos (te faltan ${9 - limpio.length > 0 ? 9 - limpio.length : 0})';
  if (!limpio.startsWith('9')) return 'El celular empieza con 9';
  return null;
}

/// «08:00 a. m.», igual en cualquier teléfono.
String horaEnTexto(int hora, int minuto) {
  final pm = hora >= 12;
  var h = hora % 12;
  if (h == 0) h = 12;
  return '${h.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')} ${pm ? 'p. m.' : 'a. m.'}';
}

/// El aviso tiene que quedar en el futuro.
String? errorMomentoAviso(DateTime? momento, DateTime ahora) {
  if (momento == null) return 'Elige la fecha y la hora';
  if (!momento.isAfter(ahora)) {
    return 'Esa hora ya pasó. Elige una más tarde.';
  }
  return null;
}

/// La dirección del cliente es obligatoria.
String? errorDireccion(String? texto) {
  final limpio = (texto ?? '').trim();
  if (limpio.isEmpty) return 'Escribe la dirección del cliente';
  if (limpio.length < 5) return 'Escribe una dirección más completa (calle y número)';
  return null;
}
