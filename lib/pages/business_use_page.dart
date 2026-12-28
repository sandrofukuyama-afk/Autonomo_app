import 'package:flutter/material.dart';

import '../data/business_use.dart';
import '../data/business_vehicle.dart';
import '../data/supabase_service.dart';
import '../data/tax_form_value.dart';
import '../l10n/app_localizations.dart';
import '../widgets/tax_fields.dart';

const Map<String, Map<String, String>> _texts = {
  'pt': {
    'title': 'Casa e carro',
    'intro': 'O app usa estes dados para sugerir a parte de cada conta que é '
        'do trabalho. Guarde a planta, as horas e o registro de km: a Receita '
        'pode pedir.',
    'home': 'Casa',
    'home_area_work': 'Área de trabalho (m²)',
    'home_area_total': 'Área total (m²)',
    'power_hours_work': 'Energia: horas de trabalho em casa por dia',
    'power_hours_total': 'Energia: horas de uso total por dia',
    'water_percent': 'Água: parte do trabalho (%)',
    'gas_percent': 'Gás: parte do trabalho (%)',
    'car': 'Uso do carro',
    'car_km_work': 'Km de trabalho',
    'car_km_total': 'Km total no mesmo período',
    'rent': 'Aluguel',
    'power': 'Energia',
    'fuel': 'Gasolina e outros gastos',
    'save': 'Salvar',
    'saved': 'Salvo.',
    'invalid_defaults': 'Confira os números: a parte do trabalho não pode '
        'passar do total, e os percentuais vão de 0 a 100.',
    'vehicles': 'Veículos (depreciação)',
    'vehicles_help': 'Carro de ¥100.000 ou mais é descontado aos poucos, ao '
        'longo dos anos. Cadastre aqui e não lance a compra nem as parcelas '
        'em Despesas. Os juros podem ser lançados em Despesas.',
    'none': 'Nenhum veículo cadastrado.',
    'add': 'Adicionar veículo',
    'edit': 'Editar veículo',
    'delete': 'Excluir',
    'delete_ask': 'Excluir este veículo? A depreciação dele sai de todos os '
        'anos. Se você vendeu, informe a data da venda em vez de excluir.',
    'cancel': 'Cancelar',
    'name': 'Nome (ex.: Toyota Aqua)',
    'kind': 'Tipo',
    'kind_car': 'Carro comum (6 anos)',
    'kind_kei': 'Carro kei, até 660 cc (4 anos)',
    'kind_truck': 'Caminhão ou van de carga (5 anos)',
    'kind_dump_truck': 'Caminhão basculante (4 anos)',
    'kind_motorcycle': 'Moto (3 anos)',
    'cost': 'Preço de compra (¥)',
    'qualified': 'Tenho a nota com registro (適格請求書)',
    'used': 'Comprado usado',
    'registered': 'Primeiro registro (初度登録)',
    'acquired': 'Data da compra',
    'private': 'Era de uso particular antes do trabalho',
    'start': 'Início do uso no trabalho',
    'sold': 'Vendido ou descartado',
    'sold_on': 'Data da venda ou descarte',
    'year': 'Ano',
    'percent': 'Uso no trabalho (%)',
    'life': 'Vida útil no cálculo',
    'years': 'anos',
    'opening': 'Valor no início do uso no trabalho',
    'depreciation': 'Depreciação do ano',
    'deductible': 'Dedutível no ano',
    'invalid_vehicle': 'Confira nome, preço, taxa e percentual.',
    'too_cheap': 'Abaixo de ¥100.000: lance direto em Despesas.',
    'too_old': 'O cálculo vale para compras a partir de 01/04/2007.',
    'bad_dates': 'Confira as datas: registro, compra, início do uso e venda '
        'precisam estar nesta ordem.',
    'error': 'Não foi possível concluir. Tente de novo.',
  },
  'en': {
    'title': 'Home and car',
    'intro': 'The app uses this to suggest how much of each bill is for work. '
        'Keep the floor plan, hours and mileage log: the tax office may ask.',
    'home': 'Home',
    'home_area_work': 'Work area (m²)',
    'home_area_total': 'Total area (m²)',
    'power_hours_work': 'Electricity: work hours at home per day',
    'power_hours_total': 'Electricity: total hours of use per day',
    'water_percent': 'Water: business share (%)',
    'gas_percent': 'Gas: business share (%)',
    'car': 'Car use',
    'car_km_work': 'Work km',
    'car_km_total': 'Total km in the same period',
    'rent': 'Rent',
    'power': 'Electricity',
    'fuel': 'Fuel and other costs',
    'save': 'Save',
    'saved': 'Saved.',
    'invalid_defaults': 'Check the numbers: the work part cannot exceed the '
        'total, and percentages go from 0 to 100.',
    'vehicles': 'Vehicles (depreciation)',
    'vehicles_help': 'A car costing ¥100,000 or more is deducted over several '
        'years. Add it here and do not enter the purchase or loan payments in '
        'Expenses. Loan interest can go in Expenses.',
    'none': 'No vehicles yet.',
    'add': 'Add vehicle',
    'edit': 'Edit vehicle',
    'delete': 'Delete',
    'delete_ask': 'Delete this vehicle? Its depreciation is removed from every '
        'year. If you sold it, enter the sale date instead.',
    'cancel': 'Cancel',
    'name': 'Name (e.g. Toyota Aqua)',
    'kind': 'Type',
    'kind_car': 'Regular car (6 years)',
    'kind_kei': 'Kei car, up to 660 cc (4 years)',
    'kind_truck': 'Truck or cargo van (5 years)',
    'kind_dump_truck': 'Dump truck (4 years)',
    'kind_motorcycle': 'Motorcycle (3 years)',
    'cost': 'Purchase price (¥)',
    'qualified': 'I have a qualified invoice (適格請求書)',
    'used': 'Bought used',
    'registered': 'First registration (初度登録)',
    'acquired': 'Purchase date',
    'private': 'Was for private use before work',
    'start': 'Start of business use',
    'sold': 'Sold or scrapped',
    'sold_on': 'Sale or scrap date',
    'year': 'Year',
    'percent': 'Business use (%)',
    'life': 'Useful life applied',
    'years': 'years',
    'opening': 'Value when business use began',
    'depreciation': 'Depreciation for the year',
    'deductible': 'Deductible in the year',
    'invalid_vehicle': 'Check the name, price, rate and percentage.',
    'too_cheap': 'Under ¥100,000: enter it directly in Expenses.',
    'too_old': 'The calculation covers purchases from 2007-04-01.',
    'bad_dates': 'Check the dates: registration, purchase, start of use and '
        'sale must be in this order.',
    'error': 'Could not complete. Please try again.',
  },
  'ja': {
    'title': '自宅と車',
    'intro': '各費用の事業割合を提案するための設定です。間取り図、使用時間、'
        '走行記録は税務署に求められることがあるため保管してください。',
    'home': '自宅',
    'home_area_work': '事業用の面積（m²）',
    'home_area_total': '総面積（m²）',
    'power_hours_work': '電気：1日の事業使用時間',
    'power_hours_total': '電気：1日の総使用時間',
    'water_percent': '水道：事業割合（%）',
    'gas_percent': 'ガス：事業割合（%）',
    'car': '車の使用',
    'car_km_work': '事業の走行距離（km）',
    'car_km_total': '同期間の総走行距離（km）',
    'rent': '家賃',
    'power': '電気代',
    'fuel': 'ガソリン代など',
    'save': '保存',
    'saved': '保存しました。',
    'invalid_defaults': '数値を確認してください。事業分は合計以下、割合は'
        '0〜100です。',
    'vehicles': '車両（減価償却）',
    'vehicles_help': '10万円以上の車は数年に分けて経費にします。ここに登録し、'
        '購入代金やローン返済は支出に入力しないでください。利息は支出に入力'
        'できます。',
    'none': '登録された車両はありません。',
    'add': '車両を追加',
    'edit': '車両を編集',
    'delete': '削除',
    'delete_ask': 'この車両を削除しますか？全年度の減価償却費が消えます。'
        '売却した場合は売却日を入力してください。',
    'cancel': 'キャンセル',
    'name': '名称（例：トヨタ アクア）',
    'kind': '種類',
    'kind_car': '普通自動車（6年）',
    'kind_kei': '軽自動車 660cc以下（4年）',
    'kind_truck': '貨物自動車（5年）',
    'kind_dump_truck': 'ダンプ式貨物自動車（4年）',
    'kind_motorcycle': '二輪車（3年）',
    'cost': '取得価額（¥）',
    'qualified': '適格請求書あり',
    'used': '中古で購入',
    'registered': '初度登録',
    'acquired': '取得日',
    'private': '事業の前は私用で使っていた',
    'start': '事業使用の開始日',
    'sold': '売却・廃車済み',
    'sold_on': '売却・廃車日',
    'year': '年',
    'percent': '事業割合（%）',
    'life': '適用耐用年数',
    'years': '年',
    'opening': '事業使用開始時の未償却残高',
    'depreciation': '年間の減価償却費',
    'deductible': '年間の必要経費算入額',
    'invalid_vehicle': '名称、価額、税率、割合を確認してください。',
    'too_cheap': '10万円未満は支出に直接入力してください。',
    'too_old': '2007年4月1日以後の取得が対象です。',
    'bad_dates': '初度登録、取得、使用開始、売却の順になるように日付を確認'
        'してください。',
    'error': '処理できませんでした。もう一度お試しください。',
  },
  'es': {
    'title': 'Casa y coche',
    'intro': 'La app usa estos datos para sugerir qué parte de cada cuenta es '
        'del trabajo. Guarde el plano, las horas y el registro de km: la '
        'oficina de impuestos puede pedirlos.',
    'home': 'Casa',
    'home_area_work': 'Área de trabajo (m²)',
    'home_area_total': 'Área total (m²)',
    'power_hours_work': 'Electricidad: horas de trabajo en casa por día',
    'power_hours_total': 'Electricidad: horas de uso total por día',
    'water_percent': 'Agua: parte del trabajo (%)',
    'gas_percent': 'Gas: parte del trabajo (%)',
    'car': 'Uso del coche',
    'car_km_work': 'Km de trabajo',
    'car_km_total': 'Km totales en el mismo período',
    'rent': 'Alquiler',
    'power': 'Electricidad',
    'fuel': 'Gasolina y otros gastos',
    'save': 'Guardar',
    'saved': 'Guardado.',
    'invalid_defaults': 'Revise los números: la parte del trabajo no puede '
        'superar el total y los porcentajes van de 0 a 100.',
    'vehicles': 'Vehículos (depreciación)',
    'vehicles_help': 'Un coche de ¥100.000 o más se deduce a lo largo de los '
        'años. Regístrelo aquí y no anote la compra ni las cuotas en Gastos. '
        'Los intereses sí pueden ir en Gastos.',
    'none': 'Ningún vehículo registrado.',
    'add': 'Agregar vehículo',
    'edit': 'Editar vehículo',
    'delete': 'Eliminar',
    'delete_ask': '¿Eliminar este vehículo? Su depreciación sale de todos los '
        'años. Si lo vendió, indique la fecha de venta.',
    'cancel': 'Cancelar',
    'name': 'Nombre (ej.: Toyota Aqua)',
    'kind': 'Tipo',
    'kind_car': 'Coche común (6 años)',
    'kind_kei': 'Coche kei, hasta 660 cc (4 años)',
    'kind_truck': 'Camión o furgoneta de carga (5 años)',
    'kind_dump_truck': 'Camión volquete (4 años)',
    'kind_motorcycle': 'Moto (3 años)',
    'cost': 'Precio de compra (¥)',
    'qualified': 'Tengo la factura calificada (適格請求書)',
    'used': 'Comprado usado',
    'registered': 'Primer registro (初度登録)',
    'acquired': 'Fecha de compra',
    'private': 'Era de uso particular antes del trabajo',
    'start': 'Inicio del uso en el trabajo',
    'sold': 'Vendido o desechado',
    'sold_on': 'Fecha de venta o baja',
    'year': 'Año',
    'percent': 'Uso en el trabajo (%)',
    'life': 'Vida útil aplicada',
    'years': 'años',
    'opening': 'Valor al iniciar el uso en el trabajo',
    'depreciation': 'Depreciación del año',
    'deductible': 'Deducible en el año',
    'invalid_vehicle': 'Revise nombre, precio, tasa y porcentaje.',
    'too_cheap': 'Menos de ¥100.000: anótelo directamente en Gastos.',
    'too_old': 'El cálculo vale para compras desde el 01/04/2007.',
    'bad_dates': 'Revise las fechas: registro, compra, inicio de uso y venta '
        'deben ir en este orden.',
    'error': 'No se pudo completar. Inténtelo de nuevo.',
  },
};

String _text(BuildContext context, String key) {
  final code = AppLocalizations.of(context).locale.languageCode;
  return (_texts[code] ?? _texts['pt']!)[key]!;
}

InputDecoration _decoration(String label) => InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );

/// Padrões de uso de casa e carro e veículos com depreciação.
class BusinessUsePage extends StatefulWidget {
  const BusinessUsePage({super.key});

  static String titleFor(BuildContext context) => _text(context, 'title');

  @override
  State<BusinessUsePage> createState() => _BusinessUsePageState();
}

class _BusinessUsePageState extends State<BusinessUsePage> {
  final Map<String, TextEditingController> _fields = {
    for (final key in BusinessUseDefaults.keys) key: TextEditingController(),
  };
  List<BusinessVehicle> _vehicles = [];
  bool _loading = true;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final defaults = await SupabaseService.instance.getBusinessUseDefaults();
      final vehicles = await SupabaseService.instance.getBusinessVehicles();
      if (!mounted) return;
      setState(() {
        _fields.forEach((key, controller) {
          final value = defaults.values[key];
          controller.text =
              value == null ? '' : BusinessUse.formatPercent(value);
        });
        _vehicles = vehicles;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _message(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(_text(context, key))));
  }

  /// Null se algum número for inválido.
  BusinessUseDefaults? _read() {
    final values = <String, num>{};
    for (final entry in _fields.entries) {
      final text = entry.value.text.trim();
      if (text.isEmpty) continue;
      final value = double.tryParse(text.replaceAll(',', '.'));
      if (value == null || !value.isFinite || value < 0) return null;
      if (entry.key.endsWith('_percent') && value > 100) return null;
      values[entry.key] = value;
    }
    for (final prefix in ['home_area', 'power_hours', 'car_km']) {
      final work = values['${prefix}_work'];
      final total = values['${prefix}_total'];
      if ((work == null) != (total == null)) return null;
      if (work != null && total != null && (total <= 0 || work > total)) {
        return null;
      }
    }
    return BusinessUseDefaults(values);
  }

  Future<void> _save() async {
    final defaults = _read();
    if (defaults == null) return _message('invalid_defaults');
    setState(() => _saving = true);
    try {
      await SupabaseService.instance.saveBusinessUseDefaults(defaults);
      _message('saved');
    } catch (_) {
      _message('error');
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _openVehicle([BusinessVehicle? vehicle]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => VehicleDialog(vehicle: vehicle),
    );
    if (saved == true) await _reloadVehicles();
  }

  Future<void> _reloadVehicles() async {
    try {
      final vehicles = await SupabaseService.instance.getBusinessVehicles();
      if (mounted) setState(() => _vehicles = vehicles);
    } catch (_) {
      _message('error');
    }
  }

  Future<void> _delete(BusinessVehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(vehicle.name),
        content: Text(_text(context, 'delete_ask')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_text(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_text(context, 'delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await SupabaseService.instance.deleteBusinessVehicle(vehicle.id!);
      await _reloadVehicles();
    } catch (_) {
      _message('error');
    }
  }

  Widget _field(String key) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: ValueKey(key),
          controller: _fields[key],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: _decoration(_text(context, key)),
        ),
      );

  Widget _result(String labelKey, String category) => ListenableBuilder(
        listenable: Listenable.merge(_fields.values.toList()),
        builder: (context, _) {
          final suggestion = _read()?.suggestionFor(category);
          if (suggestion == null) return const SizedBox(height: 4);
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              '${_text(context, labelKey)}: '
              '${BusinessUse.formatPercent(suggestion.percent)}%',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          );
        },
      );

  Widget _heading(String key) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 12),
        child: Text(
          _text(context, key),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      );

  Widget _vehicleCard(BusinessVehicle vehicle) {
    final year = DateTime.now().year;
    return Card(
      child: ListTile(
        title: Text(vehicle.name),
        subtitle: Text(
          '${formatYen(vehicle.cost)} · '
          '${BusinessUse.formatPercent(vehicle.percentFor(year))}%\n'
          '${_text(context, 'deductible')} $year: '
          '${formatYen(vehicle.deductible(year))}',
        ),
        isThreeLine: true,
        onTap: () => _openVehicle(vehicle),
        trailing: IconButton(
          tooltip: _text(context, 'delete'),
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(vehicle),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_text(context, 'title'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed
              ? Center(
                  child: TextButton.icon(
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                    label: Text(_text(context, 'error')),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(_text(context, 'intro')),
                        const SizedBox(height: 12),
                        _heading('home'),
                        _field('home_area_work'),
                        _field('home_area_total'),
                        _result('rent', 'rent'),
                        _field('power_hours_work'),
                        _field('power_hours_total'),
                        _result('power', 'electricity'),
                        _field('water_percent'),
                        _field('gas_percent'),
                        _heading('car'),
                        _field('car_km_work'),
                        _field('car_km_total'),
                        _result('fuel', 'vehicle'),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: Text(_text(context, 'save')),
                        ),
                        const SizedBox(height: 24),
                        _heading('vehicles'),
                        Text(_text(context, 'vehicles_help')),
                        const SizedBox(height: 12),
                        if (_vehicles.isEmpty) Text(_text(context, 'none')),
                        for (final vehicle in _vehicles) _vehicleCard(vehicle),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _openVehicle,
                          icon: const Icon(Icons.add),
                          label: Text(_text(context, 'add')),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class VehicleDialog extends StatefulWidget {
  final BusinessVehicle? vehicle;

  const VehicleDialog({super.key, this.vehicle});

  @override
  State<VehicleDialog> createState() => _VehicleDialogState();
}

class _VehicleDialogState extends State<VehicleDialog> {
  final _name = TextEditingController();
  final _cost = TextEditingController();
  final _rate = TextEditingController();
  final _percent = TextEditingController();
  String _inclusionType = TaxFormValue.inclusive;
  String _kind = 'car';
  bool _qualified = false;
  bool _used = false;
  bool _private = false;
  bool _sold = false;
  late DateTime _acquired;
  late DateTime _registered;
  late DateTime _start;
  late DateTime _soldOn;
  late int _year;
  Map<int, double> _percents = {};
  String? _error;
  bool _saving = false;

  static DateTime get _today => DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    final v = widget.vehicle;
    _acquired = v?.acquiredOn ?? _today;
    _registered = v?.firstRegisteredOn ?? _acquired;
    _start = v?.businessStartOn ?? _acquired;
    _soldOn = v?.disposedOn ?? _today;
    if (v != null) {
      _name.text = v.name;
      _cost.text = '${v.cost}';
      _rate.text = TaxFormValue.editableRate({'tax_rate': v.taxRate});
      _kind = v.kind;
      _qualified = v.qualifiedInvoice;
      _used = v.firstRegisteredOn != null;
      _private = v.privateBefore;
      _sold = v.disposedOn != null;
      _percents = {...v.percents};
    }
    _year = _years.first;
    _showPercent();
  }

  @override
  void dispose() {
    for (final controller in [_name, _cost, _rate, _percent]) {
      controller.dispose();
    }
    super.dispose();
  }

  DateTime get _businessStart => _private ? _start : _acquired;

  /// Do ano atual até o primeiro ano de uso no trabalho.
  List<int> get _years {
    final first = _businessStart.year;
    final last = _today.year < first ? first : _today.year;
    return [for (var y = last; y >= first; y--) y];
  }

  void _showPercent() {
    if (_percents.isEmpty) {
      _percent.text = '';
      return;
    }
    final keys = _percents.keys.toList()..sort();
    final key =
        keys.lastWhere((y) => y <= _year, orElse: () => keys.first);
    _percent.text = BusinessUse.formatPercent(_percents[key]!);
  }

  /// Percentuais com o do ano mostrado, ou null se ele for inválido.
  Map<int, double>? _currentPercents() {
    final value = BusinessUse.parsePercent(_percent.text);
    if (value == null) return null;
    // Sem valor anterior, vale desde o início do uso.
    if (_percents.isEmpty) return {_businessStart.year: value};
    final keys = _percents.keys.toList()..sort();
    final key =
        keys.lastWhere((y) => y <= _year, orElse: () => keys.first);
    if (_percents[key] == value) return _percents;
    // Mudar um ano não altera os seguintes.
    final next = _year + 1;
    return {
      ..._percents,
      _year: value,
      if (_years.contains(next) && !_percents.containsKey(next))
        next: _percents[key]!,
    };
  }

  BusinessVehicle? _build() {
    final percents = _currentPercents();
    final value = TaxFormValue.resolve(
      amountText: _cost.text,
      rateText: _rate.text,
      inclusionType: _inclusionType,
    );
    if (percents == null || value == null || _name.text.trim().isEmpty) {
      return null;
    }
    return BusinessVehicle(
      id: widget.vehicle?.id,
      name: _name.text.trim(),
      kind: _kind,
      cost: value.amount,
      taxAmount: value.taxAmount,
      taxRate: value.taxRate,
      qualifiedInvoice: _qualified,
      firstRegisteredOn: _used ? _registered : null,
      acquiredOn: _acquired,
      privateBefore: _private,
      businessStartOn: _businessStart,
      disposedOn: _sold ? _soldOn : null,
      percents: percents,
    );
  }

  String? _problem(BusinessVehicle? v) {
    if (v == null) return 'invalid_vehicle';
    if (v.cost < 100000) return 'too_cheap';
    if (v.acquiredOn.isBefore(BusinessVehicle.earliestPurchase)) {
      return 'too_old';
    }
    if ((v.firstRegisteredOn?.isAfter(v.acquiredOn) ?? false) ||
        v.businessStartOn.isBefore(v.acquiredOn) ||
        (v.disposedOn?.isBefore(v.businessStartOn) ?? false)) {
      return 'bad_dates';
    }
    return null;
  }

  Future<void> _save() async {
    final vehicle = _build();
    final problem = _problem(vehicle);
    setState(() => _error = problem);
    if (problem != null) return;
    setState(() => _saving = true);
    try {
      await SupabaseService.instance.saveBusinessVehicle(vehicle!);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'error';
      });
    }
  }

  void _changeYearIfNeeded() {
    if (!_years.contains(_year)) {
      _year = _years.first;
      _showPercent();
    }
  }

  Widget _date(String key, DateTime value, ValueChanged<DateTime> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        key: ValueKey(key),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: value.isAfter(_today) ? _today : value,
            firstDate: DateTime(1980),
            lastDate: _today,
          );
          if (picked == null || !mounted) return;
          setState(() {
            onChanged(picked);
            _changeYearIfNeeded();
          });
        },
        child: InputDecorator(
          decoration: _decoration(_text(context, key)),
          child: Text(value.toIso8601String().split('T').first),
        ),
      ),
    );
  }

  Widget _switch(String key, bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(_text(context, key)),
        value: value,
        onChanged: (v) => setState(() {
          onChanged(v);
          _changeYearIfNeeded();
        }),
      );

  Widget _summary(BuildContext context) {
    final vehicle = _build();
    if (_problem(vehicle) != null) return const SizedBox.shrink();
    final v = vehicle!;
    Widget line(String label, String value, {bool bold = false}) {
      final style = TextStyle(fontWeight: bold ? FontWeight.w700 : null);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 8),
            Text(value, style: style),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          line(_text(context, 'life'),
              '${v.usefulLife} ${_text(context, 'years')}'),
          if (v.privateBefore)
            line(_text(context, 'opening'), formatYen(v.openingBalance)),
          line('${_text(context, 'depreciation')} $_year',
              formatYen(v.depreciation(_year))),
          line('${_text(context, 'deductible')} $_year',
              formatYen(v.deductible(_year)),
              bold: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(_text(context, widget.vehicle == null ? 'add' : 'edit')),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('name'),
              controller: _name,
              decoration: _decoration(_text(context, 'name')),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _kind,
              isExpanded: true,
              decoration: _decoration(_text(context, 'kind')),
              items: [
                for (final kind in BusinessVehicle.legalLives.keys)
                  DropdownMenuItem(
                    value: kind,
                    child: Text(
                      _text(context, 'kind_$kind'),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _kind = value ?? _kind),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('cost'),
              controller: _cost,
              keyboardType: TextInputType.number,
              decoration: _decoration(_text(context, 'cost')),
            ),
            const SizedBox(height: 12),
            TaxFields(
              amountController: _cost,
              rateController: _rate,
              inclusionType: _inclusionType,
              onInclusionTypeChanged: (value) =>
                  setState(() => _inclusionType = value),
              date: _acquired,
            ),
            _switch('qualified', _qualified, (v) => _qualified = v),
            const SizedBox(height: 8),
            _date('acquired', _acquired, (v) {
              _acquired = v;
              if (_start.isBefore(v)) _start = v;
              if (_registered.isAfter(v)) _registered = v;
            }),
            _switch('used', _used, (v) => _used = v),
            if (_used)
              _date('registered', _registered, (v) => _registered = v),
            _switch('private', _private, (v) => _private = v),
            if (_private) _date('start', _start, (v) => _start = v),
            _switch('sold', _sold, (v) => _sold = v),
            if (_sold) _date('sold_on', _soldOn, (v) => _soldOn = v),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('year-${_years.length}-$_year'),
                    initialValue: _year,
                    isExpanded: true,
                    decoration: _decoration(_text(context, 'year')),
                    items: [
                      for (final year in _years)
                        DropdownMenuItem(value: year, child: Text('$year')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _percents = _currentPercents() ?? _percents;
                        _year = value;
                        _showPercent();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    key: const ValueKey('percent'),
                    controller: _percent,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _decoration(_text(context, 'percent')),
                  ),
                ),
              ],
            ),
            ListenableBuilder(
              listenable: Listenable.merge([_name, _cost, _rate, _percent]),
              builder: (context, _) => _summary(context),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _text(context, _error!),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(_text(context, 'cancel')),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_text(context, 'save')),
        ),
      ],
    );
  }
}
