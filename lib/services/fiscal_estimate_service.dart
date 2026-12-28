import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_service.dart';
import '../data/business_vehicle.dart';
import '../data/tax_calculator_jp.dart';

class FiscalEstimate {
  final AnnualTaxEstimateJP incomeTax;

  /// Nulo quando o contribuinte é isento do imposto de consumo.
  final ConsumptionTaxEstimateJP? consumptionTax;

  /// Despesas que podem precisar de depreciação (減価償却) em vez de lançamento
  /// integral.
  final int possibleAssetsCount;

  const FiscalEstimate({
    required this.incomeTax,
    required this.consumptionTax,
    required this.possibleAssetsCount,
  });
}

/// Única fonte das estimativas da home, da tela de relatórios e do PDF.
class FiscalEstimateService {
  static Future<FiscalEstimate> estimate({
    required int year,
    required double profit,
    required List<BusinessVehicle> vehicles,
  }) async {
    final client = Supabase.instance.client;
    final companyId = await AuthService.instance.getCurrentCompanyId();

    final settings = await client
            .from('app_settings')
            .select()
            .eq('company_id', companyId)
            .maybeSingle() ??
        <String, dynamic>{};

    Future<List<Map<String, dynamic>>> rows(
      String table,
      String columns,
      String dateColumn,
      int rowsYear,
    ) async {
      final data = await client
          .from(table)
          .select(columns)
          .eq('company_id', companyId)
          .gte(dateColumn, '$rowsYear-01-01')
          .lt(dateColumn, '${rowsYear + 1}-01-01');
      return List<Map<String, dynamic>>.from(data);
    }

    final entries = await rows(
      'entries_v2',
      'entry_date, amount, tax_rate, tax_amount',
      'entry_date',
      year,
    );
    final expenses = await rows(
      'expenses_v2',
      'expense_date, amount, tax_amount, qualified_invoice_flag, '
          'business_use_percent, deductibility_status',
      'expense_date',
      year,
    );
    final baseEntries =
        await rows('entries_v2', 'amount', 'entry_date', year - 2);
    final baseRevenue = baseEntries.fold<double>(
      0,
      (sum, row) => sum + _toDouble(row['amount']),
    );

    final blueReturn = settings['filing_type'] == 'blue_return';
    final blueLimit = blueReturn
        ? TaxCalculatorJP.blueReturnDeductionFor(
            year: year,
            doubleEntry: settings['bookkeeping_method'] == 'double_entry',
            eTax: settings['files_with_etax'] == true,
            qualityElectronicBooks:
                settings['keeps_quality_electronic_books'] == true,
            revenueTwoYearsBefore: baseRevenue,
          )
        : 0;

    return FiscalEstimate(
      incomeTax: TaxCalculatorJP.estimateAnnual(
        year: year,
        profit: profit,
        blueReturnLimit: blueLimit,
      ),
      consumptionTax: settings['consumption_tax_status'] == 'taxable'
          ? TaxCalculatorJP.estimateConsumptionTax(
              year: year,
              entries: entries,
              expenses: [
                ...expenses,
                ...vehicles
                    .where((vehicle) => vehicle.acquiredOn.year == year)
                    .map((vehicle) => vehicle.purchaseForConsumptionTax)
                    .nonNulls,
              ],
              invoiceRegistered: settings['invoice_registered'] == true,
              useTwoTenths: settings['use_two_tenths_special_rule'] == true,
              useThreeTenths:
                  settings['use_three_tenths_special_rule'] == true,
              revenueTwoYearsBefore: baseRevenue,
            )
          : null,
      possibleAssetsCount: expenses.where((row) {
        final date = DateTime.tryParse('${row['expense_date']}');
        return date != null &&
            _toDouble(row['amount']) >=
                TaxCalculatorJP.smallAssetLimit(date, blueReturn: blueReturn);
      }).length,
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('${value ?? ''}') ?? 0;
  }
}
