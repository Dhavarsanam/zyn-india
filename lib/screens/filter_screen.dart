import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/locations.dart';
import '../models/car.dart';
import '../models/car_filter.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../l10n/tr.dart';

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key, required this.filter});

  final CarFilter filter;

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late CarFilter f = widget.filter.copy();

  /// Brand names for the chosen category (every category when "All").
  List<String> get _brands => f.type == null
      ? {
          for (final t in ListingType.values)
            for (final b in brandsFor(t)) b.name,
        }.toList()
      : [for (final b in brandsFor(f.type!)) b.name];

  List<String> get _bodyTypes => f.type == null
      ? [for (final t in ListingType.values) ...bodyTypesFor(t)]
      : bodyTypesFor(f.type!);

  bool get _isLand => f.type == ListingType.land;

  /// Centre of the distance range: my location, a city or a locality.
  Future<void> _pickPlace() async {
    final state = AppScope.read(context);
    final places = <String>{
      for (final c in cities) c.split(',').first,
      for (final c in state.cars)
        if (locate(c.location)?.exactArea ?? false) c.location,
    }.toList()..sort();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PlaceSheet(places: places, current: f.nearPlace),
    );
    if (picked == null) return;
    setState(() => f.nearPlace = picked.isEmpty ? null : picked);
  }

  void _setType(ListingType? t) => setState(() {
    f.type = t;
    f.brands.removeWhere((b) => !_brands.contains(b));
    if (f.bodyType != null && !_bodyTypes.contains(f.bodyType)) {
      f.bodyType = null;
    }
    if (t != null) f.fuels.removeWhere((x) => !fuelTypesFor(t).contains(x));
    if (t?.isGadget ?? false) {
      f.transmission = null;
    } else {
      f.conditions.clear();
    }
    if (t != ListingType.phone) f.storages.clear();
    if (t != ListingType.land) {
      f.approvals.clear();
      f.facings.clear();
    } else {
      f.transmission = null;
      f.minYear = CarFilter.minYearLimit;
      f.maxYear = CarFilter.maxYearLimit;
    }
    if (!SortBy.forType(t).contains(f.sort)) f.sort = SortBy.newest;
    if (t != null && rentPeriodsFor(t).isEmpty) f.forRent = null;
    if (t != null && !t.isVehicle) f.exchange = f.finance = false;
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final count = f.apply(state.cars, origin: state.origin).length;
    final stepIndex = CarFilter.radiusSteps.indexOf(f.radiusKm);
    final sliderMax = CarFilter.sliderMaxFor(f.type);
    final maxP = f.maxPrice >= sliderMax
        ? '${formatLakh(sliderMax)}+'
        : formatLakh(f.maxPrice);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(tr('Filters')),
        actions: [
          TextButton(
            onPressed: () => setState(
              () => f = CarFilter(type: f.type, query: f.query, sort: f.sort),
            ),
            child: Text(tr('Clear all')),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const _Title('Category'),
          Wrap(
            spacing: 8,
            children: [
              for (final t in <ListingType?>[null, ...ListingType.values])
                ChoiceChip(
                  avatar: t == null
                      ? null
                      : Icon(
                          t.icon,
                          size: 18,
                          color: tintOr(t.icon, ZColors.primary),
                        ),
                  label: Text(t == null ? tr('All') : tr(t.plural)),
                  selected: f.type == t,
                  onSelected: (_) => _setType(t),
                ),
            ],
          ),
          const _Title('Location'),
          PickerField(
            value:
                f.nearPlace ??
                tr('My location ({place})', {
                  'place': state.gpsPoint != null
                      ? tr('GPS')
                      : state.city.split(',').first,
                }),
            hint: '',
            onTap: _pickPlace,
          ),
          const SizedBox(height: 10),
          Text(
            f.radiusKm == null
                ? tr('Anywhere')
                : tr('Within {km} km', {'km': f.radiusKm}),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Slider(
            value:
                (stepIndex < 0 ? CarFilter.radiusSteps.length - 1 : stepIndex)
                    .toDouble(),
            min: 0,
            max: (CarFilter.radiusSteps.length - 1).toDouble(),
            divisions: CarFilter.radiusSteps.length - 1,
            label: f.radiusKm == null ? tr('Anywhere') : '${f.radiusKm} km',
            onChanged: (v) =>
                setState(() => f.radiusKm = CarFilter.radiusSteps[v.round()]),
          ),
          if (_brands.isNotEmpty) ...[
            const _Title('Brand'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in _brands)
                  FilterChip(
                    label: Text(b),
                    selected: f.brands.contains(b),
                    onSelected: (v) => setState(
                      () => v ? f.brands.add(b) : f.brands.remove(b),
                    ),
                  ),
              ],
            ),
          ],
          if (f.type == null || rentPeriodsFor(f.type!).isNotEmpty) ...[
            const _Title('Buy or rent'),
            Wrap(
              spacing: 8,
              children: [
                for (final (v, label) in [
                  (null, 'All'),
                  (false, 'For sale'),
                  (true, 'For rent'),
                ])
                  ChoiceChip(
                    label: Text(tr(label)),
                    selected: f.forRent == v,
                    onSelected: (_) => setState(() => f.forRent = v),
                  ),
              ],
            ),
          ],
          const _Title('Budget'),
          Text(
            '${formatLakh(f.minPrice)}  -  $maxP',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          RangeSlider(
            values: RangeValues(
              f.minPrice.clamp(0, sliderMax).toDouble(),
              f.maxPrice.clamp(0, sliderMax).toDouble(),
            ),
            min: 0,
            max: sliderMax.toDouble(),
            divisions: 100,
            labels: RangeLabels(formatLakh(f.minPrice), maxP),
            onChanged: (v) => setState(() {
              f.minPrice = v.start.round();
              // Dragging to the end means "no upper limit".
              f.maxPrice = v.end.round() >= sliderMax
                  ? CarFilter.maxPriceLimit
                  : v.end.round();
            }),
          ),
          if (!_isLand) ...[
            const _Title('Year'),
            Text(
              '${f.minYear}  -  ${f.maxYear}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            RangeSlider(
              values: RangeValues(f.minYear.toDouble(), f.maxYear.toDouble()),
              min: CarFilter.minYearLimit.toDouble(),
              max: CarFilter.maxYearLimit.toDouble(),
              divisions: CarFilter.maxYearLimit - CarFilter.minYearLimit,
              labels: RangeLabels('${f.minYear}', '${f.maxYear}'),
              onChanged: (v) => setState(() {
                f.minYear = v.start.round();
                f.maxYear = v.end.round();
              }),
            ),
          ],
          if (_bodyTypes.isNotEmpty) ...[
            _Title(f.type == null ? 'Type' : typeHeadingFor(f.type!)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in _bodyTypes)
                  ChoiceChip(
                    avatar: Icon(bodyTypeIcon(t), size: 18),
                    label: Text(tr(t)),
                    selected: f.bodyType == t,
                    onSelected: (v) =>
                        setState(() => f.bodyType = v ? t : null),
                  ),
              ],
            ),
          ],
          if (_isLand) ...[
            const _Title('Approval'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in approvals)
                  FilterChip(
                    label: Text(tr(a)),
                    selected: f.approvals.contains(a),
                    onSelected: (v) => setState(
                      () => v ? f.approvals.add(a) : f.approvals.remove(a),
                    ),
                  ),
              ],
            ),
            const _Title('Facing'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final x in facings)
                  FilterChip(
                    label: Text(tr(x)),
                    selected: f.facings.contains(x),
                    onSelected: (v) => setState(
                      () => v ? f.facings.add(x) : f.facings.remove(x),
                    ),
                  ),
              ],
            ),
          ] else if (f.type?.isGadget ?? false) ...[
            if (f.type == ListingType.phone) ...[
              const _Title('Storage'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final gb in storageOptions)
                    FilterChip(
                      label: Text(storageLabel(gb)),
                      selected: f.storages.contains(gb),
                      onSelected: (v) => setState(
                        () => v ? f.storages.add(gb) : f.storages.remove(gb),
                      ),
                    ),
                ],
              ),
            ],
            const _Title('Condition'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in phoneConditions)
                  FilterChip(
                    label: Text(tr(c)),
                    selected: f.conditions.contains(c),
                    onSelected: (v) => setState(
                      () => v ? f.conditions.add(c) : f.conditions.remove(c),
                    ),
                  ),
              ],
            ),
          ] else ...[
            const _Title('Fuel'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final fuel
                    in f.type == null ? fuelTypes : fuelTypesFor(f.type!))
                  FilterChip(
                    label: Text(tr(fuel)),
                    selected: f.fuels.contains(fuel),
                    onSelected: (v) => setState(
                      () => v ? f.fuels.add(fuel) : f.fuels.remove(fuel),
                    ),
                  ),
              ],
            ),
            const _Title('Transmission'),
            Wrap(
              spacing: 8,
              children: [
                for (final t in transmissions)
                  ChoiceChip(
                    label: Text(
                      tr(transmissionLabel(f.type ?? ListingType.car, t)),
                    ),
                    selected: f.transmission == t,
                    onSelected: (v) =>
                        setState(() => f.transmission = v ? t : null),
                  ),
              ],
            ),
            const _Title('Seller offers'),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: Text(tr('Exchange accepted')),
                  selected: f.exchange,
                  onSelected: (v) => setState(() => f.exchange = v),
                ),
                FilterChip(
                  label: Text(tr('Loan available')),
                  selected: f.finance,
                  onSelected: (v) => setState(() => f.finance = v),
                ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: ZColors.border)),
          ),
          child: FilledButton(
            onPressed: () => Navigator.pop(context, f),
            child: Text(tr('Show {n} results', {'n': count})),
          ),
        ),
      ),
    );
  }
}

/// Searchable list of places; returns '' for "My location".
class _PlaceSheet extends StatefulWidget {
  const _PlaceSheet({required this.places, required this.current});

  final List<String> places;
  final String? current;

  @override
  State<_PlaceSheet> createState() => _PlaceSheetState();
}

class _PlaceSheetState extends State<_PlaceSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final shown = [
      for (final p in widget.places)
        if (q.isEmpty || p.toLowerCase().contains(q)) p,
    ];
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: false,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search city or area'),
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          ListTile(
            leading: Icon(
              Icons.my_location,
              color: tintOr(Icons.my_location, ZColors.muted),
            ),
            title: Text(tr('My location')),
            trailing: widget.current == null
                ? const Icon(Icons.check_circle, color: ZColors.success)
                : null,
            onTap: () => Navigator.pop(context, ''),
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                for (final p in shown)
                  ListTile(
                    leading: Icon(
                      Icons.location_on_outlined,
                      color: tintOr(Icons.location_on_outlined, ZColors.muted),
                    ),
                    title: Text(p),
                    trailing: p == widget.current
                        ? const Icon(Icons.check_circle, color: ZColors.success)
                        : null,
                    onTap: () => Navigator.pop(context, p),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(
        tr(text),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: ZColors.primary,
        ),
      ),
    );
  }
}
