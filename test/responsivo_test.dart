import 'package:crediapp/admin_screens.dart';
import 'package:crediapp/data.dart';
import 'package:crediapp/screens.dart';
import 'package:crediapp/theme.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abre cada pantalla en distintos tamaños y con la letra agrandada
/// y falla si Flutter reporta un desborde (RenderFlex overflow) o un error.
class _Tamano {
  const _Tamano(this.nombre, this.ancho, this.alto);
  final String nombre;
  final double ancho;
  final double alto;
}

const _tamanos = [
  _Tamano('celular chico 320x568', 320, 568),
  _Tamano('celular 360x640', 360, 640),
  _Tamano('celular 390x844', 390, 844),
  _Tamano('celular grande 430x932', 430, 932),
  _Tamano('tablet vertical 768x1024', 768, 1024),
  _Tamano('tablet horizontal 1280x800', 1280, 800),
  _Tamano('escritorio 1440x900', 1440, 900),
];

final _pantallas = <String, Widget Function()>{
  'Login': () => const LoginPage(),
  'Registro': () => const RegistroPage(),
  'Recuperar clave': () => const RecuperarPage(),
  'Inicio': () => const ShellPage(inicial: 0),
  'Clientes': () => const ShellPage(inicial: 1),
  'Préstamos': () => const ShellPage(inicial: 2),
  'Cobros': () => const ShellPage(inicial: 3),
  'Cliente nuevo': () => const ClienteFormPage(),
  'Préstamo nuevo': () => const NuevoPrestamoPage(),
  'Detalle de préstamo': () =>
      DetallePrestamoPage(prestamo: store.prestamos.first),
  'Cronograma': () => CronogramaPage(prestamo: store.prestamos.first),
  'Registrar pago': () => RegistrarPagoPage(prestamo: store.prestamos.first),
  'Historial de cliente': () =>
      HistorialClientePage(cliente: store.clientes.first),
  'Historial de pagos': () =>
      HistorialPagosPage(prestamo: store.prestamos.first),
  'Resumen': () => const ResumenPage(),
  'Recordatorios': () =>
      Scaffold(appBar: AppBar(), body: const RecordatoriosPage()),
  'Recordatorio nuevo': () => const NuevoRecordatorioPage(),
  'Perfil': () => perfilPantalla(),
  'Avisos': () => abrirAvisosPantalla(),
  'Panel de administrador': () => Scaffold(body: AdminPanelPage(onIr: (_) {})),
};

Future<List<String>> _abrir(
  WidgetTester tester,
  Widget pantalla,
  _Tamano tamano,
  double letra,
) async {
  final errores = <String>[];
  final anterior = FlutterError.onError;
  FlutterError.onError = (detalle) {
    final completo = detalle.toString();
    final sitios = RegExp(r'lib/(\w+\.dart):(\d+)')
        .allMatches(completo)
        .map((m) => '${m.group(1)}:${m.group(2)}')
        .toSet()
        .take(3)
        .join(', ');
    final texto =
        detalle.exceptionAsString().split('\n').first +
        (sitios.isEmpty ? '' : ' [$sitios]');
    if (!errores.contains(texto)) errores.add(texto);
  };
  try {
    tester.view.physicalSize = Size(tamano.ancho, tamano.alto);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: crediTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(letra)),
          child: child!,
        ),
        home: pantalla,
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    // Lo que falle de forma asíncrona (red, plugins) no es un tema de diseño.
    tester.takeException();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
    tester.takeException();
  } catch (e) {
    errores.add(e.toString().split('\n').first);
  } finally {
    FlutterError.onError = anterior;
  }
  return errores
      .where((e) => e.contains('overflow') || e.contains('OVERFLOW'))
      .toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // En las pruebas todo el texto sale con una fuente de cuadrados (Ahem),
    // mucho más ancha que la real. Se carga la misma Inter que usa la app.
    final inter = FontLoader('Inter');
    for (final f in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      final bytes = File('assets/fonts/Inter-$f.ttf').readAsBytesSync();
      inter.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await inter.load();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://ijlqgyvjqnrdinolekil.supabase.co',
      publishableKey: 'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG',
    );
  });

  tearDown(() {
    final vista =
        TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    vista.resetPhysicalSize();
    vista.resetDevicePixelRatio();
  });

  for (final letra in [1.0, 1.3]) {
    testWidgets('Sin desbordes con letra x$letra', (tester) async {
      final fallos = <String>[];
      for (final entrada in _pantallas.entries) {
        for (final tamano in _tamanos) {
          late Widget pantalla;
          try {
            pantalla = entrada.value();
          } catch (e) {
            fallos.add('${entrada.key}: no se pudo armar ($e)');
            break;
          }
          final errores = await _abrir(tester, pantalla, tamano, letra);
          for (final e in errores) {
            fallos.add('${entrada.key} @ ${tamano.nombre}: $e');
          }
        }
      }
      expect(fallos, isEmpty, reason: '\n${fallos.join('\n')}');
    });
  }
}
