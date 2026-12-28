import 'package:autonomo_app/pages/admin_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('abre as três abas e mostra o erro sem sessão', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => Supabase.initialize(url: 'http://127.0.0.1:9', anonKey: 'x'));
    await tester.pumpWidget(const MaterialApp(home: AdminPage()));
    await tester.pumpAndSettle();
    expect(find.text('Session expired. Sign in again.'), findsOneWidget);
    for (final tab in ['Accounts', 'History']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.text('Session expired. Sign in again.'), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}
