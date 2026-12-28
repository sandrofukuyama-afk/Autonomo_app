import 'package:autonomo_app/data/tax_form_value.dart';
import 'package:autonomo_app/l10n/app_localizations.dart';
import 'package:autonomo_app/widgets/tax_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TaxFormValue? resolve(
  String amount,
  String rate,
  String type, [
  Map<String, dynamic>? existing,
]) =>
    TaxFormValue.resolve(
      amountText: amount,
      rateText: rate,
      inclusionType: type,
      existing: existing,
    );

void main() {
  test('imposto incluso e externo', () {
    void check(String a, String r, String type, int net, int tax, int total) {
      final v = resolve(a, r, type)!;
      expect([v.netAmount, v.taxAmount, v.amount], [net, tax, total]);
    }

    check('10000', '10', 'inclusive', 9091, 909, 10000);
    check('10000', '10', 'external', 10000, 1000, 11000);
    check('1080', '8', 'inclusive', 1000, 80, 1080);
    check('1010', '1', 'inclusive', 1000, 10, 1010);
    check('5000', '0', 'external', 5000, 0, 5000);
    check('199', '10', 'external', 199, 19, 218);
    check('10.000', '10', 'external', 10000, 1000, 11000);
    check('1,234,567', '10', 'external', 1234567, 123456, 1358023);
  });

  test('entradas inválidas e sem taxa', () {
    expect(resolve('', '10', 'inclusive'), isNull);
    expect(resolve('0', '10', 'inclusive'), isNull);
    expect(resolve('-5', '10', 'inclusive'), isNull);
    expect(resolve('100', 'abc', 'inclusive'), isNull);
    expect(resolve('100', '-1', 'inclusive'), isNull);
    final v = resolve('100', '', 'external')!;
    expect([v.amount, v.taxAmount, v.taxRate, v.inclusionType],
        [100, null, null, 'unknown']);
    expect(v.dbTaxType, isNull);
  });

  test('editar e salvar de novo não muda o valor', () {
    for (final type in ['inclusive', 'external']) {
      for (final rate in ['0', '1', '8', '10']) {
        for (var amount = 1; amount < 3000; amount += 7) {
          final a = resolve('$amount', rate, type)!;
          final row = <String, dynamic>{
            'amount': a.amount,
            'tax_amount': a.taxAmount,
            'tax_rate': a.taxRate,
            'tax_inclusion_type': a.inclusionType,
          };
          final b = resolve(
            TaxFormValue.editableAmount(row),
            TaxFormValue.editableRate(row),
            TaxFormValue.editableInclusionType(row),
            row,
          )!;
          expect([b.amount, b.taxAmount], [a.amount, a.taxAmount]);
        }
      }
    }
  });

  test('receita criada por recibo mantém o imposto gravado', () {
    final row = <String, dynamic>{
      'amount': 10000,
      'tax_amount': 1000,
      'tax_rate': null,
      'tax_inclusion_type': 'unknown',
    };
    expect(TaxFormValue.editableAmount(row), '10000');
    expect(TaxFormValue.editableInclusionType(row), 'external');
    final v = resolve('10000', '', 'external', row)!;
    expect([v.amount, v.taxAmount, v.taxRate], [10000, 1000, null]);
  });

  testWidgets('resumo acompanha taxa e tipo, em tela de celular',
      (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final amount = TextEditingController(text: '10000');
    final rate = TextEditingController();
    var type = TaxFormValue.inclusive;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: const [AppLocalizations.delegate],
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) => TaxFields(
            amountController: amount,
            rateController: rate,
            inclusionType: type,
            onInclusionTypeChanged: (v) => setState(() => type = v),
            date: DateTime(2026, 12, 29),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('¥909'), findsNothing);
    expect(find.text('1%'), findsNothing);
    await tester.tap(find.text('10%'));
    await tester.pump();
    for (final t in ['¥9,091', '¥909', '¥10,000']) {
      expect(find.text(t), findsOneWidget);
    }
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('税抜').last);
    await tester.pumpAndSettle();
    expect(find.text('¥1,000'), findsOneWidget);
    expect(find.text('¥11,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
