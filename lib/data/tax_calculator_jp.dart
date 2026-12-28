import 'business_use.dart';

/// Regras fiscais japonesas para pessoa física autônoma (個人事業主).
/// Funções puras: sem acesso a rede ou banco. Conferidas em 29/12/2026.
///
/// Fontes:
/// - 基礎控除: https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/1199.htm
/// - 青色申告特別控除: https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/2072.htm
///   e https://www.nta.go.jp/taxes/shiraberu/shinkoku/kojin_jigyo/0026007-003_02.pdf
/// - 飲食料品1% (令和8年法律第102号):
///   https://www.nta.go.jp/taxes/shiraberu/zeimokubetsu/shohi/keigenzeiritsu/pdf/0026008-127_leaflet.pdf
/// - 3割特例 e 7・5・3割控除:
///   https://www.nta.go.jp/taxes/shiraberu/zeimokubetsu/shohi/keigenzeiritsu/invoice-review/index.htm
class AnnualTaxEstimateJP {
  final int blueReturnDeduction;
  final int basicDeduction;
  final int taxableIncome;

  /// 所得税 + 復興特別所得税 (e, a partir de 2027, 防衛特別所得税).
  final int nationalTax;
  final int residentTax;

  const AnnualTaxEstimateJP({
    required this.blueReturnDeduction,
    required this.basicDeduction,
    required this.taxableIncome,
    required this.nationalTax,
    required this.residentTax,
  });

  int get totalTax => nationalTax + residentTax;
}

enum ConsumptionTaxMethodJP { general, twoTenths, threeTenths }

class ConsumptionTaxEstimateJP {
  final ConsumptionTaxMethodJP method;

  /// Positivo = a pagar; negativo = possível restituição (só no método geral).
  final int payable;
  final int salesTax;
  final int creditableTax;
  final int entriesWithoutTax;

  const ConsumptionTaxEstimateJP({
    required this.method,
    required this.payable,
    required this.salesTax,
    required this.creditableTax,
    required this.entriesWithoutTax,
  });
}

class TaxCalculatorJP {
  static final DateTime _foodCutStart = DateTime(2027, 4, 1);
  static final DateTime _foodCutEnd = DateTime(2029, 4, 1); // exclusivo

  /// Dedução básica do imposto de renda (基礎控除).
  static int basicDeductionFor(int year, int totalIncome) {
    if (totalIncome > 25000000) return 0;
    if (totalIncome > 24500000) return 160000;
    if (totalIncome > 24000000) return 320000;
    if (year <= 2024) return 480000;

    if (year == 2025) {
      if (totalIncome <= 1320000) return 950000;
      if (totalIncome <= 3360000) return 880000;
      if (totalIncome <= 4890000) return 680000;
      if (totalIncome <= 6550000) return 630000;
      return totalIncome <= 23500000 ? 580000 : 480000;
    }

    if (totalIncome > 23500000) return 480000;

    int bonus = 0;
    if (year <= 2027) {
      if (totalIncome <= 4890000) {
        bonus = 420000;
      } else if (totalIncome <= 6550000) {
        bonus = 50000;
      }
    } else if (totalIncome <= 1320000) {
      bonus = 370000;
    }
    return 620000 + bonus;
  }

  /// Dedução básica do imposto municipal (住民税の基礎控除).
  static int residentBasicDeductionFor(int totalIncome) {
    if (totalIncome > 25000000) return 0;
    if (totalIncome > 24500000) return 150000;
    if (totalIncome > 24000000) return 290000;
    return 430000;
  }

  /// Limite da dedução do Blue Return (青色申告特別控除).
  ///
  /// Até 2026: 65万 (e-Tax ou livros eletrônicos de qualidade), 55万 (papel) ou
  /// 10万 (escrituração simples).
  /// A partir de 2027: 75万 (e-Tax + 優良な電子帳簿/デジタルシームレス保存),
  /// 65万 (e-Tax), 10万 (papel ou simples) e zero na escrituração simples com
  /// receita acima de 1.000万 no ano retrasado.
  static int blueReturnDeductionFor({
    required int year,
    required bool doubleEntry,
    required bool eTax,
    required bool qualityElectronicBooks,
    num revenueTwoYearsBefore = 0,
  }) {
    if (year <= 2026) {
      if (!doubleEntry) return 100000;
      return eTax || qualityElectronicBooks ? 650000 : 550000;
    }
    if (!doubleEntry) return revenueTwoYearsBefore > 10000000 ? 0 : 100000;
    if (!eTax) return 100000;
    return qualityElectronicBooks ? 750000 : 650000;
  }

  /// Estimativa anual a partir do lucro do negócio. Considera apenas a dedução
  /// do Blue Return e a básica; não inclui outras deduções pessoais.
  static AnnualTaxEstimateJP estimateAnnual({
    required int year,
    required num profit,
    int blueReturnLimit = 0,
  }) {
    final int positiveProfit = profit > 0 ? profit.round() : 0;
    // A dedução não pode passar do próprio lucro.
    final int blue =
        blueReturnLimit < positiveProfit ? blueReturnLimit : positiveProfit;
    final int income = positiveProfit - blue;

    final int basic = basicDeductionFor(year, income);
    final int taxable = _taxableBase(income - basic);
    final int residentTaxable =
        _taxableBase(income - residentBasicDeductionFor(income));

    return AnnualTaxEstimateJP(
      blueReturnDeduction: blue,
      basicDeduction: basic,
      taxableIncome: taxable,
      nationalTax: nationalTaxFor(taxable),
      residentTax: (residentTaxable * 0.10).floor(),
    );
  }

  /// Bases negativas viram zero e frações de ¥1.000 são descartadas.
  static int _taxableBase(int value) =>
      value <= 0 ? 0 : (value ~/ 1000) * 1000;

  /// Imposto de renda com o adicional total de 2,1%: até 2026 só 復興特別所得税;
  /// a partir de 2027, 1,1% de 復興 + 1% de 防衛特別所得税.
  static int nationalTaxFor(int taxableIncome) {
    if (taxableIncome <= 0) return 0;
    final double base;
    if (taxableIncome <= 1949000) {
      base = taxableIncome * 0.05;
    } else if (taxableIncome <= 3299000) {
      base = taxableIncome * 0.10 - 97500;
    } else if (taxableIncome <= 6949000) {
      base = taxableIncome * 0.20 - 427500;
    } else if (taxableIncome <= 8999000) {
      base = taxableIncome * 0.23 - 636000;
    } else if (taxableIncome <= 17999000) {
      base = taxableIncome * 0.33 - 1536000;
    } else if (taxableIncome <= 39999000) {
      base = taxableIncome * 0.40 - 2796000;
    } else {
      base = taxableIncome * 0.45 - 4796000;
    }
    return base.round() * 1021 ~/ 1000;
  }

  /// Alimentos e bebidas têm 1% de 01/04/2027 a 31/03/2029.
  static bool isFoodRateCutActive(DateTime date) =>
      !date.isBefore(_foodCutStart) && date.isBefore(_foodCutEnd);

  /// Parcela creditável em compras sem fatura qualificada (経過措置).
  static double transitionalCreditRate(DateTime date) {
    if (date.isBefore(DateTime(2023, 10, 1))) return 1;
    if (date.isBefore(DateTime(2026, 10, 1))) return 0.8;
    if (date.isBefore(DateTime(2028, 10, 1))) return 0.7;
    if (date.isBefore(DateTime(2030, 10, 1))) return 0.5;
    if (date.isBefore(DateTime(2031, 10, 1))) return 0.3;
    return 0;
  }

  /// Valor a partir do qual a compra de um bem não pode ser lançada inteira
  /// como despesa no ano. No Blue Return vale a 少額減価償却資産の特例
  /// (até 31/03/2029, teto de 300万 por ano).
  static int smallAssetLimit(DateTime date, {required bool blueReturn}) {
    if (!blueReturn || !date.isBefore(DateTime(2029, 4, 1))) return 100000;
    return date.isBefore(DateTime(2026, 4, 1)) ? 300000 : 400000;
  }

  /// Estima o imposto de consumo do ano a partir dos lançamentos
  /// (linhas de entries_v2 e expenses_v2).
  static ConsumptionTaxEstimateJP estimateConsumptionTax({
    required int year,
    required Iterable<Map<String, dynamic>> entries,
    required Iterable<Map<String, dynamic>> expenses,
    required bool invoiceRegistered,
    required bool useTwoTenths,
    required bool useThreeTenths,
    num revenueTwoYearsBefore = 0,
  }) {
    double salesTax = 0;
    double foodSalesTax = 0;
    int withoutTax = 0;
    for (final row in entries) {
      final tax = _num(row['tax_amount']);
      if (tax <= 0) {
        // Taxa 0% informada é isenção, não falta de dado.
        if (row['tax_rate'] == null) withoutTax++;
        continue;
      }
      salesTax += tax;
      final date = DateTime.tryParse('${row['entry_date']}');
      if (date != null &&
          isFoodRateCutActive(date) &&
          _isOnePercent(row, tax)) {
        foodSalesTax += tax;
      }
    }

    double creditable = 0;
    for (final row in expenses) {
      // Em gastos de uso misto só a parte profissional dá crédito.
      final tax =
          _num(row['tax_amount']) * BusinessUse.percentOf(row) / 100;
      final date = DateTime.tryParse('${row['expense_date']}');
      if (tax <= 0 || date == null) continue;
      // 少額特例: compras abaixo de ¥10.000 dispensam a fatura até 30/09/2029.
      final smallPurchase = _num(row['amount']) < 10000 &&
          revenueTwoYearsBefore <= 100000000 &&
          !date.isBefore(DateTime(2023, 10, 1)) &&
          date.isBefore(DateTime(2029, 10, 1));
      final full = row['qualified_invoice_flag'] == true || smallPurchase;
      creditable += full ? tax : tax * transitionalCreditRate(date);
    }

    final eligible = invoiceRegistered && revenueTwoYearsBefore <= 10000000;
    // Nas regras especiais, a venda de alimentos a 1% não gera imposto a pagar.
    final specialBase = salesTax - foodSalesTax;
    if (eligible && useTwoTenths && year >= 2023 && year <= 2026) {
      return ConsumptionTaxEstimateJP(
        method: ConsumptionTaxMethodJP.twoTenths,
        payable: (specialBase * 0.2).floor(),
        salesTax: salesTax.round(),
        creditableTax: creditable.round(),
        entriesWithoutTax: withoutTax,
      );
    }
    if (eligible && useThreeTenths && (year == 2027 || year == 2028)) {
      return ConsumptionTaxEstimateJP(
        method: ConsumptionTaxMethodJP.threeTenths,
        payable: (specialBase * 0.3).floor(),
        salesTax: salesTax.round(),
        creditableTax: creditable.round(),
        entriesWithoutTax: withoutTax,
      );
    }
    return ConsumptionTaxEstimateJP(
      method: ConsumptionTaxMethodJP.general,
      payable: (salesTax - creditable).round(),
      salesTax: salesTax.round(),
      creditableTax: creditable.round(),
      entriesWithoutTax: withoutTax,
    );
  }

  static bool _isOnePercent(Map<String, dynamic> row, double tax) {
    final rate = _num(row['tax_rate']);
    if (rate > 0) return rate == 1;
    // Sem alíquota gravada: 1% fica muito abaixo de 8%.
    final amount = _num(row['amount']);
    return amount > 0 && tax / amount < 0.03;
  }

  static double _num(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }
}
