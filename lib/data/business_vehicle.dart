import 'business_use.dart';

/// Veículo usado no trabalho e sua depreciação pelo método linear (定額法),
/// padrão da pessoa física. Vale para compras a partir de 01/04/2007.
///
/// Fontes:
/// - Vida útil: https://www.keisan.nta.go.jp/r5yokuaru/aoiroshinkoku/hitsuyokeihi/genkashokyakuhi/taiyonensusharyo.html
/// - Usados (簡便法) e uso particular anterior:
///   https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/2108.htm
///   https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/2109.htm
class BusinessVehicle {
  static const Map<String, int> legalLives = {
    'car': 6,
    'kei': 4,
    'truck': 5,
    'dump_truck': 4,
    'motorcycle': 3,
  };

  static final DateTime earliestPurchase = DateTime(2007, 4, 1);

  final String? id;
  final String name;
  final String kind;

  /// Preço total, com imposto.
  final int cost;
  final int? taxAmount;
  final double? taxRate;
  final bool qualifiedInvoice;

  /// Primeiro registro (初度登録). Nulo quando comprado novo.
  final DateTime? firstRegisteredOn;
  final DateTime acquiredOn;

  /// Era de uso particular antes de ir para o trabalho.
  final bool privateBefore;
  final DateTime businessStartOn;
  final DateTime? disposedOn;

  /// Percentual de trabalho por ano. Anos sem valor usam o último anterior.
  final Map<int, double> percents;

  const BusinessVehicle({
    this.id,
    required this.name,
    required this.kind,
    required this.cost,
    this.taxAmount,
    this.taxRate,
    this.qualifiedInvoice = false,
    this.firstRegisteredOn,
    required this.acquiredOn,
    this.privateBefore = false,
    required this.businessStartOn,
    this.disposedOn,
    required this.percents,
  });

  factory BusinessVehicle.fromRow(Map<String, dynamic> row) {
    DateTime? date(String key) => DateTime.tryParse('${row[key] ?? ''}');
    num? number(dynamic value) =>
        value is num ? value : num.tryParse('${value ?? ''}');

    final acquired = date('acquired_on')!;
    final percents = <int, double>{};
    final raw = row['percent_by_year'];
    if (raw is Map) {
      raw.forEach((key, value) {
        final year = int.tryParse('$key');
        final percent = number(value);
        if (year != null && percent != null) {
          percents[year] = percent.clamp(0, 100).toDouble();
        }
      });
    }
    return BusinessVehicle(
      id: row['id']?.toString(),
      name: '${row['name'] ?? ''}',
      kind: '${row['kind']}',
      cost: number(row['cost'])!.round(),
      taxAmount: number(row['tax_amount'])?.round(),
      taxRate: number(row['tax_rate'])?.toDouble(),
      qualifiedInvoice: row['qualified_invoice_flag'] == true,
      firstRegisteredOn: date('first_registered_on'),
      acquiredOn: acquired,
      privateBefore: row['private_before'] == true,
      businessStartOn: date('business_start_on') ?? acquired,
      disposedOn: date('disposed_on'),
      percents: percents,
    );
  }

  Map<String, dynamic> toRow() {
    String? date(DateTime? value) =>
        value?.toIso8601String().split('T').first;
    return {
      'name': name,
      'kind': kind,
      'cost': cost,
      'tax_amount': taxAmount,
      'tax_rate': taxRate,
      'qualified_invoice_flag': qualifiedInvoice,
      'first_registered_on': date(firstRegisteredOn),
      'acquired_on': date(acquiredOn),
      'private_before': privateBefore,
      'business_start_on': date(businessStartOn),
      'disposed_on': date(disposedOn),
      'percent_by_year': {
        for (final entry in percents.entries) '${entry.key}': entry.value,
      },
    };
  }

  int get legalLife => legalLives[kind] ?? 6;

  /// Vida útil usada no cálculo; em usados, o método simplificado (簡便法),
  /// contando a idade do veículo até a compra.
  int get usefulLife {
    final registered = firstRegisteredOn;
    if (registered == null) return legalLife;
    final elapsed = _months(registered, acquiredOn);
    if (elapsed <= 0) return legalLife;
    final legal = legalLife * 12;
    // Em quintos de mês, para não usar decimais.
    final fifths = elapsed >= legal ? legal : (legal - elapsed) * 5 + elapsed;
    final years = fifths ~/ 60;
    return years < 2 ? 2 : years;
  }

  /// Taxa linear em milésimos: 1/anos arredondado para cima.
  int get _rate => (1000 + usefulLife - 1) ~/ usefulLife;

  /// Valor ainda não depreciado quando começou a ser usado no trabalho.
  int get openingBalance {
    if (!privateBefore) return cost;
    final months = _months(acquiredOn, businessStartOn);
    final years = months ~/ 12 + (months % 12 >= 6 ? 1 : 0);
    // 旧定額法: 90% do custo, com 1,5 vez a vida útil legal e a taxa
    // arredondada para baixo (exata na tabela oficial até 20 anos).
    final oldRate = 1000 ~/ (legalLife * 3 ~/ 2);
    final loss = cost * 9 * oldRate * years ~/ 10000;
    final limit = cost * 95 ~/ 100;
    return cost - (loss < limit ? loss : limit);
  }

  /// Primeiro e último mês de uso no trabalho no ano, ou null se não houve.
  (int, int)? _activeMonths(int year) {
    final end = disposedOn;
    if (year < businessStartOn.year || (end != null && year > end.year)) {
      return null;
    }
    final first = year == businessStartOn.year ? businessStartOn.month : 1;
    final last = end != null && year == end.year ? end.month : 12;
    return last < first ? null : (first, last);
  }

  /// Depreciação total do ano, antes do percentual de trabalho.
  int depreciation(int year) {
    var balance = openingBalance;
    for (var y = businessStartOn.year; y <= year; y++) {
      final active = _activeMonths(y);
      if (active == null) return 0;
      final months = active.$2 - active.$1 + 1;
      final full = (cost * _rate * months + 11999) ~/ 12000;
      // Sobra sempre ¥1 no livro.
      final available = balance > 1 ? balance - 1 : 0;
      final value = full < available ? full : available;
      if (y == year) return value;
      balance -= value;
    }
    return 0;
  }

  double percentFor(int year) {
    if (percents.isEmpty) return 0;
    final years = percents.keys.toList()..sort();
    return percents[years.lastWhere((y) => y <= year,
        orElse: () => years.first)]!;
  }

  int deductible(int year) =>
      BusinessUse.portion(depreciation(year), percentFor(year));

  /// Parte dedutível acumulada de janeiro até [month].
  int _deductibleThrough(int year, int month) {
    final active = _activeMonths(year);
    if (active == null || month < active.$1) return 0;
    final last = month < active.$2 ? month : active.$2;
    return deductible(year) *
        (last - active.$1 + 1) ~/
        (active.$2 - active.$1 + 1);
  }

  /// Parte dedutível entre dois meses, inclusive.
  int deductibleBetween(DateTime from, DateTime to) {
    var total = 0;
    for (var year = from.year; year <= to.year; year++) {
      final end = year == to.year ? to.month : 12;
      final start = year == from.year ? from.month : 1;
      if (end < start) continue;
      total += _deductibleThrough(year, end) -
          _deductibleThrough(year, start - 1);
    }
    return total;
  }

  static int totalBetween(
    Iterable<BusinessVehicle> vehicles,
    DateTime from,
    DateTime to,
  ) =>
      vehicles.fold(0, (sum, v) => sum + v.deductibleBetween(from, to));

  /// Fim do período de um ano: até o mês atual no ano corrente.
  static DateTime yearEnd(int year, DateTime now) =>
      year < now.year ? DateTime(year, 12) : DateTime(year, now.month);

  /// A compra para o trabalho também gera crédito de 消費税. Comprado para uso
  /// particular, não. Linha no formato de expenses_v2, para a mesma conta.
  Map<String, dynamic>? get purchaseForConsumptionTax {
    if (privateBefore || (taxAmount ?? 0) <= 0) return null;
    return {
      'expense_date': acquiredOn.toIso8601String(),
      'amount': cost,
      'tax_amount': taxAmount,
      'qualified_invoice_flag': qualifiedInvoice,
      'business_use_percent': percentFor(acquiredOn.year),
    };
  }

  /// Meses completos entre duas datas.
  static int _months(DateTime from, DateTime to) {
    final months = (to.year - from.year) * 12 + to.month - from.month;
    return to.day < from.day ? months - 1 : months;
  }
}
