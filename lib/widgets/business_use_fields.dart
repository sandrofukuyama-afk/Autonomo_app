import 'package:flutter/material.dart';

import '../data/business_use.dart';
import '../data/tax_form_value.dart';
import '../l10n/app_localizations.dart';

/// Percentual de uso no trabalho de uma despesa, com a sugestão dos padrões de
/// casa e carro e o valor dedutível.
class BusinessUseFields extends StatelessWidget {
  final TextEditingController percentController;
  final TextEditingController noteController;
  final TextEditingController amountController;
  final TextEditingController rateController;
  final String inclusionType;
  final Map<String, dynamic>? existing;
  final String category;
  final BusinessUseDefaults defaults;

  const BusinessUseFields({
    super.key,
    required this.percentController,
    required this.noteController,
    required this.amountController,
    required this.rateController,
    required this.inclusionType,
    required this.category,
    required this.defaults,
    this.existing,
  });

  static const Map<String, Map<String, String>> _texts = {
    'pt': {
      'title': 'Uso no trabalho',
      'percent': 'Percentual de trabalho (%)',
      'note': 'Como calculou (área, horas, km...)',
      'personal': 'Pessoal 0%',
      'work': 'Só trabalho 100%',
      'default': 'Meu padrão',
      'deductible': 'Dedutível',
      'private': 'Pessoal, não dedutível',
      'invalid': 'Informe o percentual de uso no trabalho, de 0 a 100.',
      'missing':
          'Informe só a parte usada no trabalho. Para receber uma sugestão, '
              'preencha "Casa e carro" no menu.',
      'water': 'Água e gás só contam se o trabalho realmente usar.',
      'rent': 'Aluguel pago a familiar que divide o sustento com você não é '
          'dedutível.',
      'vehicle': 'A compra do carro e as parcelas não entram aqui: cadastre o '
          'carro em "Casa e carro" no menu.',
    },
    'en': {
      'title': 'Business use',
      'percent': 'Business share (%)',
      'note': 'How you calculated it (area, hours, km...)',
      'personal': 'Personal 0%',
      'work': 'Work only 100%',
      'default': 'My default',
      'deductible': 'Deductible',
      'private': 'Personal, not deductible',
      'invalid': 'Enter the business share, from 0 to 100.',
      'missing': 'Enter only the share used for work. To get a suggestion, '
          'fill in "Home and car" in the menu.',
      'water': 'Water and gas count only if your work really uses them.',
      'rent': 'Rent paid to a relative who shares your household finances is '
          'not deductible.',
      'vehicle': 'The car purchase and loan payments do not go here: add the '
          'car under "Home and car" in the menu.',
    },
    'ja': {
      'title': '事業使用割合（家事按分）',
      'percent': '事業割合（%）',
      'note': '計算の根拠（面積・時間・走行距離など）',
      'personal': '私用 0%',
      'work': '事業のみ 100%',
      'default': '設定値',
      'deductible': '必要経費',
      'private': '家事分（経費対象外）',
      'invalid': '事業割合を0〜100で入力してください。',
      'missing': '事業で使った分だけを入力してください。メニューの「自宅と車」を'
          '設定すると割合を提案します。',
      'water': '水道代・ガス代は、実際に事業で使う場合のみ対象です。',
      'rent': '生計を一にする親族へ支払う家賃は必要経費になりません。',
      'vehicle': '車の購入代金やローン返済はここに入力せず、メニューの'
          '「自宅と車」に登録してください。',
    },
    'es': {
      'title': 'Uso en el trabajo',
      'percent': 'Porcentaje de trabajo (%)',
      'note': 'Cómo lo calculó (área, horas, km...)',
      'personal': 'Personal 0%',
      'work': 'Solo trabajo 100%',
      'default': 'Mi valor',
      'deductible': 'Deducible',
      'private': 'Personal, no deducible',
      'invalid': 'Indique el porcentaje de uso en el trabajo, de 0 a 100.',
      'missing': 'Indique solo la parte usada en el trabajo. Para recibir una '
          'sugerencia, complete "Casa y coche" en el menú.',
      'water': 'Agua y gas solo cuentan si el trabajo realmente los usa.',
      'rent': 'El alquiler pagado a un familiar que comparte la economía del '
          'hogar no es deducible.',
      'vehicle': 'La compra del coche y las cuotas no van aquí: registre el '
          'coche en "Casa y coche" en el menú.',
    },
  };

  static String text(BuildContext context, String key) {
    final code = AppLocalizations.of(context).locale.languageCode;
    return (_texts[code] ?? _texts['pt']!)[key]!;
  }

  /// Preenche os campos ao trocar de categoria. Gasto misto sem padrão fica em
  /// branco, para nunca assumir 100%.
  static void applyCategory(
    String category,
    BusinessUseDefaults defaults,
    TextEditingController percent,
    TextEditingController note,
  ) {
    final suggestion = defaults.suggestionFor(category);
    percent.text = suggestion != null
        ? BusinessUse.formatPercent(suggestion.percent)
        : BusinessUse.mixedCategories.contains(category)
            ? ''
            : '100';
    note.text = suggestion?.note ?? '';
  }

  /// Critério gravado: o do padrão, se o percentual não foi alterado.
  static String basisFor(
    String category,
    BusinessUseDefaults defaults,
    double percent,
  ) {
    final suggestion = defaults.suggestionFor(category);
    return suggestion != null && suggestion.percent == percent
        ? suggestion.basis
        : 'manual';
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = defaults.suggestionFor(category);
    final hint = switch (category) {
      'rent' => 'rent',
      'vehicle' => 'vehicle',
      'water' || 'gas' => 'water',
      _ => null,
    };
    final hintStyle = TextStyle(color: Colors.grey.shade700, fontSize: 13);

    void set(num percent, String note) {
      percentController.text = BusinessUse.formatPercent(percent);
      noteController.text = note;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text(context, 'title'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: percentController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _decoration(text(context, 'percent')),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (suggestion != null)
              FilledButton.tonal(
                onPressed: () => set(suggestion.percent, suggestion.note),
                child: Text(
                  '${text(context, 'default')} '
                  '${BusinessUse.formatPercent(suggestion.percent)}%',
                ),
              ),
            OutlinedButton(
              onPressed: () => set(0, ''),
              child: Text(text(context, 'personal')),
            ),
            OutlinedButton(
              onPressed: () => set(100, ''),
              child: Text(text(context, 'work')),
            ),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 10),
          Text(text(context, hint), style: hintStyle),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: noteController,
          decoration: _decoration(text(context, 'note')),
        ),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: Listenable.merge([
            percentController,
            amountController,
            rateController,
          ]),
          builder: (context, _) => _summary(context, hintStyle),
        ),
      ],
    );
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  Widget _summary(BuildContext context, TextStyle hintStyle) {
    final percent = BusinessUse.parsePercent(percentController.text);
    if (percent == null) {
      return Text(
        text(
          context,
          percentController.text.trim().isEmpty ? 'missing' : 'invalid',
        ),
        style: hintStyle,
      );
    }
    final amount = TaxFormValue.resolve(
      amountText: amountController.text,
      rateText: rateController.text,
      inclusionType: inclusionType,
      existing: existing,
    )?.amount;
    if (amount == null) return const SizedBox.shrink();

    final business = BusinessUse.portion(amount, percent);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _line(text(context, 'deductible'), business, FontWeight.w700),
          _line(text(context, 'private'), amount - business, null),
        ],
      ),
    );
  }

  Widget _line(String label, int value, FontWeight? weight) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: TextStyle(fontWeight: weight)),
            ),
            Text(formatYen(value), style: TextStyle(fontWeight: weight)),
          ],
        ),
      );
}
