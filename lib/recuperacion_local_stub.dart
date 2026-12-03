/// En la web el propio navegador atiende http://localhost:3000.
bool get recuperacionEnElTelefono => false;

bool get receptorRecuperacionListo => false;

String? motivoFalloRecuperacion;

Future<bool> iniciarReceptorRecuperacion({bool esperarCorreo = false}) async =>
    false;

Future<void> soltarRecuperacion() async {}
