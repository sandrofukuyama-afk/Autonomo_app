import 'package:autonomo_app/data/business_use.dart';
import 'package:autonomo_app/data/business_vehicle.dart';
import 'package:autonomo_app/data/tax_calculator_jp.dart';
import 'package:flutter_test/flutter_test.dart';

BusinessVehicle vehicle({
  String kind = 'car',
  int cost = 1200000,
  DateTime? registered,
  DateTime? acquired,
  bool privateBefore = false,
  DateTime? start,
  DateTime? disposed,
  Map<int, double> percents = const {2020: 100},
  int? tax,
}) =>
    BusinessVehicle(
      name: 'x',
      kind: kind,
      cost: cost,
      taxAmount: tax,
      firstRegisteredOn: registered,
      acquiredOn: acquired ?? DateTime(2026, 1, 10),
      privateBefore: privateBefore,
      businessStartOn: start ?? acquired ?? DateTime(2026, 1, 10),
      disposedOn: disposed,
      percents: percents,
    );

void main() {
  test('valor dedutível por status e percentual', () {
    int d(Map<String, dynamic> row) => BusinessUse.deductible(row);
    expect(d({'amount': 80000, 'business_use_percent': 20}), 16000);
    expect(d({'amount': 999, 'business_use_percent': '33.33'}), 332);
    // Despesas antigas, ainda não revisadas, continuam em 100%.
    expect(
        d({'amount': 500, 'business_use_percent': 100, 'deductibility_status': 'review_required'}),
        500);
    expect(d({'amount': 500, 'business_use_percent': null}), 500);
    expect(d({'amount': 500, 'deductibility_status': 'non_deductible'}), 0);
  });

  test('colunas gravadas', () {
    for (final (p, status, mixed) in [
      (0.0, 'non_deductible', false),
      (20.0, 'partially_deductible', true),
      (100.0, 'deductible', false),
    ]) {
      final c = BusinessUse.columns(
          amount: 80001, percent: p, basis: 'area', note: ' ');
      expect([c['deductibility_status'], c['is_mixed_use']], [status, mixed]);
      expect(c['deductible_amount'] + c['non_deductible_amount'], 80001);
      expect(BusinessUse.deductible({'amount': 80001, ...c}),
          c['deductible_amount']);
      expect(c['business_use_percent'] + c['private_use_percent'], 100);
    }
  });

  test('percentual digitado', () {
    expect(BusinessUse.parsePercent('33,333'), 33.33);
    expect(BusinessUse.parsePercent('20%'), 20);
    for (final bad in ['', 'x', '-1', '101']) {
      expect(BusinessUse.parsePercent(bad), isNull);
    }
    expect(BusinessUse.formatPercent(100), '100');
    expect(BusinessUse.formatPercent(33.30), '33.3');
  });

  test('sugestões de casa e carro', () {
    final d = BusinessUseDefaults.fromJson({
      'home_area_work': 10,
      'home_area_total': 50,
      'car_km_work': 600,
      'car_km_total': 900,
      'power_hours_work': 8,
      'power_hours_total': 4,
      'gas_percent': 0,
    });
    expect(d.suggestionFor('rent')!.percent, 20);
    expect(d.suggestionFor('rent')!.note, '面積 10 / 50 m² = 20%');
    expect(d.suggestionFor('vehicle')!.percent, 66.66);
    expect(d.suggestionFor('electricity'), isNull); // trabalho > total
    expect(d.suggestionFor('water'), isNull);
    expect(d.suggestionFor('gas')!.percent, 0);
    expect(d.suggestionFor('food'), isNull);
  });

  test('vida útil de novos e usados', () {
    int life(String kind, DateTime? reg) =>
        vehicle(kind: kind, registered: reg, acquired: DateTime(2026, 4, 1))
            .usefulLife;
    expect(life('car', null), 6);
    expect(life('kei', null), 4);
    expect(life('car', DateTime(2024, 4, 1)), 4); // 4 + 0,4
    expect(life('car', DateTime(2022, 6, 1)), 2); // 3 anos e 10 meses
    expect(life('car', DateTime(2010, 4, 1)), 2); // toda vencida
    expect(life('kei', DateTime(2025, 4, 1)), 3); // 3 + 0,2
  });

  test('depreciação linear até ¥1', () {
    final v = vehicle(cost: 3000000, acquired: DateTime(2026, 10, 5));
    // 3.000.000 × 0,167 × 3/12
    expect(v.depreciation(2026), 125250);
    expect(v.depreciation(2027), 501000);
    expect(v.depreciation(2025), 0);
    final all = [for (var y = 2026; y <= 2040; y++) v.depreciation(y)];
    expect(all.reduce((a, b) => a + b), 2999999);
    expect(v.depreciation(2040), 0);
  });

  test('uso particular antes do trabalho', () {
    // Carro novo, 3 anos e 7 meses particular → 4 anos, 9 anos a 0,111.
    final v = vehicle(
      cost: 2000000,
      acquired: DateTime(2022, 6, 1),
      privateBefore: true,
      start: DateTime(2026, 1, 1),
    );
    expect(v.openingBalance, 2000000 - 799200);
    expect(v.depreciation(2026), 334000);
    expect(v.depreciation(2029), 1200800 - 334000 * 3 - 1);
    // Desvalorização limitada a 95%.
    final old = vehicle(
      kind: 'kei',
      cost: 1000000,
      acquired: DateTime(2010, 1, 1),
      privateBefore: true,
      start: DateTime(2026, 1, 1),
    );
    expect(old.openingBalance, 50000);
    expect(old.depreciation(2026), 49999);
  });

  test('percentual por ano, venda e meses', () {
    final v = vehicle(
      percents: {2026: 60, 2028: 50},
      disposed: DateTime(2028, 6, 20),
    );
    expect([for (final y in [2025, 2026, 2027, 2028]) v.percentFor(y)],
        [60, 60, 60, 50]);
    expect(v.deductible(2026), 120240); // 200.400 × 60%
    expect(v.depreciation(2028), 100200);
    expect(v.deductible(2028), 50100);
    expect(v.depreciation(2029), 0);
    var months = 0;
    for (var m = 1; m <= 12; m++) {
      months += v.deductibleBetween(DateTime(2026, m), DateTime(2026, m));
    }
    expect(months, 120240);
    expect(v.deductibleBetween(DateTime(2026, 1), DateTime(2028, 12)),
        v.deductible(2026) + v.deductible(2027) + v.deductible(2028));
    expect(v.deductibleBetween(DateTime(2029, 1), DateTime(2029, 12)), 0);
  });

  test('ida e volta do banco', () {
    final v = vehicle(percents: {2026: 60}, tax: 109090);
    final back = BusinessVehicle.fromRow({'id': 'a', ...v.toRow()});
    expect(back.toRow(), v.toRow());
  });

  test('消費税 credita só a parte profissional', () {
    final r = TaxCalculatorJP.estimateConsumptionTax(
      year: 2027,
      entries: const [],
      expenses: [
        {
          'expense_date': '2027-05-01',
          'amount': 11000,
          'tax_amount': 1000,
          'business_use_percent': 60,
          'qualified_invoice_flag': true,
        },
        vehicle(
          acquired: DateTime(2027, 5, 1),
          percents: {2027: 50},
          tax: 100000,
        ).purchaseForConsumptionTax!,
      ],
      invoiceRegistered: true,
      useTwoTenths: false,
      useThreeTenths: false,
    );
    expect(r.creditableTax, 600 + 35000); // sem fatura: 70% em 2027
    expect(
      vehicle(privateBefore: true, tax: 100).purchaseForConsumptionTax,
      isNull,
    );
  });
}
