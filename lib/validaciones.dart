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
  if (valor > maximo + 0.001)
    return 'El máximo por préstamo es ${soles(maximo)}';
  return null;
}

/// Interés del plazo completo, no por semana.
String? errorTasa(String texto, double maximo) {
  if (texto.trim().isEmpty) return 'Escribe el interés. Si no cobras, pon 0';
  final valor = numeroDeTexto(texto);
  if (valor == null) return 'Escribe solo números, por ejemplo 20';
  if (valor < 0) return 'El interés no puede ser negativo';
  if (valor > maximo + 0.001)
    return 'El máximo permitido es ${soles(maximo)} %';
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
  if (limpio.length != 9)
    return 'Son 9 dígitos (te faltan ${9 - limpio.length > 0 ? 9 - limpio.length : 0})';
  if (!limpio.startsWith('9')) return 'El celular empieza con 9';
  return null;
}

/// Nombre de una persona: entre 3 y 80 caracteres y con letras.
String? errorNombrePersona(String? texto) {
  final limpio = (texto ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (limpio.isEmpty) return 'Escribe el nombre';
  if (limpio.length < 3) return 'Escribe el nombre completo';
  if (limpio.length > 80) return 'Es demasiado largo (máximo 80)';
  if (!RegExp(r'\p{L}', unicode: true).hasMatch(limpio)) {
    return 'El nombre debe tener letras';
  }
  return null;
}

/// «08:00 a. m.», igual en cualquier teléfono. Los segundos solo si hacen falta.
String horaEnTexto(int hora, int minuto, {int segundo = 0}) {
  final pm = hora >= 12;
  var h = hora % 12;
  if (h == 0) h = 12;
  final seg = segundo <= 0 ? '' : ':${segundo.toString().padLeft(2, '0')}';
  return '${h.toString().padLeft(2, '0')}:${minuto.toString().padLeft(2, '0')}$seg ${pm ? 'p. m.' : 'a. m.'}';
}

/// El aviso tiene que quedar en el futuro.
String? errorMomentoAviso(DateTime? momento, DateTime ahora) {
  if (momento == null) return 'Elige la fecha y la hora';
  if (!momento.isAfter(ahora)) {
    return 'Esa hora ya pasó. Elige una más tarde.';
  }
  return null;
}

/// Un prestamista solo puede borrar clientes sin préstamos (por ejemplo, un
/// registro hecho por error). El administrador puede borrar cualquiera.
bool puedeEliminarCliente({
  required bool tienePrestamos,
  required bool esAdmin,
}) => esAdmin || !tienePrestamos;

/// La dirección del cliente es obligatoria.
String? errorDireccion(String? texto) {
  final limpio = (texto ?? '').trim();
  if (limpio.isEmpty) return 'Escribe la dirección del cliente';
  if (limpio.length < 5)
    return 'Escribe una dirección más completa (calle y número)';
  return null;
}

/// Las reglas de la base de datos responden con el texto "CrediAPP: " y el mensaje.
/// Devuelve ese mensaje para mostrarlo tal cual; null si el error es otro.
String? mensajeReglaServidor(Object error) {
  final texto = error.toString();
  final inicio = texto.indexOf('CrediAPP: ');
  if (inicio < 0) return null;
  var mensaje = texto.substring(inicio + 'CrediAPP: '.length);
  final fin = mensaje.indexOf(', code:');
  if (fin >= 0) mensaje = mensaje.substring(0, fin);
  mensaje = mensaje.replaceAll(RegExp(r'\)+$'), '').trim();
  return mensaje.isEmpty ? null : mensaje;
}
