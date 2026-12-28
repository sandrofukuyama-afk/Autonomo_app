import 'dart:convert';

import 'package:autonomo_app/l10n/app_localizations.dart';
import 'package:autonomo_app/pages/business_use_page.dart';
import 'package:autonomo_app/pages/expenses_page.dart';
import 'package:autonomo_app/pages/reports_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final writes = <(String, String, dynamic)>[];
final year = DateTime.now().year;
final tables = <String, List<Map<String, dynamic>>>{};

Future<http.Response> server(http.Request request) async {
  final table = request.url.pathSegments.last;
  final single =
      (request.headers['Accept'] ?? '').contains('vnd.pgrst.object');
  dynamic body = tables[table] ?? [];
  if (request.method != 'GET') {
    final sent = request.body.isEmpty ? null : jsonDecode(request.body);
    writes.add((request.method, table, sent));
    body = [
      {'id': 'novo'},
    ];
  }
  if (single) body = (body as List).isEmpty ? null : body.first;
  return http.Response(jsonEncode(body), 200,
      headers: {'content-type': 'application/json; charset=utf-8'},
      request: request);
}

String fakeToken() {
  String part(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 36000;
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${part({'sub': 'u1', 'exp': exp, 'role': 'authenticated'})}.x';
}

Widget app(Widget home, [String lang = 'pt']) => MaterialApp(
      locale: Locale(lang),
      supportedLocales: const [
        Locale('pt'),
        Locale('en'),
        Locale('ja'),
        Locale('es'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    );

/// Espera as respostas do servidor simulado.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder field(String label) => find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://127.0.0.1:9',
      anonKey: 'x',
      httpClient: MockClient(server),
      authOptions: const FlutterAuthClientOptions(
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
    await Supabase.instance.client.auth.recoverSession(jsonEncode({
      'access_token': fakeToken(),
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 36000,
      'user': {
        'id': 'u1',
        'aud': 'authenticated',
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }));
  });

  setUp(() {
    writes.clear();
    tables
      ..clear()
      ..addAll({
        'profiles': [
          {'id': 'u1', 'company_id': 'c1', 'role': 'member'},
        ],
        'app_settings': [
          {
            'company_id': 'c1',
            'closed_fiscal_months': <String>[],
            'expense_categories': <String>[],
            'consumption_tax_status': 'exempt',
            'business_use': {'home_area_work': 10, 'home_area_total': 50},
          },
        ],
      });
  });

  void phone(WidgetTester tester, {double height = 2600}) {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('aluguel usa o padrão da casa e grava a parte dedutível',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const ExpensesPage()));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.add).first);
    await settle(tester);
    await tester.enterText(field('Descrição'), 'Aluguel dezembro');
    await tester.enterText(field('Valor (¥)'), '80000');

    Future<void> category(String label) async {
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await settle(tester);
      await tester.tap(find.text(label).last);
      await settle(tester);
    }

    // Gás não tem padrão: não salva sem o percentual.
    await category('Gás');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(writes, isEmpty);

    await category('Aluguel');
    expect(find.text('¥16,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Salvar'));
    await settle(tester);

    final (method, table, row) = writes.first;
    expect([method, table], ['POST', 'expenses_v2']);
    expect(row['category'], 'rent');
    expect(row['amount'], 80000);
    expect(row['business_use_percent'], 20);
    expect(row['deductible_amount'], 16000);
    expect(row['non_deductible_amount'], 64000);
    expect(row['deductibility_status'], 'partially_deductible');
    expect(row['allocation_basis'], 'area');
    expect(row['allocation_note'], '面積 10 / 50 m² = 20%');
  });

  testWidgets('editar mantém o percentual da despesa', (tester) async {
    phone(tester);
    tables['expenses_v2'] = [
      {
        'id': 'e1',
        'company_id': 'c1',
        'expense_date': '$year-01-05',
        'description': 'Luz',
        'category': 'electricity',
        'amount': 11000,
        'tax_amount': 1000,
        'tax_rate': 10,
        'tax_inclusion_type': 'external',
        'business_use_percent': 40,
        'allocation_note': '8h de 20h',
        'deductibility_status': 'partially_deductible',
        'payment_method': 'cash',
      },
    ];
    await tester.pumpWidget(app(const ExpensesPage()));
    await settle(tester);
    expect(find.text('Dedutível 40%: ¥4,400'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await settle(tester);
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    final (method, table, row) = writes.first;
    expect([method, table], ['PATCH', 'expenses_v2']);
    expect([
      row['amount'],
      row['tax_amount'],
      row['business_use_percent'],
      row['deductible_amount'],
      row['allocation_note'],
    ], [11000, 1000, 40, 4400, '8h de 20h']);
  });

  testWidgets('padrões e veículo são gravados', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const BusinessUsePage()));
    await settle(tester);
    expect(find.text('Aluguel: 20%'), findsOneWidget);
    await tester.enterText(field('Km de trabalho'), '900');
    await tester.enterText(field('Km total no mesmo período'), '600');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(writes, isEmpty);
    await tester.enterText(field('Km total no mesmo período'), '1500');
    await tester.pump();
    expect(find.text('Gasolina e outros gastos: 60%'), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(writes.single.$2, 'app_settings');
    expect(writes.single.$3['business_use'], {
      'home_area_work': 10,
      'home_area_total': 50,
      'car_km_work': 900,
      'car_km_total': 1500,
    });

    writes.clear();
    await tester.tap(find.text('Adicionar veículo'));
    await settle(tester);
    await tester.enterText(field('Nome (ex.: Toyota Aqua)'), 'Aqua');
    await tester.enterText(field('Preço de compra (¥)'), '90000');
    await tester.enterText(field('Uso no trabalho (%)'), '60');
    await tester.tap(find.text('Salvar').last);
    await settle(tester);
    expect(writes, isEmpty);
    await tester.enterText(field('Preço de compra (¥)'), '1,200,000');
    await tester.pump();
    expect(find.text('6 anos'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Salvar').last);
    await settle(tester);
    final (method, table, row) = writes.single;
    expect([method, table], ['POST', 'business_vehicles']);
    expect([row['company_id'], row['cost'], row['kind']],
        ['c1', 1200000, 'car']);
    expect(row['percent_by_year'], {'$year': 60});
  });

  testWidgets('relatório desconta só a parte do trabalho e a depreciação',
      (tester) async {
    phone(tester);
    // Ano passado: já completo.
    final y = year - 1;
    tables['entries_v2'] = [
      {'entry_date': '$y-03-01', 'amount': 3000000, 'category': 'service'},
    ];
    tables['expenses_v2'] = [
      {
        'id': 'e1',
        'expense_date': '$y-03-01',
        'amount': 100000,
        'business_use_percent': 20,
        'deductibility_status': 'partially_deductible',
      },
      {
        'id': 'e2',
        'expense_date': '$y-04-01',
        'amount': 50000,
        'business_use_percent': 100,
        'deductibility_status': 'review_required',
      },
    ];
    tables['business_vehicles'] = [
      {
        'id': 'v1',
        'name': 'Aqua',
        'kind': 'car',
        'cost': 1200000,
        'acquired_on': '$y-01-05',
        'business_start_on': '$y-01-05',
        'percent_by_year': {'$y': 60},
      },
    ];
    await tester.pumpWidget(app(const ReportsPage()));
    await settle(tester);
    await tester.tap(find.text('$year').last);
    await settle(tester);
    await tester.tap(find.text('$y').last);
    await settle(tester);
    expect(find.text('¥150,000'), findsOneWidget); // total
    expect(find.text('¥80,000'), findsOneWidget); // não dedutível
    expect(find.text('¥120,240'), findsOneWidget); // 200.400 × 60%
    expect(find.text('¥2,809,760'), findsOneWidget); // lucro
    expect(tester.takeException(), isNull);
  });

  for (final lang in ['pt', 'en', 'ja', 'es']) {
    testWidgets('telas cabem no celular em $lang', (tester) async {
      phone(tester);
      tables['business_vehicles'] = [
        {
          'id': 'v1',
          'name': 'Toyota Aqua',
          'kind': 'car',
          'cost': 2000000,
          'first_registered_on': '${year - 6}-04-01',
          'acquired_on': '${year - 4}-04-01',
          'private_before': true,
          'business_start_on': '${year - 1}-01-01',
          'disposed_on': '$year-06-01',
          'percent_by_year': {'${year - 1}': 60},
        },
      ];
      await tester.pumpWidget(app(const BusinessUsePage(), lang));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Toyota Aqua'));
      await settle(tester);
      expect(find.byType(VehicleDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
