/// Uso misto casa/trabalho (家事按分): só a parte profissional é dedutível e
/// gera crédito de 消費税.
///
/// Fontes:
/// - https://www.nta.go.jp/taxes/shiraberu/taxanswer/shotoku/2210.htm
/// - 所得税基本通達 45-1 e 45-2:
///   https://www.nta.go.jp/law/tsutatsu/kihon/shotoku/07/01.htm
/// - 消費税法基本通達 11-1-4 e 11-1-5:
///   https://www.nta.go.jp/law/tsutatsu/kihon/shohi/11/01.htm
class BusinessUse {
  /// Categorias que normalmente misturam uso pessoal e profissional.
  static const Set<String> mixedCategories = {
    'rent',
    'electricity',
    'water',
    'gas',
    'vehicle',
  };

  static const Map<String, Map<String, String>> newCategoryLabels = {
    'electricity': {
      'pt': 'Energia elétrica',
      'en': 'Electricity',
      'ja': '電気代',
      'es': 'Electricidad',
    },
    'water': {'pt': 'Água', 'en': 'Water', 'ja': '水道代', 'es': 'Agua'},
    'gas': {'pt': 'Gás', 'en': 'Gas', 'ja': 'ガス代', 'es': 'Gas'},
    'vehicle': {
      'pt': 'Carro',
      'en': 'Car',
      'ja': '車両費',
      'es': 'Coche',
    },
  };

  /// Percentual de 0 a 100 com duas casas, ou null se inválido.
  static double? parsePercent(String text) {
    final value = double.tryParse(
      text.trim().replaceAll('%', '').replaceAll(',', '.'),
    );
    if (value == null || !value.isFinite || value < 0 || value > 100) {
      return null;
    }
    return (value * 100).round() / 100;
  }

  static String formatPercent(num value) {
    final text = value.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Parte profissional, sem frações de iene.
  static int portion(num amount, num percent) =>
      amount.round() * (percent * 100).round() ~/ 10000;

  static double percentOf(Map<String, dynamic> expense) {
    if (expense['deductibility_status'] == 'non_deductible') return 0;
    final value = _toNum(expense['business_use_percent']) ?? 100;
    return value.clamp(0, 100).toDouble();
  }

  /// Valor dedutível de uma linha de expenses_v2. Única fonte do lucro, do
  /// painel e dos relatórios.
  static int deductible(Map<String, dynamic> expense) =>
      portion(_toNum(expense['amount']) ?? 0, percentOf(expense));

  static int totalDeductible(Iterable<Map<String, dynamic>> expenses) =>
      expenses.fold(0, (sum, row) => sum + deductible(row));

  /// Colunas de expenses_v2 gravadas a partir do percentual escolhido.
  static Map<String, dynamic> columns({
    required int amount,
    required double percent,
    required String basis,
    required String note,
  }) {
    final business = portion(amount, percent);
    return {
      'business_use_percent': percent,
      'private_use_percent': (10000 - (percent * 100).round()) / 100,
      'is_mixed_use': percent > 0 && percent < 100,
      'allocation_basis': basis,
      'allocation_note': note.trim().isEmpty ? null : note.trim(),
      'deductible_amount': business,
      'non_deductible_amount': amount - business,
      'deductibility_status': percent <= 0
          ? 'non_deductible'
          : percent < 100
              ? 'partially_deductible'
              : 'deductible',
    };
  }

  static num? _toNum(dynamic value) =>
      value is num ? value : num.tryParse('${value ?? ''}');
}

/// Sugestão calculada a partir dos padrões de casa e carro.
class BusinessUseSuggestion {
  final double percent;
  final String basis;
  final String note;

  const BusinessUseSuggestion(this.percent, this.basis, this.note);
}

/// Padrões salvos em app_settings.business_use.
class BusinessUseDefaults {
  static const List<String> keys = [
    'home_area_work',
    'home_area_total',
    'power_hours_work',
    'power_hours_total',
    'water_percent',
    'gas_percent',
    'car_km_work',
    'car_km_total',
  ];

  final Map<String, num> values;

  const BusinessUseDefaults([this.values = const {}]);

  factory BusinessUseDefaults.fromJson(dynamic json) {
    if (json is! Map) return const BusinessUseDefaults();
    return BusinessUseDefaults({
      for (final key in keys)
        if (json[key] is num) key: json[key] as num,
    });
  }

  double? _ratio(String workKey, String totalKey) {
    final work = values[workKey];
    final total = values[totalKey];
    if (work == null || total == null) return null;
    if (work < 0 || total <= 0 || work > total) return null;
    return (work / total * 10000).floor() / 100;
  }

  BusinessUseSuggestion? suggestionFor(String category) {
    BusinessUseSuggestion? ratio(
      String prefix,
      String basis,
      String unit,
      String symbol,
    ) {
      final percent = _ratio('${prefix}_work', '${prefix}_total');
      if (percent == null) return null;
      final work = BusinessUse.formatPercent(values['${prefix}_work']!);
      final total = BusinessUse.formatPercent(values['${prefix}_total']!);
      return BusinessUseSuggestion(
        percent,
        basis,
        '$symbol $work / $total $unit = ${BusinessUse.formatPercent(percent)}%',
      );
    }

    BusinessUseSuggestion? fixed(String key) {
      final percent = values[key];
      if (percent == null || percent < 0 || percent > 100) return null;
      return BusinessUseSuggestion(percent.toDouble(), 'percent', '');
    }

    return switch (category) {
      'rent' => ratio('home_area', 'area', 'm²', '面積'),
      'electricity' => ratio('power_hours', 'hours', 'h', '時間'),
      'water' => fixed('water_percent'),
      'gas' => fixed('gas_percent'),
      'vehicle' => ratio('car_km', 'distance', 'km', '走行距離'),
      _ => null,
    };
  }
}
