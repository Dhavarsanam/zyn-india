import 'package:latlong2/latlong.dart';

import '../data/locations.dart';
import 'car.dart';
import '../l10n/tr.dart';

enum SortBy {
  newest('Date Published'),
  priceLow('Price: Low to High'),
  priceHigh('Price: High to Low'),
  kmLow('KM Driven: Low to High'),
  rateLow('Price per sq ft: Low to High'),
  nearest('Distance: Nearest first');

  const SortBy(this.label);
  final String label;

  /// Sort options that make sense for a category (null = everything).
  static List<SortBy> forType(ListingType? t) => [
    for (final s in values)
      if (switch (s) {
        kmLow => t == null || t.isVehicle,
        rateLow => t == ListingType.land,
        _ => true,
      })
        s,
  ];
}

class CarFilter {
  /// "No upper price limit".
  static const maxPriceLimit = 1000000000000;

  /// Old saved searches used ₹50 L to mean "no limit".
  static const _legacyNoLimit = 5000000;

  /// Top of the budget slider: ₹5 Cr when land is included, else ₹50 L.
  static int sliderMaxFor(ListingType? t) =>
      t == null || t == ListingType.land ? 50000000 : 5000000;
  static const minYearLimit = 2008;
  static final maxYearLimit = DateTime.now().year;

  CarFilter({
    this.type,
    this.query = '',
    Set<String>? brands,
    this.bodyType,
    Set<String>? fuels,
    this.transmission,
    this.minPrice = 0,
    this.maxPrice = maxPriceLimit,
    int? minYear,
    int? maxYear,
    this.sort = SortBy.newest,
    Set<int>? storages,
    Set<String>? conditions,
    Set<String>? approvals,
    Set<String>? facings,
    this.forRent,
    this.nearPlace,
    this.radiusKm,
    this.exchange = false,
    this.finance = false,
  }) : brands = brands ?? {},
       approvals = approvals ?? {},
       facings = facings ?? {},
       fuels = fuels ?? {},
       storages = storages ?? {},
       conditions = conditions ?? {},
       minYear = minYear ?? minYearLimit,
       maxYear = maxYear ?? maxYearLimit;

  /// Cars, bikes, phones, or everything (null).
  ListingType? type;
  String query;
  Set<String> brands;
  String? bodyType;
  Set<String> fuels;
  String? transmission;
  int minPrice;
  int maxPrice;
  int minYear;
  int maxYear;
  SortBy sort;

  /// Phones only: storage sizes in GB and conditions.
  Set<int> storages;
  Set<String> conditions;

  /// Land only: approval authorities and plot facings.
  Set<String> approvals;
  Set<String> facings;

  /// null = buy and rent, false = for sale only, true = rent only.
  bool? forRent;

  /// Centre of the distance filter: a city or locality ("Anna Nagar,
  /// Chennai"), or null for the user's own location (GPS or city).
  String? nearPlace;

  /// Only ads within this many km of the centre; null = anywhere.
  int? radiusKm;

  /// Vehicles: only ads that take an exchange / offer a loan.
  bool exchange;
  bool finance;

  /// Distance steps offered in the filter (null = anywhere).
  static const radiusSteps = <int?>[2, 5, 10, 25, 50, 100, 200, null];

  /// Where distances are measured from, given the user's [myLocation].
  LatLng? centre(LatLng? myLocation) =>
      nearPlace == null ? myLocation : locate(nearPlace!)?.point;

  CarFilter copy() => CarFilter(
    type: type,
    query: query,
    brands: {...brands},
    bodyType: bodyType,
    fuels: {...fuels},
    transmission: transmission,
    minPrice: minPrice,
    maxPrice: maxPrice,
    minYear: minYear,
    maxYear: maxYear,
    sort: sort,
    storages: {...storages},
    conditions: {...conditions},
    approvals: {...approvals},
    facings: {...facings},
    forRent: forRent,
    nearPlace: nearPlace,
    radiusKm: radiusKm,
    exchange: exchange,
    finance: finance,
  );

  int get activeCount {
    var n = 0;
    if (brands.isNotEmpty) n++;
    if (bodyType != null) n++;
    if (fuels.isNotEmpty) n++;
    if (transmission != null) n++;
    if (minPrice > 0 || maxPrice < maxPriceLimit) n++;
    if (minYear > minYearLimit || maxYear < maxYearLimit) n++;
    if (storages.isNotEmpty) n++;
    if (conditions.isNotEmpty) n++;
    if (approvals.isNotEmpty) n++;
    if (facings.isNotEmpty) n++;
    if (forRent != null) n++;
    if (radiusKm != null) n++;
    if (exchange) n++;
    if (finance) n++;
    return n;
  }

  /// [origin] is the user's location, used when [nearPlace] is null.
  bool matches(Car c, {LatLng? origin}) {
    if (type != null && c.type != type) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final hay =
          '${c.title} ${c.brand} ${c.model} ${c.bodyType} ${c.fuel} ${c.location} ${c.sellerName}'
              .toLowerCase();
      if (!q.split(RegExp(r'\s+')).every(hay.contains)) return false;
    }
    if (brands.isNotEmpty && !brands.contains(c.brand)) return false;
    if (bodyType != null && c.bodyType != bodyType) return false;
    if (fuels.isNotEmpty && !fuels.contains(c.fuel)) return false;
    if (transmission != null && c.transmission != transmission) return false;
    if (c.price < minPrice) return false;
    if (maxPrice < maxPriceLimit && c.price > maxPrice) return false;
    if (c.year < minYear || c.year > maxYear) return false;
    if (storages.isNotEmpty && !storages.contains(c.storageGb)) return false;
    if (conditions.isNotEmpty && !conditions.contains(c.condition)) {
      return false;
    }
    if (approvals.isNotEmpty && !approvals.contains(c.approval)) return false;
    if (facings.isNotEmpty && !facings.contains(c.facing)) return false;
    if (forRent != null && c.isRent != forRent) return false;
    if (exchange && !c.exchange) return false;
    if (finance && !c.finance) return false;
    if (radiusKm case final km?) {
      final from = centre(origin);
      final at = locate(c.location)?.point;
      // Ads with an unknown place can't be shown as "within" a range.
      if (from != null && (at == null || distanceKm(from, at) > km)) {
        return false;
      }
    }
    return true;
  }

  /// [origin] is needed for [SortBy.nearest]; cars with unknown locations go last.
  List<Car> apply(Iterable<Car> cars, {LatLng? origin}) {
    final list = cars.where((c) => matches(c, origin: origin)).toList();
    switch (sort) {
      case SortBy.newest:
        list.sort((a, b) => b.postedAt.compareTo(a.postedAt));
      case SortBy.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case SortBy.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SortBy.kmLow:
        list.sort((a, b) => a.kmDriven.compareTo(b.kmDriven));
      case SortBy.rateLow:
        int r(Car c) => c.pricePerSqft ?? 1 << 50;
        list.sort((a, b) => r(a).compareTo(r(b)));
      case SortBy.nearest:
        final from = centre(origin);
        double d(Car c) {
          final p = locate(c.location)?.point;
          return from == null || p == null
              ? double.infinity
              : distanceKm(from, p);
        }
        list.sort((a, b) => d(a).compareTo(d(b)));
    }
    return list;
  }
}

extension CarFilterJson on CarFilter {
  Map<String, dynamic> toJson() => {
    'type': type?.name,
    'query': query,
    'brands': [...brands],
    'bodyType': bodyType,
    'fuels': [...fuels],
    'transmission': transmission,
    'minPrice': minPrice,
    'maxPrice': maxPrice,
    'minYear': minYear,
    'maxYear': maxYear,
    'sort': sort.name,
    'storages': [...storages],
    'conditions': [...conditions],
    'approvals': [...approvals],
    'facings': [...facings],
    'forRent': forRent,
    'nearPlace': nearPlace,
    'radiusKm': radiusKm,
    'exchange': exchange,
    'finance': finance,
  };

  /// Short human description, e.g. "Hyundai · Diesel · Under ₹ 10 L".
  String summary(String Function(int) lakh) {
    final parts = <String>[
      if (type case final t?) tr(t.plural),
      if (query.trim().isNotEmpty) '"${query.trim()}"',
      ...brands,
      if (bodyType case final b?) tr(b),
      for (final f in fuels) tr(f),
      if (transmission case final t?) tr(t),
      for (final gb in storages) gb >= 1024 ? '${gb ~/ 1024} TB' : '$gb GB',
      for (final c in conditions) tr(c),
      for (final a in approvals) tr(a),
      for (final x in facings) tr('{dir} facing', {'dir': tr(x)}),
      if (forRent case final r?) r ? tr('For rent') : tr('For sale'),
      if (exchange) tr('Exchange accepted'),
      if (finance) tr('Loan available'),
      if (radiusKm case final km?)
        nearPlace == null
            ? tr('Within {km} km', {'km': km})
            : tr('Within {km} km of {place}', {
                'km': km,
                'place': nearPlace!.split(',').first,
              }),
      if (minPrice > 0 && maxPrice < CarFilter.maxPriceLimit)
        '${lakh(minPrice)} – ${lakh(maxPrice)}'
      else if (maxPrice < CarFilter.maxPriceLimit)
        tr('Under {price}', {'price': lakh(maxPrice)})
      else if (minPrice > 0)
        tr('Above {price}', {'price': lakh(minPrice)}),
      if (minYear > CarFilter.minYearLimit || maxYear < CarFilter.maxYearLimit)
        '$minYear – $maxYear',
    ];
    return parts.isEmpty ? tr('All cars') : parts.join(' · ');
  }
}

CarFilter carFilterFromJson(Map<String, dynamic> j) => CarFilter(
  type: ListingType.values.asNameMap()[j['type']],
  query: j['query'] as String? ?? '',
  brands: {...?(j['brands'] as List?)?.cast<String>()},
  // Cars no longer have a body type to pick; ignore it in old saves.
  bodyType: j['type'] == 'car' ? null : j['bodyType'] as String?,
  fuels: {...?(j['fuels'] as List?)?.cast<String>()},
  transmission: j['transmission'] as String?,
  minPrice: j['minPrice'] as int? ?? 0,
  maxPrice: switch (j['maxPrice'] as int?) {
    null || CarFilter._legacyNoLimit => CarFilter.maxPriceLimit,
    final int v => v,
  },
  minYear: j['minYear'] as int?,
  maxYear: j['maxYear'] as int?,
  sort: SortBy.values.asNameMap()[j['sort']] ?? SortBy.newest,
  storages: {...?(j['storages'] as List?)?.cast<int>()},
  conditions: {...?(j['conditions'] as List?)?.cast<String>()},
  approvals: {...?(j['approvals'] as List?)?.cast<String>()},
  facings: {...?(j['facings'] as List?)?.cast<String>()},
  forRent: j['forRent'] as bool?,
  nearPlace: j['nearPlace'] as String?,
  radiusKm: j['radiusKm'] as int?,
  exchange: j['exchange'] as bool? ?? false,
  finance: j['finance'] as bool? ?? false,
);

class SavedSearch {
  SavedSearch({
    required this.id,
    required this.name,
    required this.filter,
    DateTime? lastSeen,
  }) : lastSeen = lastSeen ?? DateTime.now();

  final String id;
  String name;
  final CarFilter filter;

  /// Ads posted after this count as "new" for this search.
  DateTime lastSeen;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'filter': filter.toJson(),
    'lastSeen': lastSeen.toIso8601String(),
  };

  factory SavedSearch.fromJson(Map<String, dynamic> j) => SavedSearch(
    id: j['id'] as String,
    name: j['name'] as String,
    filter: carFilterFromJson(j['filter'] as Map<String, dynamic>),
    lastSeen: DateTime.parse(j['lastSeen'] as String),
  );
}
