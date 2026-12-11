class TaxResultJP {
  final int totalIncome;
  final int deductibleExpenses;
  final int businessProfit;

  final int basicDeduction;
  final int blueReturnDeduction;

  final int taxableIncome;
  final int estimatedTax;

  const TaxResultJP({
    required this.totalIncome,
    required this.deductibleExpenses,
    required this.businessProfit,
    required this.basicDeduction,
    required this.blueReturnDeduction,
    required this.taxableIncome,
    required this.estimatedTax,
  });
}

class TaxCalculatorJP {
  /// Dedução básica (基礎控除) por ano e renda total. Valores conforme reforma
  /// 2025/2026 — confirmar na Receita (国税庁).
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

    if (year <= 2027 && totalIncome <= 4890000) return 1040000;
    return totalIncome <= 23500000 ? 620000 : 480000;
  }

  /// Blue Return: até 750.000 a partir de 2026 (com condições, ex.: e-Tax).
  static int blueReturnDeductionFor(int year) => year >= 2026 ? 750000 : 650000;

  static TaxResultJP calculate({
    required int totalIncome,
    required int deductibleExpenses,
    required bool blueReturn,
    int? year,
  }) {
    final int taxYear = year ?? DateTime.now().year;
    final int businessProfit = totalIncome - deductibleExpenses;

    final int blueDeduction =
        blueReturn ? blueReturnDeductionFor(taxYear) : 0;
    final int incomeAfterBlue =
        businessProfit - blueDeduction < 0 ? 0 : businessProfit - blueDeduction;
    final int basicDeduction = basicDeductionFor(taxYear, incomeAfterBlue);

    int taxable = incomeAfterBlue - basicDeduction;

    if (taxable < 0) {
      taxable = 0;
    }

    final int tax = _calculateIncomeTax(taxable);

    return TaxResultJP(
      totalIncome: totalIncome,
      deductibleExpenses: deductibleExpenses,
      businessProfit: businessProfit,
      basicDeduction: basicDeduction,
      blueReturnDeduction: blueDeduction,
      taxableIncome: taxable,
      estimatedTax: tax,
    );
  }

  static int _calculateIncomeTax(int taxableIncome) {
    int tax = 0;

    if (taxableIncome <= 1950000) {
      tax = (taxableIncome * 0.05).round();
    } 
    else if (taxableIncome <= 3300000) {
      tax = (taxableIncome * 0.10 - 97500).round();
    } 
    else if (taxableIncome <= 6950000) {
      tax = (taxableIncome * 0.20 - 427500).round();
    } 
    else if (taxableIncome <= 9000000) {
      tax = (taxableIncome * 0.23 - 636000).round();
    } 
    else if (taxableIncome <= 18000000) {
      tax = (taxableIncome * 0.33 - 1536000).round();
    } 
    else if (taxableIncome <= 40000000) {
      tax = (taxableIncome * 0.40 - 2796000).round();
    } 
    else {
      tax = (taxableIncome * 0.45 - 4796000).round();
    }

    if (tax < 0) tax = 0;

    return tax;
  }
}
