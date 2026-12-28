import 'package:autonomo_app/data/tax_calculator_jp.dart';
import 'package:flutter_test/flutter_test.dart';

int blue(int year,
        {bool d = true, bool e = false, bool q = false, num rev = 0}) =>
    TaxCalculatorJP.blueReturnDeductionFor(
      year: year,
      doubleEntry: d,
      eTax: e,
      qualityElectronicBooks: q,
      revenueTwoYearsBefore: rev,
    );

ConsumptionTaxEstimateJP consumption(
  int year, {
  List<Map<String, dynamic>> entries = const [],
  List<Map<String, dynamic>> expenses = const [],
  bool two = false,
  bool three = false,
  bool registered = true,
  num rev = 0,
}) =>
    TaxCalculatorJP.estimateConsumptionTax(
      year: year,
      entries: entries,
      expenses: expenses,
      invoiceRegistered: registered,
      useTwoTenths: two,
      useThreeTenths: three,
      revenueTwoYearsBefore: rev,
    );

void main() {
  test('基礎控除 segue a tabela No.1199 da Receita', () {
    const b = TaxCalculatorJP.basicDeductionFor;
    expect([b(2025, 1320000), b(2025, 1320001), b(2025, 4890000)],
        [950000, 880000, 680000]);
    for (final y in [2026, 2027]) {
      expect([b(y, 4890000), b(y, 4890001), b(y, 6550001), b(y, 23500001)],
          [1040000, 670000, 620000, 480000]);
    }
    expect([b(2028, 1320000), b(2028, 1320001)], [990000, 620000]);
    expect([b(2026, 24000001), b(2026, 24500001), b(2026, 25000001)],
        [320000, 160000, 0]);
  });

  test('青色申告特別控除 até 2026 e a partir de 2027', () {
    expect([blue(2026, d: false), blue(2026), blue(2026, e: true), blue(2026, q: true)],
        [100000, 550000, 650000, 650000]);
    expect([blue(2027), blue(2027, e: true), blue(2027, e: true, q: true), blue(2027, q: true)],
        [100000, 650000, 750000, 100000]);
    expect([blue(2027, d: false, rev: 10000000), blue(2027, d: false, rev: 10000001)],
        [100000, 0]);
  });

  test('estimativa anual', () {
    final r = TaxCalculatorJP.estimateAnnual(
        year: 2027, profit: 5000000, blueReturnLimit: 650000);
    // 5.000.000 - 650.000 - 1.040.000 = 3.310.000
    expect(r.taxableIncome, 3310000);
    // (3.310.000 x 20% - 427.500) x 1,021
    expect(r.nationalTax, 239424);
    expect(r.residentTax, 392000);

    final loss = TaxCalculatorJP.estimateAnnual(
        year: 2027, profit: -100, blueReturnLimit: 650000);
    expect([loss.totalTax, loss.blueReturnDeduction], [0, 0]);
  });

  test('alimentos a 1% só de 01/04/2027 a 31/03/2029', () {
    const f = TaxCalculatorJP.isFoodRateCutActive;
    expect([
      f(DateTime(2027, 3, 31)),
      f(DateTime(2027, 4, 1)),
      f(DateTime(2029, 3, 31, 23, 59)),
      f(DateTime(2029, 4, 1)),
    ], [false, true, true, false]);
  });

  test('datas do crédito sem fatura qualificada e dos bens de baixo valor', () {
    const c = TaxCalculatorJP.transitionalCreditRate;
    expect([
      c(DateTime(2026, 9, 30)),
      c(DateTime(2026, 10, 1)),
      c(DateTime(2028, 10, 1)),
      c(DateTime(2030, 10, 1)),
      c(DateTime(2031, 10, 1)),
    ], [0.8, 0.7, 0.5, 0.3, 0]);
    int a(DateTime d, bool b) =>
        TaxCalculatorJP.smallAssetLimit(d, blueReturn: b);
    expect([
      a(DateTime(2026, 3, 31), true),
      a(DateTime(2026, 4, 1), true),
      a(DateTime(2029, 4, 1), true),
      a(DateTime(2026, 4, 1), false),
    ], [300000, 400000, 100000, 100000]);
  });

  test('3割特例: exemplo da Receita, com alimentos fora da base', () {
    final entries = [
      {'entry_date': '2027-05-01', 'amount': 20200000, 'tax_rate': null, 'tax_amount': 200000},
      {'entry_date': '2027-05-01', 'amount': 3300000, 'tax_rate': 10, 'tax_amount': 300000},
      {'entry_date': '2027-05-01', 'amount': 1000, 'tax_amount': 0},
    ];
    final r = consumption(2027, entries: entries, three: true);
    expect(r.method, ConsumptionTaxMethodJP.threeTenths);
    expect([r.payable, r.entriesWithoutTax], [90000, 1]);

    // Fora do prazo, sem registro ou com vendas altas: método geral.
    for (final other in [
      consumption(2029, entries: entries, three: true),
      consumption(2027, entries: entries, two: true),
      consumption(2027, entries: entries, three: true, registered: false),
      consumption(2027, entries: entries, three: true, rev: 10000001),
    ]) {
      expect(other.method, ConsumptionTaxMethodJP.general);
    }
  });

  test('método geral: crédito parcial, compra pequena e restituição', () {
    final r = consumption(2027, entries: [
      {'entry_date': '2027-05-01', 'amount': 1010, 'tax_rate': 1, 'tax_amount': 10},
    ], expenses: [
      {'expense_date': '2027-05-01', 'amount': 11000, 'tax_amount': 1000, 'qualified_invoice_flag': false},
      {'expense_date': '2027-05-01', 'amount': 11000, 'tax_amount': 1000, 'qualified_invoice_flag': true},
      {'expense_date': '2027-05-01', 'amount': 1100, 'tax_amount': 100, 'qualified_invoice_flag': false},
    ]);
    expect(r.creditableTax, 1800);
    expect(r.payable, -1790);
  });
}
