/// Dígito (o letra) de verificación del DNI peruano, el que va después del
/// guion. Es una comprobación gratuita y sin internet: detecta números
/// inventados o mal escritos. No prueba que el documento sea auténtico; para
/// eso solo sirve RENIEC, que es de pago y exige convenio.
const _pesos = [3, 2, 7, 6, 5, 4, 3, 2];
const _digitos = ['6', '7', '8', '9', '0', '1', '1', '2', '3', '4', '5'];
const _letras = ['K', 'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];

int? _indice(String dni) {
  if (!RegExp(r'^\d{8}$').hasMatch(dni)) return null;
  var suma = 0;
  for (var i = 0; i < 8; i++) {
    suma += int.parse(dni[i]) * _pesos[i];
  }
  final clave = 11 - (suma % 11);
  return clave == 11 ? 0 : clave;
}

/// Dígito esperado para un DNI de 8 cifras, o null si no tiene ese formato.
String? digitoVerificadorDni(String dni) {
  final i = _indice(dni.trim());
  return i == null ? null : _digitos[i];
}

/// Letra equivalente (DNI emitidos hasta 2007), o null si el DNI no es válido.
String? letraVerificadoraDni(String dni) {
  final i = _indice(dni.trim());
  return i == null ? null : _letras[i];
}

/// Mensaje de error, o null si el dígito (o letra) escrito corresponde al DNI.
String? errorVerificadorDni(String dni, String? ingresado) {
  final texto = (ingresado ?? '').trim().toUpperCase();
  if (texto.isEmpty) {
    return 'Escribe el número o letra que va después del guion en el DNI';
  }
  final i = _indice(dni.trim());
  if (i == null) return null; // el campo del DNI ya marca su propio error
  final correcto = RegExp(r'^\d$').hasMatch(texto)
      ? _digitos[i] == texto
      : _letras[i] == texto;
  return correcto
      ? null
      : 'No coincide con ese DNI. Revisa el número y el dígito del documento.';
}
