import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/dummy_data.dart';
import '../models/car.dart';
import '../services/photo_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/ad_title.dart';
import '../utils/format.dart';
import '../utils/phone_text.dart';
import '../widgets/car_cards.dart';
import '../widgets/car_image.dart';
import '../widgets/catalog_field.dart';
import '../widgets/common.dart';
import 'ad_checkout_screen.dart';
import 'car_detail_screen.dart';
import '../l10n/tr.dart';

/// Post a new ad, or edit one of my ads when [editing] is given.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key, this.editing, this.initialType});

  final Car? editing;

  /// Car or bike preselected for a new ad (e.g. from the Bikes tab).
  final ListingType? initialType;

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> with WidgetsBindingObserver {
  static const _titles = [
    'Include some details',
    'Upload photos',
    'Set a price',
    'Confirm your location',
  ];
  static const _minPhotos = 10;
  static const _maxPhotos = 20;

  int _step = 0;
  bool _showErrors = false;
  bool _posted = false;

  final _detailsKey = GlobalKey<FormState>();
  final _priceKey = GlobalKey<FormState>();

  late final Car? _orig = widget.editing;
  bool get _isEdit => _orig != null;

  /// Unfinished new ad saved when the form was closed (null when editing).
  late final Map<String, dynamic>? _draft = _orig == null
      ? AppScope.read(context).sellDraft
      : null;
  T? _d<T>(String key) => _draft?[key] as T?;
  String? _nonEmpty(String? s) => (s ?? '').isEmpty ? null : s;

  late ListingType _type =
      _orig?.type ??
      ListingType.values.asNameMap()[_d<String>('type')] ??
      widget.initialType ??
      AppScope.read(context).homeType;
  bool get _isBike => _type == ListingType.bike;
  bool get _isPhone => _type == ListingType.phone;
  bool get _isGadget => _type.isGadget;
  bool get _isVehicle => _type.isVehicle;
  bool get _isLand => _type == ListingType.land;
  late int? _screen = _orig?.screenInches ?? _d('screen');

  // Phone fields.
  late int? _storage = _orig?.storageGb ?? _d('storage');
  late int? _ram = _orig?.ramGb ?? _d('ram');
  late String? _condition = _nonEmpty(_orig?.condition ?? _d('condition'));
  late bool _hasBox = _orig?.hasBox ?? _d('hasBox') ?? false;
  late bool _hasBill = _orig?.hasBill ?? _d('hasBill') ?? false;
  late int _warranty = _orig?.warrantyMonths ?? _d('warranty') ?? 0;
  late final _battery = TextEditingController(
    text: _orig?.batteryHealth?.toString() ?? _d('battery'),
  );
  late String? _brand = _orig?.brand ?? _d('brand');
  late int? _year = _orig?.year ?? _d('year');
  late int _makeMonth = _orig?.makeMonth ?? _d('makeMonth') ?? 0;
  late bool _negotiable = _orig?.negotiable ?? _d('negotiable') ?? false;
  late bool _exchange = _orig?.exchange ?? _d('exchange') ?? false;
  late bool _finance = _orig?.finance ?? _d('finance') ?? false;
  late String? _fuel = _orig?.fuel ?? _d('fuel');
  late String? _transmission = _orig?.transmission ?? _d('transmission');
  late int? _owners = _orig?.owners ?? _d('owners');
  late String? _bodyType = _orig?.bodyType ?? _d('bodyType');
  late String? _colour = _nonEmpty(_orig?.colour ?? _d('colour'));
  late String? _insurance = _nonEmpty(_orig?.insurance ?? _d('insurance'));
  late DateTime? _insuranceTill =
      _orig?.insuranceValidTill ??
      DateTime.tryParse(_d<String>('insuranceTill') ?? '');

  /// '' = selling; else rented out per day / month / year.
  late String _rentPeriod = _orig?.rentPeriod ?? _d('rentPeriod') ?? '';
  bool get _isRent => _rentPeriod.isNotEmpty;

  /// Rented cars and bikes skip year and km.
  bool get _rentVehicle => _isRent && _isVehicle;
  late final _deposit = TextEditingController(
    text: _orig?.deposit?.toString() ?? _d('deposit'),
  );

  // Land fields.
  late final _plotArea = TextEditingController(
    text: _orig?.areaSqft == null
        ? _d('plotArea')
        : areaLabel(
            _orig!.areaSqft!,
            _orig.areaUnit,
          ).split(' ').first.replaceAll(',', ''),
  );
  late String _areaUnit = _orig?.areaUnit ?? _d('areaUnit') ?? 'sq ft';
  late String? _approval = _nonEmpty(_orig?.approval ?? _d('approval'));
  late String? _facing = _nonEmpty(_orig?.facing ?? _d('facing'));
  late final _road = TextEditingController(
    text: _orig?.roadWidthFt?.toString() ?? _d('road'),
  );
  late bool _corner = _orig?.cornerPlot ?? _d('corner') ?? false;
  late bool _patta = _orig?.patta ?? _d('patta') ?? false;
  late bool _gated = _orig?.gated ?? _d('gated') ?? false;

  /// Plot area converted to square feet.
  int? get _plotSqft {
    final v = double.tryParse(_plotArea.text.trim());
    return v == null || v <= 0 ? null : (v * areaUnits[_areaUnit]!).round();
  }

  late String? _city = _d('city');

  late final _model = TextEditingController(text: _orig?.model ?? _d('model'));
  late final _variant = TextEditingController(
    text: _orig?.variant ?? _d('variant'),
  );
  late final _km = TextEditingController(
    text: _orig?.kmDriven.toString() ?? _d('km'),
  );
  late final _reg = TextEditingController(
    text: _orig?.registration ?? _d('reg'),
  );
  late final _title = TextEditingController(
    text: _orig?.customTitle ?? _d('title'),
  );
  late final _desc = TextEditingController(
    text: _orig?.description ?? _d('desc'),
  );
  late final _price = TextEditingController(
    text: _orig?.price.toString() ?? _d('price'),
  );
  late final _area = TextEditingController(text: _d('area'));
  late final _cc = TextEditingController(
    text: _orig?.engineCc?.toString() ?? _d('cc'),
  );

  late final List<String> _photos = [
    ...?_orig?.photos,
    ...?(_d<List>('photos'))?.cast<String>(),
  ];

  /// Photos picked for this new ad (this session or the draft) — deleted
  /// again if the user discards it.
  late final Set<String> _newPhotos = {
    ...?(_d<List>('photos'))?.cast<String>(),
  };

  /// Raw form values for [AppState.saveSellDraft].
  Map<String, dynamic> _draftJson() => {
    'savedAt': DateTime.now().toIso8601String(),
    'type': _type.name,
    'brand': _brand,
    'year': _year,
    'makeMonth': _makeMonth,
    'negotiable': _negotiable,
    'exchange': _exchange,
    'finance': _finance,
    'fuel': _fuel,
    'transmission': _transmission,
    'owners': _owners,
    'bodyType': _bodyType,
    'colour': _colour,
    'insurance': _insurance,
    'insuranceTill': _insuranceTill?.toIso8601String(),
    'rentPeriod': _rentPeriod,
    'deposit': _deposit.text,
    'screen': _screen,
    'storage': _storage,
    'ram': _ram,
    'condition': _condition,
    'hasBox': _hasBox,
    'hasBill': _hasBill,
    'warranty': _warranty,
    'battery': _battery.text,
    'plotArea': _plotArea.text,
    'areaUnit': _areaUnit,
    'approval': _approval,
    'facing': _facing,
    'road': _road.text,
    'corner': _corner,
    'patta': _patta,
    'gated': _gated,
    'city': _city,
    'model': _model.text,
    'variant': _variant.text,
    'km': _km.text,
    'reg': _reg.text,
    'title': _title.text,
    'desc': _desc.text,
    'price': _price.text,
    'area': _area.text,
    'cc': _cc.text,
    'photos': [..._photos],
  };

  /// Worth keeping as a draft: the user picked or typed something.
  bool get _hasContent =>
      _photos.isNotEmpty ||
      _brand != null ||
      _bodyType != null ||
      [
        _model,
        _title,
        _desc,
        _price,
        _plotArea,
        _km,
      ].any((c) => c.text.trim().isNotEmpty);

  /// Throws the draft away and starts an empty form.
  Future<void> _startOver() async {
    final ok = await confirm(
      context,
      title: tr('Discard draft?'),
      message: tr('The details and photos you added will be removed.'),
      action: tr('Discard'),
    );
    if (!ok || !mounted) return;
    _discarded = true;
    AppScope.read(context).clearSellDraft(deletePhotos: true);
    _newPhotos.clear();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SellScreen(initialType: widget.initialType),
      ),
    );
  }

  bool _discarded = false;

  /// Cached so [dispose] can save the draft without a context lookup.
  late final AppState _app = AppScope.read(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The app may be killed in the background — keep the draft safe.
    if (state == AppLifecycleState.paused) _keepDraft();
  }

  void _keepDraft() {
    if (_isEdit || _posted || _discarded) return;
    if (_hasContent) {
      _app.saveSellDraft(_draftJson());
    } else {
      _app.clearSellDraft();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final loc = _orig?.location;
    if (loc != null) {
      final parts = loc.split(', ');
      final match = cities.where((c) => c.startsWith(parts.last)).firstOrNull;
      if (match != null) {
        _city = match;
        if (parts.length > 1) _area.text = parts.first;
      } else {
        _area.text = loc;
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // State changes wait a microtask: the widget tree is locked during dispose.
    final app = _app;
    if (!_isEdit && !_posted && !_discarded && _hasContent) {
      // Photos stay on the phone with the draft.
      final draft = _draftJson();
      Future.microtask(() => app.saveSellDraft(draft));
    } else if (!_posted) {
      if (!_isEdit && !_discarded) Future.microtask(app.clearSellDraft);
      for (final p in _newPhotos) {
        PhotoService.delete(p);
      }
    }
    for (final c in [
      _model,
      _variant,
      _km,
      _reg,
      _title,
      _desc,
      _price,
      _area,
      _cc,
      _battery,
      _plotArea,
      _road,
      _deposit,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Car _buildCar() {
    final state = AppScope.read(context);
    final city = _city ?? state.city;
    final area = _area.text.trim();
    final phone = state.user?.phone ?? '';
    return Car(
      id:
          _orig?.id ??
          'ZYN${DateTime.now().millisecondsSinceEpoch ~/ 1000 % 10000000}',
      brand: _isLand ? '' : _brand ?? tr('Your car'),
      model: _isLand ? '' : _model.text.trim(),
      variant: _isLand ? '' : _variant.text.trim(),
      customTitle: _title.text.trim(),
      year: _isLand ? DateTime.now().year : _year ?? DateTime.now().year,
      price: int.tryParse(_price.text) ?? 0,
      kmDriven: _isVehicle && !_isRent ? int.tryParse(_km.text) ?? 0 : 0,
      fuel: _isVehicle ? _fuel ?? '-' : '',
      transmission: _isVehicle ? _transmission ?? '-' : '',
      owners: _isVehicle ? _owners ?? 1 : 1,
      bodyType: _bodyType ?? '',
      location: area.isEmpty ? city : '$area, ${city.split(',').first}',
      description: _desc.text.trim(),
      sellerId: Car.myId,
      sellerName: state.user?.name ?? tr('ZYN user'),
      sellerSince: state.memberSince,
      // The user app is for individuals; dealers, agents and builders
      // aren't offered here.
      sellerType: _isLand ? 'Owner' : 'Individual',
      sellerPhone: state.showPhoneOnAds && phone.isNotEmpty ? phone : null,
      postedAt: _orig?.postedAt ?? DateTime.now(),
      color: _isLand
          ? carColours['Green']!
          : carColours[_colour] ?? carColours['Other']!,
      photos: [..._photos],
      placeholderPhotos: 1,
      registration: _isVehicle ? _reg.text.trim().toUpperCase() : '',
      colour: _isLand ? '' : _colour ?? '',
      insurance: _isVehicle ? _insurance ?? '' : '',
      insuranceValidTill: !_isVehicle || _insurance == 'Expired'
          ? null
          : _insuranceTill,
      type: _type,
      engineCc: _isBike ? int.tryParse(_cc.text) : null,
      storageGb: needsStorage(_type, _bodyType) ? _storage : null,
      ramGb: needsRam(_type, _bodyType) ? _ram : null,
      screenInches: needsScreen(_type, _bodyType) ? _screen : null,
      condition: _isGadget ? _condition ?? '' : '',
      batteryHealth: needsBattery(_type, _bodyType)
          ? int.tryParse(_battery.text)
          : null,
      hasBox: _isGadget && _hasBox,
      hasBill: _isGadget && _hasBill,
      warrantyMonths: _isGadget ? _warranty : 0,
      areaSqft: _isLand ? _plotSqft : null,
      areaUnit: _isLand ? _areaUnit : 'sq ft',
      approval: _isLand ? _approval ?? '' : '',
      facing: _isLand ? _facing ?? '' : '',
      roadWidthFt: _isLand ? int.tryParse(_road.text) : null,
      cornerPlot: _isLand && _corner,
      patta: _isLand && _patta,
      gated: _isLand && _gated,
      rentPeriod: _rentPeriod,
      deposit: _isRent ? int.tryParse(_deposit.text) : null,
      negotiable: _negotiable,
      exchange: _isVehicle && !_isRent && _exchange,
      finance: _isVehicle && !_isRent && _finance,
      makeMonth: _isVehicle && !_isRent ? _makeMonth : 0,
    );
  }

  void _next() {
    FocusScope.of(context).unfocus();
    switch (_step) {
      case 0:
        setState(() => _showErrors = true);
        final formOk = _detailsKey.currentState!.validate();
        final chipsOk =
            (bodyTypesFor(_type).isEmpty || _bodyType != null) &&
            (_isLand
                ? _approval != null
                : _brand != null &&
                      _model.text.trim().isNotEmpty &&
                      (_rentVehicle || _year != null) &&
                      (_isGadget
                          ? (!_isPhone || _storage != null) &&
                                _condition != null
                          : _fuel != null &&
                                _transmission != null &&
                                _owners != null));
        if (!formOk || !chipsOk) {
          showSnack(context, tr('Please fill all mandatory fields'));
          return;
        }
      case 1:
        if (_photos.length < _minPhotos) {
          showSnack(
            context,
            tr('Add at least {min} photos ({count} added)', {
              'min': _minPhotos,
              'count': _photos.length,
            }),
          );
          return;
        }
      case 2:
        if (!_priceKey.currentState!.validate()) return;
      case 3:
        _submit();
        return;
    }
    setState(() => _step++);
    _keepDraft();
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _step--);
    }
  }

  Future<void> _submit() async {
    final state = AppScope.read(context);
    final car = _buildCar();
    if (_isEdit) _posted = true;
    if (_isEdit) {
      final wasLive = state.myAds.any((c) => c.id == car.id && c.isLive);
      state.updateAd(car);
      showSnack(
        context,
        wasLive
            ? tr('Changes sent for review. The ad stays as it was until then.')
            : tr('Ad sent for review'),
      );
      Navigator.pop(context);
      return;
    }
    // Free post or payment, plus optional Featured, as on OLX.
    final posted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdCheckoutScreen(car: car)),
    );
    if (posted != true || !mounted) return;
    _posted = true;
    state.clearSellDraft();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => AdPostedScreen(car: car)),
    );
  }

  @override
  Widget build(BuildContext context) {
    _city ??= AppScope.of(context).city;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(_step == 0 ? Icons.close : Icons.arrow_back),
            onPressed: _back,
          ),
          title: Text(
            _isEdit && _step == 0 ? tr('Edit your ad') : tr(_titles[_step]),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: (_step + 1) / _titles.length,
              minHeight: 4,
              color: ZColors.teal,
              backgroundColor: ZColors.bg,
            ),
          ),
        ),
        body: switch (_step) {
          0 => _details(),
          1 => _photosStep(),
          2 => _priceStep(),
          _ => _locationStep(),
        },
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: ZColors.border)),
            ),
            child: FilledButton(
              onPressed: _next,
              child: Text(
                _step < 3
                    ? tr('Next')
                    : _isEdit
                    ? tr('Save changes')
                    : tr('Post now'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Step 1: details ----------

  void _setType(ListingType t) {
    if (t == _type) return;
    setState(() {
      _type = t;
      if (_brand != null && !brandsFor(t).any((b) => b.name == _brand)) {
        _brand = null;
        _model.clear();
        _variant.clear();
      }
      if (_fuel != null && !fuelTypesFor(t).contains(_fuel)) _fuel = null;
      if (_bodyType != null && !bodyTypesFor(t).contains(_bodyType)) {
        _bodyType = null;
      }
      if (_isRent && !rentPeriodsFor(t).contains(_rentPeriod)) {
        _rentPeriod = rentPeriodsFor(t).firstOrNull ?? '';
      }
    });
  }

  Widget _details() {
    return Form(
      key: _detailsKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_draft?['savedAt'] case final String at)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              decoration: BoxDecoration(
                color: ZColors.tealLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.restore,
                    color: tintOr(Icons.restore, ZColors.primary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Draft restored (saved {time})', {
                        'time': timeAgo(DateTime.parse(at)),
                      }),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: _startOver,
                    child: Text(tr('Start over')),
                  ),
                ],
              ),
            ),
          if (!_isEdit) ...[
            const _Label('What are you selling?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in ListingType.values)
                  ChoiceChip(
                    avatar: Icon(
                      t.icon,
                      size: 20,
                      color: tintOr(t.icon, ZColors.primary),
                    ),
                    showCheckmark: false,
                    label: Text(tr(t.singular)),
                    selected: _type == t,
                    onSelected: (_) => _setType(t),
                  ),
              ],
            ),
          ],
          if (rentPeriodsFor(_type).isNotEmpty) ...[
            const _Label('Ad type'),
            _ChipGroup(
              options: ['', ...rentPeriodsFor(_type)],
              labelOf: (v) => switch (v) {
                '' => 'Sell',
                'day' => '${rentWord(_type)} per day',
                'month' => '${rentWord(_type)} per month',
                _ => '${rentWord(_type)} per year',
              },
              selected: _rentPeriod,
              error: false,
              onSelected: (v) => setState(() => _rentPeriod = v),
            ),
          ],
          if (!_isLand) ...[
            const _Label('Brand *'),
            PickerField(
              value: _brand,
              hint: tr('Select brand'),
              error: _showErrors && _brand == null,
              onTap: () async {
                final r = await pickOption(context, 'Select brand', [
                  for (final b in brandsFor(_type)) b.name,
                ]);
                if (r != null && r != _brand) {
                  // A new brand has its own models and variants.
                  setState(() {
                    _brand = r;
                    _model.clear();
                    _variant.clear();
                    _dropStaleSuggestedTitle();
                  });
                }
              },
            ),
            const _Label('Model *'),
            CatalogField(
              controller: _model,
              options: modelsFor(_type, _brand),
              pickHint: 'Select model',
              sheetTitle: 'Select model',
              typeHint: switch (_type) {
                ListingType.car => tr('e.g. Swift, Creta, Nexon'),
                ListingType.bike => tr('e.g. Classic 350, Pulsar, Activa'),
                ListingType.phone => tr('e.g. iPhone 13, Galaxy S21, Pixel 7'),
                ListingType.electronics => tr('e.g. MacBook Air, PS5, Bravia'),
                ListingType.land => '',
              },
              required: true,
              showError: _showErrors,
              onChanged: () => setState(() {
                _variant.clear();
                _dropStaleSuggestedTitle();
              }),
            ),
            const _Label('Variant'),
            CatalogField(
              controller: _variant,
              options: variantsFor(_type, _brand, _model.text),
              pickHint: 'Select variant',
              sheetTitle: 'Select variant',
              typeHint: switch (_type) {
                ListingType.car => tr('e.g. VXI, SX, XZ+'),
                ListingType.bike => tr('e.g. ABS, Disc, Standard'),
                ListingType.phone => tr('e.g. Pro, 5G, Wi-Fi'),
                ListingType.electronics => tr('e.g. M1, 55 inch, Disc edition'),
                ListingType.land => '',
              },
              onChanged: () => setState(() {}),
            ),
            if (!_rentVehicle) ...[
              _Label(_isGadget ? 'Year of purchase *' : 'Year *'),
              PickerField(
                value: _year?.toString(),
                hint: tr('Select year'),
                error: _showErrors && _year == null,
                onTap: () async {
                  final r = await pickOption(
                    context,
                    'Select year',
                    yearOptions(),
                  );
                  if (r != null) setState(() => _year = int.parse(r));
                },
              ),
              if (_isVehicle) ...[
                const _Label('Make month'),
                PickerField(
                  value: _makeMonth == 0 ? null : monthNames[_makeMonth - 1],
                  hint: tr('Select month'),
                  error: false,
                  onTap: () async {
                    final r = await pickOption(
                      context,
                      'Select month',
                      monthNames,
                    );
                    if (r != null) {
                      setState(() => _makeMonth = monthNames.indexOf(r) + 1);
                    }
                  },
                ),
              ],
            ],
          ],
          if (_isVehicle) ...[
            const _Label('Fuel *'),
            _ChipGroup(
              options: fuelTypesFor(_type),
              selected: _fuel,
              error: _showErrors && _fuel == null,
              onSelected: (v) => setState(() => _fuel = v),
            ),
            _Label(_isBike ? 'Gear type *' : 'Transmission *'),
            _ChipGroup(
              options: transmissions,
              labelOf: (v) => transmissionLabel(_type, v),
              selected: _transmission,
              error: _showErrors && _transmission == null,
              onSelected: (v) => setState(() => _transmission = v),
            ),
            if (_isBike && _fuel != 'Electric') ...[
              const _Label('Engine (cc)'),
              TextFormField(
                controller: _cc,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: tr('e.g. 150'),
                  suffixText: 'cc',
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null) return null;
                  return n < 50 || n > 2500
                      ? tr('Please enter a valid value')
                      : null;
                },
              ),
            ],
            if (!_isRent) ...[
              const _Label('KM driven *'),
              TextFormField(
                controller: _km,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: tr('e.g. 45000'),
                  suffixText: 'km',
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null) return tr('This field is mandatory');
                  if (n > 999999) return tr('Please enter a valid value');
                  return null;
                },
              ),
            ],
            const _Label('No. of owners *'),
            _ChipGroup(
              options: ownerLabels,
              selected: _owners == null ? null : ownerLabels[_owners! - 1],
              error: _showErrors && _owners == null,
              onSelected: (v) =>
                  setState(() => _owners = ownerLabels.indexOf(v) + 1),
            ),
          ],
          if (bodyTypesFor(_type).isNotEmpty) ...[
            _Label('${typeHeadingFor(_type)} *'),
            _ChipGroup(
              options: bodyTypesFor(_type),
              selected: _bodyType,
              error: _showErrors && _bodyType == null,
              onSelected: (v) => setState(() => _bodyType = v),
            ),
          ],
          if (_isLand) ..._landFields(),
          if (_isGadget) ...[
            if (needsScreen(_type, _bodyType)) ...[
              const _Label('Screen size'),
              _ChipGroup(
                options: [
                  for (final s in screenOptions)
                    if ((_bodyType == 'TV') == (s >= 32)) '$s',
                ],
                labelOf: (v) => '$v"',
                selected: _screen?.toString(),
                error: false,
                onSelected: (v) => setState(() => _screen = int.parse(v)),
              ),
            ],
            if (needsStorage(_type, _bodyType)) ...[
              _Label(_isPhone ? 'Storage *' : 'Storage'),
              _ChipGroup(
                options: [for (final gb in storageOptions) '$gb'],
                labelOf: (v) => storageLabel(int.parse(v)),
                selected: _storage?.toString(),
                error: _showErrors && _storage == null,
                onSelected: (v) => setState(() => _storage = int.parse(v)),
              ),
            ],
            if (needsRam(_type, _bodyType)) ...[
              const _Label('RAM'),
              _ChipGroup(
                options: [for (final gb in ramOptions) '$gb'],
                labelOf: (v) => '$v GB',
                selected: _ram?.toString(),
                error: false,
                onSelected: (v) => setState(() => _ram = int.parse(v)),
              ),
            ],
            const _Label('Condition *'),
            _ChipGroup(
              options: phoneConditions,
              selected: _condition,
              error: _showErrors && _condition == null,
              onSelected: (v) => setState(() => _condition = v),
            ),
            if (needsBattery(_type, _bodyType)) ...[
              const _Label('Battery health'),
              TextFormField(
                controller: _battery,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: tr('e.g. 88'),
                  suffixText: '%',
                  helperText: tr(
                    'Settings › Battery shows this on most phones',
                  ),
                ),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null) return null;
                  return n < 30 || n > 100
                      ? tr('Please enter a valid value')
                      : null;
                },
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Original box included')),
              value: _hasBox,
              onChanged: (v) => setState(() => _hasBox = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Bill / invoice available')),
              value: _hasBill,
              onChanged: (v) => setState(() => _hasBill = v),
            ),
            const _Label('Warranty left'),
            _ChipGroup(
              options: [for (final m in warrantyOptions) '$m'],
              labelOf: (v) => v == '0'
                  ? tr('No warranty')
                  : v == '12'
                  ? tr('12+ months')
                  : tr('{n} months', {'n': v}),
              selected: '$_warranty',
              error: false,
              onSelected: (v) => setState(() => _warranty = int.parse(v)),
            ),
          ],
          if (!_isLand) ...[
            const _Label('Colour'),
            _ChipGroup(
              options: carColours.keys.toList(),
              selected: _colour,
              error: false,
              onSelected: (v) => setState(() => _colour = v),
            ),
          ],
          if (_isVehicle) ...[
            const _Label('Registration'),
            TextFormField(
              controller: _reg,
              textCapitalization: TextCapitalization.characters,
              maxLength: 6,
              decoration: InputDecoration(
                hintText: tr('e.g. TN 09'),
                helperText: tr('State and RTO code only — not the full number'),
                counterText: '',
              ),
              validator: (v) {
                v = (v ?? '').trim();
                if (v.isEmpty) return null;
                return RegExp(r'^[A-Za-z]{2}\s?\d{1,2}$').hasMatch(v)
                    ? null
                    : tr('Use the format TN 09');
              },
            ),
            const _Label('Insurance'),
            _ChipGroup(
              options: insuranceTypes,
              selected: _insurance,
              error: false,
              onSelected: (v) => setState(() => _insurance = v),
            ),
            if (_insurance != null && _insurance != 'Expired') ...[
              const SizedBox(height: 12),
              PickerField(
                label: tr('Insurance valid till'),
                value: _insuranceTill == null
                    ? null
                    : formatMonthYear(_insuranceTill!),
                hint: tr('Select date'),
                onTap: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    initialDate:
                        _insuranceTill ?? now.add(const Duration(days: 180)),
                    firstDate: now,
                    lastDate: DateTime(now.year + 5),
                  );
                  if (d != null) setState(() => _insuranceTill = d);
                },
              ),
            ],
          ],
          Row(
            children: [
              const Expanded(child: _Label('Ad title *')),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: TextButton.icon(
                  onPressed: _suggestTitle,
                  icon: Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: tintOr(Icons.auto_awesome, ZColors.primary),
                  ),
                  label: Text(tr('Suggest')),
                ),
              ),
            ],
          ),
          TextFormField(
            controller: _title,
            maxLength: 70,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: _isLand
                  ? tr(
                      'Mention size, area and approval (e.g. 1200 sq ft DTCP plot)',
                    )
                  : tr('Mention the key features (e.g. brand, model, age)'),
            ),
            validator: (v) => (v ?? '').trim().length < 10
                ? tr('A minimum length of 10 characters is required')
                : _noPhone(v!) ?? _titleMismatch(v),
          ),
          const _Label('Describe what you are selling *'),
          TextFormField(
            controller: _desc,
            minLines: 4,
            maxLines: 6,
            maxLength: 4096,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: _isLand
                  ? tr(
                      'Include survey no. details, nearby landmarks, water and electricity',
                    )
                  : tr('Include condition, features and reason for selling'),
            ),
            validator: (v) => (v ?? '').trim().length < 20
                ? tr('A minimum length of 20 characters is required')
                : _noPhone(v!),
          ),
        ],
      ),
    );
  }

  List<Widget> _landFields() {
    final sqft = _plotSqft;
    return [
      const _Label('Plot area *'),
      TextFormField(
        controller: _plotArea,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: InputDecoration(
          hintText: tr('e.g. 1200'),
          suffixText: tr(_areaUnit),
        ),
        onChanged: (_) => setState(() {}),
        validator: (v) {
          final n = double.tryParse((v ?? '').trim());
          if (n == null || n <= 0) return tr('This field is mandatory');
          if (n * areaUnits[_areaUnit]! > 100000000) {
            return tr('Please enter a valid value');
          }
          return null;
        },
      ),
      const SizedBox(height: 8),
      _ChipGroup(
        options: areaUnits.keys.toList(),
        selected: _areaUnit,
        error: false,
        onSelected: (v) => setState(() => _areaUnit = v),
      ),
      if (sqft != null && _areaUnit != 'sq ft')
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Text(
            '= ${areaLabel(sqft, 'sq ft')}',
            style: TextStyle(color: ZColors.muted),
          ),
        ),
      const _Label('Approval *'),
      _ChipGroup(
        options: approvals,
        selected: _approval,
        error: _showErrors && _approval == null,
        onSelected: (v) => setState(() => _approval = v),
      ),
      const _Label('Facing'),
      _ChipGroup(
        options: facings,
        selected: _facing,
        error: false,
        onSelected: (v) => setState(() => _facing = v),
      ),
      const _Label('Road width'),
      TextFormField(
        controller: _road,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(hintText: tr('e.g. 30'), suffixText: 'ft'),
        validator: (v) {
          final n = int.tryParse(v ?? '');
          if (n == null) return null;
          return n < 5 || n > 300 ? tr('Please enter a valid value') : null;
        },
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(tr('Corner plot')),
        value: _corner,
        onChanged: (v) => setState(() => _corner = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(tr('Patta / Chitta available')),
        value: _patta,
        onChanged: (v) => setState(() => _patta = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(tr('Gated community')),
        value: _gated,
        onChanged: (v) => setState(() => _gated = v),
      ),
    ];
  }

  /// Last title picked from [_suggestTitle]. Changing the brand or model
  /// clears it from the title box, since it names the old vehicle.
  String? _suggestedTitle;

  void _dropStaleSuggestedTitle() {
    if (_suggestedTitle != null && _title.text.trim() == _suggestedTitle) {
      _title.clear();
    }
    _suggestedTitle = null;
  }

  /// Error when the title doesn't name the selected brand or model — e.g. a
  /// title saying "Honda SP 125" on an ad stored as Royal Enfield Bullet
  /// 350, which made My Ads and Edit ad show different vehicles.
  String? _titleMismatch(String title) {
    if (_isLand || _brand == null) return null;
    final t = title.toLowerCase();
    final model = _model.text.trim().toLowerCase();
    final brand = _brand!.toLowerCase();
    if (t.contains(brand) || (model.isNotEmpty && t.contains(model))) {
      return null;
    }
    return tr('Title must mention {name}', {
      'name': '${_brand!} ${_model.text.trim()}'.trim(),
    });
  }

  /// Offers titles made from the details filled in so far; the seller can
  /// pick one and still edit it, or keep typing their own.
  Future<void> _suggestTitle() async {
    FocusScope.of(context).unfocus();
    final need = titleNeeds(
      type: _type,
      brand: _brand,
      model: _model.text,
      bodyType: _bodyType,
      areaSqft: _plotSqft,
    );
    if (need != null) {
      showSnack(context, tr(need));
      return;
    }
    final ideas = suggestTitles(
      type: _type,
      brand: _brand,
      model: _model.text,
      variant: _variant.text,
      year: _rentVehicle ? null : _year,
      fuel: _isVehicle ? _fuel : null,
      transmission: _isVehicle ? _transmission : null,
      owners: _isVehicle ? _owners : null,
      km: _isVehicle && !_isRent ? int.tryParse(_km.text) : null,
      bodyType: _bodyType,
      storageGb: needsStorage(_type, _bodyType) ? _storage : null,
      ramGb: needsRam(_type, _bodyType) ? _ram : null,
      screenInches: needsScreen(_type, _bodyType) ? _screen : null,
      condition: _isGadget ? _condition : null,
      battery: needsBattery(_type, _bodyType)
          ? int.tryParse(_battery.text)
          : null,
      hasBox: _isGadget && _hasBox,
      hasBill: _isGadget && _hasBill,
      warrantyMonths: _isGadget ? _warranty : 0,
      areaSqft: _isLand ? _plotSqft : null,
      areaUnit: _areaUnit,
      approval: _isLand ? _approval : null,
      facing: _isLand ? _facing : null,
      roadFt: _isLand ? int.tryParse(_road.text) : null,
      corner: _isLand && _corner,
      patta: _isLand && _patta,
      gated: _isLand && _gated,
      rentPeriod: _rentPeriod,
      city: _city ?? AppScope.read(context).city,
      locality: _area.text,
    );
    if (!mounted || ideas.isEmpty) return;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(
                tr('Suggested titles'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr(
                  'Made from your details. Tap one to use it — you can still edit it.',
                ),
                style: TextStyle(color: ZColors.muted),
              ),
            ),
            for (final t in ideas)
              ListTile(
                leading: Icon(
                  Icons.auto_awesome_outlined,
                  color: tintOr(Icons.auto_awesome_outlined, ZColors.muted),
                ),
                title: Text(t),
                trailing: Text(
                  '${t.length}/$maxTitleLength',
                  style: TextStyle(fontSize: 11, color: ZColors.muted),
                ),
                onTap: () => Navigator.pop(ctx, t),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _suggestedTitle = picked;
      _title.text = picked;
      _title.selection = TextSelection.collapsed(offset: picked.length);
    });
  }

  /// Error for a title or description that carries a phone number: buyers
  /// reach the seller by chat, and subscribers see the number from Settings.
  String? _noPhone(String text) => hasPhone(text)
      ? tr(
          'Remove the phone number ({number}). Buyers chat with you, and subscribers see your number if you share it in Settings.',
          {'number': findPhones(text).first.trim()},
        )
      : null;

  // ---------- Step 2: photos ----------

  Future<void> _addPhotos() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_camera_outlined,
                color: tintOr(Icons.photo_camera_outlined, ZColors.muted),
              ),
              title: Text(tr('Take a picture')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: tintOr(Icons.photo_library_outlined, ZColors.muted),
              ),
              title: Text(tr('Choose from gallery')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = source == 'camera'
          ? [?await PhotoService.takePhoto()]
          : await PhotoService.pickFromGallery(
              limit: _maxPhotos - _photos.length,
            );
      if (!mounted || picked.isEmpty) return;
      setState(() {
        _photos.addAll(picked);
        _newPhotos.addAll(picked);
      });
    } on Exception catch (e) {
      if (mounted) {
        showSnack(context, tr('Could not add photo: {error}', {'error': e}));
      }
    }
  }

  Future<void> _photoOptions(int i) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i != 0)
              ListTile(
                leading: Icon(
                  Icons.star_outline,
                  color: tintOr(Icons.star_outline, ZColors.muted),
                ),
                title: Text(tr('Set as cover photo')),
                onTap: () => Navigator.pop(ctx, 'cover'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(
                tr('Remove photo'),
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null) return;
    setState(() {
      final p = _photos.removeAt(i);
      if (action == 'cover') {
        _photos.insert(0, p);
      } else if (_newPhotos.remove(p)) {
        PhotoService.delete(p);
      }
    });
  }

  Widget _photosStep() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr(
            'Add {min} to {max} photos ({count}/{max}). The first photo is the cover. Tap a photo to make it the cover or remove it.',
            {'min': _minPhotos, 'max': _maxPhotos, 'count': _photos.length},
          ),
          style: TextStyle(color: ZColors.muted),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final (i, p) in _photos.indexed)
              GestureDetector(
                onTap: () => _photoOptions(i),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      LocalPhoto(path: p),
                      if (i == 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            color: ZColors.brand.withValues(alpha: 0.8),
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              tr('COVER'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (_photos.length < _maxPhotos)
              InkWell(
                onTap: _addPhotos,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: ZColors.bg,
                    border: Border.all(color: ZColors.primary, width: 1.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 30,
                        color: tintOr(
                          Icons.add_a_photo_outlined,
                          ZColors.primary,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        tr('Add photo'),
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _Tip(
          _isLand
              ? 'Ads with clear photos of the plot, boundary stones and road access get more responses.'
              : 'Ads with clear photos of the exterior, interior and odometer get more responses.',
        ),
      ],
    );
  }

  // ---------- Step 3: price ----------

  Widget _priceStep() {
    return Form(
      key: _priceKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _price,
            autofocus: !_isEdit,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            decoration: InputDecoration(
              labelText: _isRent
                  ? tr('{word} *', {
                      'word': tr(switch (_rentPeriod) {
                        'day' => '${rentWord(_type)} per day',
                        'month' => '${rentWord(_type)} per month',
                        _ => '${rentWord(_type)} per year',
                      }),
                    })
                  : tr('Price *'),
              prefixText: '₹ ',
            ),
            onChanged: (_) => setState(() {}),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null) return tr('This field is mandatory');
              if (_isRent) {
                return n < 100 || n > 100000000
                    ? tr('Please enter a valid price')
                    : null;
              }
              if (n < 10000) return tr('Price should be at least ₹ 10,000');
              if (n > (_isLand ? 10000000000 : 100000000)) {
                return tr('Please enter a valid price');
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          if (int.tryParse(_price.text) case final n? when n > 0)
            Text(
              '${formatPrice(n)}  (${formatLakh(n)})',
              style: TextStyle(
                color: ZColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (_isRent) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _deposit,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: tr('Security deposit (optional)'),
                prefixText: '₹ ',
              ),
            ),
          ],
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Price is negotiable')),
            subtitle: Text(tr('Buyers see a "Negotiable" tag')),
            value: _negotiable,
            onChanged: (v) => setState(() => _negotiable = v),
          ),
          if (_isVehicle && !_isRent) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Exchange accepted')),
              subtitle: Text(tr("You'll take the buyer's old vehicle")),
              value: _exchange,
              onChanged: (v) => setState(() => _exchange = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Loan available')),
              subtitle: Text(tr('You can help the buyer get a loan')),
              value: _finance,
              onChanged: (v) => setState(() => _finance = v),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- Step 4: location + review ----------

  Widget _locationStep() {
    final state = AppScope.of(context);
    final hasPhone = (state.user?.phone ?? '').isNotEmpty;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('Your ad will be shown to buyers near this location'),
          style: TextStyle(color: ZColors.muted),
        ),
        const SizedBox(height: 8),
        for (final c in cities)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              Icons.location_on_outlined,
              color: tintOr(Icons.location_on_outlined, ZColors.muted),
            ),
            title: Text(
              c,
              style: TextStyle(
                fontSize: 15,
                fontWeight: c == _city ? FontWeight.w800 : FontWeight.w400,
              ),
            ),
            trailing: c == _city
                ? const Icon(Icons.check_circle, color: ZColors.success)
                : null,
            onTap: () => setState(() => _city = c),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: _area,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: tr('Locality / Area (optional)'),
            hintText: tr('e.g. Anna Nagar'),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Show my phone number on this ad')),
          subtitle: Text(
            hasPhone
                ? tr(
                    '+91 {phone} — subscribed buyers can call or WhatsApp you',
                    {'phone': state.user!.phone},
                  )
                : 'Add a phone number in your profile to enable calls',
          ),
          value: hasPhone && state.showPhoneOnAds,
          onChanged: hasPhone ? state.setShowPhone : null,
        ),
        const SizedBox(height: 16),
        Text(
          tr('Review your ad'),
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        IgnorePointer(child: CarListCard(car: _buildCar())),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        tr(text),
        style: TextStyle(fontWeight: FontWeight.w700, color: ZColors.primary),
      ),
    );
  }
}

class _ChipGroup extends StatelessWidget {
  const _ChipGroup({
    required this.options,
    required this.selected,
    required this.error,
    required this.onSelected,
    this.labelOf,
  });

  final List<String> options;
  final String? selected;
  final bool error;
  final ValueChanged<String> onSelected;

  /// Display text for a value (defaults to the value itself).
  final String Function(String)? labelOf;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              ChoiceChip(
                label: Text(tr(labelOf?.call(o) ?? o)),
                selected: o == selected,
                onSelected: (_) => onSelected(o),
              ),
          ],
        ),
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              tr('This field is mandatory'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZColors.tealLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline,
            color: tintOr(Icons.lightbulb_outline, ZColors.primary),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(tr(text))),
        ],
      ),
    );
  }
}

class AdPostedScreen extends StatelessWidget {
  const AdPostedScreen({super.key, required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: ZColors.tealLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top_rounded,
                  size: 72,
                  color: const Color(0xFFFB8C00),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                tr('Congratulations!'),
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                tr('Your ad is sent for review'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  '"{title}" for {price} goes live once the ZYN team approves it. We\'ll notify you.',
                  {'title': car.title, 'price': formatPrice(car.price)},
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: ZColors.muted),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    state.setTab(3);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CarDetailScreen(car: car),
                      ),
                    );
                  },
                  child: Text(tr('Preview ad')),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    state.setTab(3);
                    Navigator.pop(context);
                  },
                  child: Text(tr('Go to My Ads')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
