import 'package:flutter_test/flutter_test.dart';
import 'package:crediapp/main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});

    await Supabase.initialize(
      url: 'https://ijlqgyvjqnrdinolekil.supabase.co',
      publishableKey: 'sb_publishable_7krO34CKxmKQxdYeQwtbxQ_DOnd1xrG',
    );
  });

  testWidgets('La app abre en el login', (WidgetTester tester) async {
    await tester.pumpWidget(const CrediApp());
    await tester.pump();

    expect(find.text('Iniciar sesión'), findsWidgets);
  });
}