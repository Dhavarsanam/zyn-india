import '../data/dummy_data.dart';
import '../models/car.dart';
import 'format.dart';

/// Longest ad title the sell form accepts.
const maxTitleLength = 70;

/// Ready-made ad titles built from what the seller has filled in so far.
///
/// Runs on the phone (no server): it picks the details buyers search for —
/// brand, model, year, km, storage, area, approval… — and phrases them a few
/// different ways, each at most [maxTitleLength] characters. Returns an empty
/// list when there isn't enough to go on (see [titleNeeds]).
List<String> suggestTitles({
  required ListingType type,
  String? brand,
  String model = '',
  String variant = '',
  int? year,
  String? fuel,
  String? transmission,
  int? owners,
  int? km,
  String? bodyType,
  int? storageGb,
  int? ramGb,
  int? screenInches,
  String? condition,
  int? battery,
  bool hasBox = false,
  bool hasBill = false,
  int warrantyMonths = 0,
  int? areaSqft,
  String areaUnit = 'sq ft',
  String? approval,
  String? facing,
  int? roadFt,
  bool corner = false,
  bool patta = false,
  bool gated = false,
  String rentPeriod = '',
  String? city,
  String? locality,
}) {
  if (titleNeeds(
        type: type,
        brand: brand,
        model: model,
        bodyType: bodyType,
        areaSqft: areaSqft,
      ) !=
      null) {
    return const [];
  }
  final place = _clean(locality) ?? _clean(city?.split(',').first);
  final rent = rentPeriod.isEmpty
      ? ''
      : rentPeriod == 'day'
      ? 'for daily rent'
      : rentPeriod == 'year'
      ? 'for yearly rent'
      : 'for monthly rent';

  final List<List<String?>> ideas;
  if (type == ListingType.land) {
    final area = areaLabel(areaSqft!, areaUnit);
    final kind = bodyType!.toLowerCase();
    final appr = approval == null || approval == 'Not approved'
        ? null
        : approval.replaceAll(' approved', '');
    ideas = [
      [area, appr, kind, rent, place == null ? null : 'in $place'],
      [
        '$area $kind${place == null ? '' : ', $place'}',
        if (facing != null) '$facing facing',
        if (roadFt != null) '$roadFt ft road',
        rent,
      ],
      [
        if (corner) 'Corner',
        appr == null ? null : '$appr approved',
        kind,
        '–',
        area,
        ',',
        if (patta) 'patta ready',
        ',',
        if (gated) 'gated layout',
        rent,
      ],
    ];
  } else {
    final name = [
      brand,
      model.trim(),
      variant.trim(),
    ].where((s) => s != null && s.isNotEmpty).join(' ');
    if (type.isVehicle) {
      const ordinals = ['1st', '2nd', '3rd', '4th+'];
      final ownerText = owners == null
          ? null
          : '${ordinals[(owners - 1).clamp(0, 3)]} owner';
      final kmText = km == null || km == 0 ? null : formatKm(km);
      final gear = transmission == null
          ? null
          : transmissionLabel(type, transmission);
      ideas = [
        [year?.toString(), name, rent, '–', fuel, ',', gear],
        [name, year?.toString(), ',', ownerText, ',', kmText, rent],
        [
          rent.isEmpty ? 'Well maintained' : null,
          year?.toString(),
          name,
          rent,
          if (place != null) 'in $place',
        ],
      ];
    } else {
      final storage = storageGb == null ? null : storageLabel(storageGb);
      final ram = ramGb == null ? null : '$ramGb GB RAM';
      final screen = screenInches == null ? null : '$screenInches"';
      final extras = [
        if (hasBox && hasBill)
          'box & bill'
        else if (hasBox)
          'with box'
        else if (hasBill)
          'with bill',
        if (warrantyMonths > 0) 'in warranty',
      ].join(', ');
      final batteryText = battery == null ? null : '$battery% battery';
      ideas = [
        [name, screen, storage, '–', condition],
        [name, storage, ram, ',', batteryText, ',', extras],
        [
          condition,
          name,
          screen,
          if (type == ListingType.electronics) bodyType?.toLowerCase(),
          if (place != null) 'in $place',
        ],
      ];
    }
  }

  final out = <String>[];
  for (final words in ideas) {
    final t = _fit(words);
    if (t.length >= 10 && !out.contains(t)) out.add(t);
  }
  return out;
}

/// What the seller still has to fill in before titles can be suggested, or
/// null when there's enough.
String? titleNeeds({
  required ListingType type,
  String? brand,
  String model = '',
  String? bodyType,
  int? areaSqft,
}) {
  if (type == ListingType.land) {
    return bodyType == null || areaSqft == null
        ? 'Add the land type and plot area first'
        : null;
  }
  return brand == null || model.trim().isEmpty
      ? 'Add the brand and model first'
      : null;
}

String? _clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

/// Joins the parts into one title, dropping empty parts and dangling
/// separators, then drops trailing parts until it fits [maxTitleLength].
String _fit(List<String?> words) {
  var parts = [
    for (final w in words)
      if (w != null && w.trim().isNotEmpty) w.trim(),
  ];
  bool isSep(String w) => w == ',' || w == '–';
  String join(List<String> p) {
    // Separators are whole tokens: drop any at the start, end, or right
    // after another one (so a missing detail never leaves ", ," behind).
    final kept = <String>[];
    for (final w in p) {
      if (isSep(w) && (kept.isEmpty || isSep(kept.last))) continue;
      kept.add(w);
    }
    while (kept.isNotEmpty && isSep(kept.last)) {
      kept.removeLast();
    }
    final b = StringBuffer();
    for (final w in kept) {
      if (w == ',') {
        b.write(',');
        continue;
      }
      if (b.isNotEmpty) b.write(' ');
      b.write(w);
    }
    final s = b.toString();
    return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
  }

  var s = join(parts);
  while (s.length > maxTitleLength && parts.length > 1) {
    parts = parts.sublist(0, parts.length - 1);
    s = join(parts);
  }
  return s.length > maxTitleLength
      ? s.substring(0, maxTitleLength).trimRight()
      : s;
}
