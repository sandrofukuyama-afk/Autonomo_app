import 'package:flutter/material.dart';

import '../data/tax_calculator_jp.dart';
import '../data/tax_form_value.dart';
import '../l10n/app_localizations.dart';

/// Taxa, tipo de imposto e resumo do cálculo, usado em despesas e receitas.
class TaxFields extends StatelessWidget {
  final TextEditingController amountController;
  final TextEditingController rateController;
  final String inclusionType;
  final ValueChanged<String> onInclusionTypeChanged;
  final DateTime date;

  /// Lançamento em edição, se houver.
  final Map<String, dynamic>? existing;

  const TaxFields({
    super.key,
    required this.amountController,
    required this.rateController,
    required this.inclusionType,
    required this.onInclusionTypeChanged,
    required this.date,
    this.existing,
  });

  static const Map<String, Map<String, String>> _texts = {
    'pt': {
      'rate': 'Taxa de imposto (%)',
      'type': 'Tipo de imposto',
      'inclusive': 'Imposto incluso no valor (税込)',
      'external': 'Imposto externo, somar ao valor (税抜)',
      'net': 'Valor sem imposto',
      'tax': 'Imposto',
      'total': 'Total',
      'hint': 'Escolha a taxa para calcular o imposto.',
      'kept': 'Imposto já registrado',
    },
    'en': {
      'rate': 'Tax rate (%)',
      'type': 'Tax type',
      'inclusive': 'Tax included in amount (税込)',
      'external': 'Tax added to amount (税抜)',
      'net': 'Amount before tax',
      'tax': 'Tax',
      'total': 'Total',
      'hint': 'Choose a rate to calculate the tax.',
      'kept': 'Tax already recorded',
    },
    'ja': {
      'rate': '税率（%）',
      'type': '税区分',
      'inclusive': '内税（税込金額）',
      'external': '外税（税抜金額）',
      'net': '税抜金額',
      'tax': '消費税',
      'total': '税込合計',
      'hint': '税率を選ぶと消費税を計算します。',
      'kept': '登録済みの消費税',
    },
    'es': {
      'rate': 'Tasa de impuesto (%)',
      'type': 'Tipo de impuesto',
      'inclusive': 'Impuesto incluido en el monto (税込)',
      'external': 'Impuesto externo, sumar al monto (税抜)',
      'net': 'Monto sin impuesto',
      'tax': 'Impuesto',
      'total': 'Total',
      'hint': 'Elija la tasa para calcular el impuesto.',
      'kept': 'Impuesto ya registrado',
    },
  };

  static String _text(BuildContext context, String key) {
    final code = AppLocalizations.of(context).locale.languageCode;
    return (_texts[code] ?? _texts['pt']!)[key]!;
  }

  /// "Imposto: ¥909", ou null se o lançamento não tem imposto gravado.
  static String? recordedTax(BuildContext context, Map<String, dynamic> row) {
    final tax = num.tryParse('${row['tax_amount'] ?? ''}') ?? 0;
    return tax > 0 ? '${_text(context, 'tax')}: ${_yen(tax.round())}' : null;
  }

  static String _yen(int value) {
    final digits = value.toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+$)'),
          (_) => ',',
        );
    return '¥$digits';
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  @override
  Widget build(BuildContext context) {
    // Alimentos e bebidas: 1% de 01/04/2027 a 31/03/2029; 8% segue para jornais.
    final rates = [
      '0',
      if (TaxCalculatorJP.isFoodRateCutActive(date)) '1',
      '8',
      '10',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: rateController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _decoration(_text(context, 'rate')),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final rate in rates)
              OutlinedButton(
                onPressed: () => rateController.text = rate,
                child: Text('$rate%'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          initialValue: inclusionType,
          isExpanded: true,
          decoration: _decoration(_text(context, 'type')),
          items: [
            for (final type in const [
              TaxFormValue.inclusive,
              TaxFormValue.external,
            ])
              DropdownMenuItem(
                value: type,
                child: Text(
                  _text(context, type),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) =>
              onInclusionTypeChanged(value ?? TaxFormValue.inclusive),
        ),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: Listenable.merge([amountController, rateController]),
          builder: (context, _) => _summary(context),
        ),
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final value = TaxFormValue.resolve(
      amountText: amountController.text,
      rateText: rateController.text,
      inclusionType: inclusionType,
      existing: existing,
    );

    if (value == null || value.taxRate == null) {
      final kept = value?.taxAmount ?? 0;
      return Text(
        kept > 0
            ? '${_text(context, 'kept')}: ${_yen(kept)}'
            : _text(context, 'hint'),
        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
      );
    }

    Widget line(String key, int amount, {bool bold = false}) {
      final style = TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(_text(context, key), style: style)),
            Text(_yen(amount), style: style),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          line('net', value.netAmount),
          line('tax', value.taxAmount ?? 0),
          line('total', value.amount, bold: true),
        ],
      ),
    );
  }
}
