import 'package:crediapp/pdf_compromiso.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('El PDF del compromiso se genera con tildes y sin firma', () async {
    final bytes = await pdfDeCompromiso(
      texto:
          'Compromiso de pago\n\nPréstamo N.º 2\n\nLuis Pérez recibe S/ 500.00.',
    );
    expect(bytes.length, greaterThan(800));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
