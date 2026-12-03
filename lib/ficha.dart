/// Datos del prestamista guardados en el servidor (tabla `prestamistas`).
class FichaServidor {
  const FichaServidor({
    required this.nombre,
    required this.telefono,
    required this.editadoPorAdmin,
  });

  final String nombre;
  final String telefono;

  /// El administrador cambió estos datos y esta cuenta todavía no los copió.
  final bool editadoPorAdmin;
}

/// Lee la respuesta de `mi_ficha()` (una lista con una fila, o la fila sola).
FichaServidor? leerFicha(Object? respuesta) {
  final fila = respuesta is List
      ? (respuesta.isEmpty ? null : respuesta.first)
      : respuesta;
  if (fila is! Map) return null;
  return FichaServidor(
    nombre: (fila['nombre'] ?? '').toString().trim(),
    telefono: (fila['telefono'] ?? '').toString().trim(),
    editadoPorAdmin: fila['editado_por_admin'] == true,
  );
}

/// Si el administrador cambió los datos de la cuenta, devuelve los que debe
/// copiar el teléfono (nombre y teléfono). Si no hay nada que copiar, null.
({String nombre, String telefono})? datosParaCopiar(FichaServidor? ficha) {
  if (ficha == null || !ficha.editadoPorAdmin || ficha.nombre.isEmpty) {
    return null;
  }
  return (nombre: ficha.nombre, telefono: ficha.telefono);
}
