/// "¥12,345".
String formatYen(int value) {
  final digits = value.abs().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'),
        (_) => ',',
      );
  return '${value < 0 ? '-' : ''}¥$digits';
}

/// Valor e imposto de consumo (消費税) de um lançamento, a partir do que foi
/// digitado no formulário. Em lançamentos com taxa, `amount` é sempre o total
/// pago ou recebido, com imposto.
class TaxFormValue {
  static const String inclusive = 'inclusive';
  static const String external = 'external';
  static const String unknown = 'unknown';

  final int amount;
  final int? taxAmount;
  final double? taxRate;
  final String inclusionType;

  const TaxFormValue({
    required this.amount,
    required this.taxAmount,
    required this.taxRate,
    required this.inclusionType,
  });

  int get netAmount => amount - (taxAmount ?? 0);

  /// Coluna `tax_type` de expenses_v2.
  String? get dbTaxType => switch (inclusionType) {
        inclusive => '税込',
        external => '税抜',
        _ => null,
      };

  /// Retorna null se o valor ou a taxa forem inválidos. Sem taxa, nada é
  /// calculado; ao editar ([existing]) um lançamento que nunca teve taxa, o
  /// imposto já gravado é preservado.
  static TaxFormValue? resolve({
    required String amountText,
    required String rateText,
    required String inclusionType,
    Map<String, dynamic>? existing,
  }) {
    final typed = parseYen(amountText);
    if (typed == null || typed <= 0) return null;

    if (rateText.trim().isEmpty) {
      final keep = existing != null && existing['tax_rate'] == null;
      return TaxFormValue(
        amount: typed,
        taxAmount: keep ? _toNum(existing['tax_amount'])?.round() : null,
        taxRate: null,
        inclusionType: keep
            ? (existing['tax_inclusion_type'] ?? unknown).toString()
            : unknown,
      );
    }

    final rate = double.tryParse(rateText.trim().replaceAll(',', '.'));
    if (rate == null || !rate.isFinite || rate < 0 || rate > 100) return null;

    // Taxa em centésimos de % para a conta ser exata; frações de iene são
    // descartadas (切捨て).
    final points = (rate * 100).round();
    final isInclusive = inclusionType == inclusive;
    final tax = isInclusive
        ? typed * points ~/ (10000 + points)
        : typed * points ~/ 10000;

    return TaxFormValue(
      amount: isInclusive ? typed : typed + tax,
      taxAmount: tax,
      taxRate: points / 100,
      inclusionType: isInclusive ? inclusive : external,
    );
  }

  /// Iene não tem centavos: "10.000" e "10,000" são dez mil.
  static int? parseYen(String text) {
    final raw = text.trim();
    if (RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(raw)) {
      return int.parse(raw.replaceAll(RegExp('[.,]'), ''));
    }
    final value = double.tryParse(raw.replaceAll(',', '.'));
    return value == null || !value.isFinite ? null : value.round();
  }

  /// Valor a mostrar no campo ao editar: no imposto externo, o valor sem
  /// imposto, para salvar de novo não somar o imposto duas vezes.
  static String editableAmount(Map<String, dynamic> row) {
    final amount = _toNum(row['amount']);
    if (amount == null) return '';
    final addTax =
        row['tax_rate'] != null && row['tax_inclusion_type'] == external;
    final tax = addTax ? _toNum(row['tax_amount']) ?? 0 : 0;
    return (amount - tax).round().toString();
  }

  static String editableRate(Map<String, dynamic> row) {
    final rate = _toNum(row['tax_rate']);
    if (rate == null) return '';
    return rate == rate.roundToDouble()
        ? rate.toStringAsFixed(0)
        : rate.toString();
  }

  static String editableInclusionType(Map<String, dynamic> row) {
    final type = row['tax_inclusion_type'];
    if (type == external || type == inclusive) return type as String;
    // Receitas criadas por recibo guardam o valor sem o imposto.
    return (_toNum(row['tax_amount']) ?? 0) > 0 ? external : inclusive;
  }

  static num? _toNum(dynamic value) =>
      value is num ? value : num.tryParse('${value ?? ''}');
}
