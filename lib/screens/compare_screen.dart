import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../models/car.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/calculators.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import '../l10n/tr.dart';

class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cars = state.compareCars;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Compare cars')),
        actions: [
          if (cars.isNotEmpty)
            TextButton(onPressed: state.clearCompare, child: Text(tr('Clear'))),
        ],
      ),
      body: cars.isEmpty
          ? EmptyState(
              icon: Icons.compare_arrows,
              title: tr('Nothing to compare yet'),
              message: tr(
                'Open any car and tap "Add to compare". You can compare up to {n} cars.',
                {'n': AppState.maxCompare},
              ),
              actionLabel: tr('Browse cars'),
              onAction: () {
                state.setTab(0);
                Navigator.popUntil(context, (r) => r.isFirst);
              },
            )
          : _CompareTable(cars: cars),
    );
  }
}

class _CompareTable extends StatelessWidget {
  const _CompareTable({required this.cars});

  final List<Car> cars;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final lowestPrice = cars
        .map((c) => c.price)
        .reduce((a, b) => a < b ? a : b);
    // Rentals have no year / km to compare.
    final sale = cars.where((c) => !c.isRent);
    final lowestKm = sale
        .map((c) => c.kmDriven)
        .fold<int?>(null, (a, b) => a == null || b < a ? b : a);
    final newest = sale
        .map((c) => c.year)
        .fold<int?>(null, (a, b) => a == null || b > a ? b : a);
    final rates = [for (final c in cars) ?c.pricePerSqft];
    final lowestRate = rates.isEmpty
        ? null
        : rates.reduce((a, b) => a < b ? a : b);
    final largest = [
      for (final c in cars) c.areaSqft ?? 0,
    ].reduce((a, b) => a > b ? a : b);

    // Vehicle-only / phone-only values show "—" for the other kind.
    String Function(Car) vehicle(String Function(Car) f) =>
        (c) => c.isVehicle ? f(c) : '—';
    String Function(Car) phone(String Function(Car) f) =>
        (c) => c.isGadget ? f(c) : '—';
    String Function(Car) land(String Function(Car) f) =>
        (c) => c.isLand ? f(c) : '—';

    final rows = <(String, String Function(Car), bool Function(Car)?)>[
      ('Price', (c) => priceText(c), (c) => c.price == lowestPrice),
      (
        'EMI (20% down, 10.5%, 5 yrs)',
        vehicle(
          (c) => tr('{amount}/mo', {
            'amount': formatPrice(
              emi(
                principal: (c.price * 0.8).round(),
                annualRate: 10.5,
                months: 60,
              ),
            ),
          }),
        ),
        null,
      ),
      (
        'Plot area',
        land(
          (c) => c.areaSqft == null ? '—' : areaLabel(c.areaSqft!, c.areaUnit),
        ),
        (c) => c.isLand && c.areaSqft == largest,
      ),
      (
        'Price per sq ft',
        land(
          (c) => c.pricePerSqft == null ? '—' : formatPrice(c.pricePerSqft!),
        ),
        (c) => c.isLand && c.pricePerSqft == lowestRate,
      ),
      (
        'Approval',
        land((c) => c.approval.isEmpty ? '—' : tr(c.approval)),
        null,
      ),
      ('Facing', land((c) => c.facing.isEmpty ? '—' : tr(c.facing)), null),
      (
        'Road width',
        land((c) => c.roadWidthFt == null ? '—' : '${c.roadWidthFt} ft'),
        null,
      ),
      ('Corner plot', land((c) => c.cornerPlot ? tr('Yes') : tr('No')), null),
      ('Patta / Chitta', land((c) => c.patta ? tr('Yes') : tr('No')), null),
      (
        'Year',
        (c) => c.isLand || c.isRent ? '—' : '${c.year}',
        (c) => !c.isLand && !c.isRent && c.year == newest,
      ),
      (
        'KM driven',
        vehicle((c) => c.isRent ? '—' : formatKm(c.kmDriven)),
        (c) => c.isVehicle && !c.isRent && c.kmDriven == lowestKm,
      ),
      ('Fuel', vehicle((c) => tr(c.fuel)), null),
      (
        'Transmission',
        vehicle((c) => tr(transmissionLabel(c.type, c.transmission))),
        null,
      ),
      ('Engine', (c) => c.engineCc == null ? '—' : '${c.engineCc} cc', null),
      (
        'Owners',
        vehicle((c) => tr(c.ownerLabel)),
        (c) => c.isVehicle && c.owners == 1,
      ),
      (
        'Screen size',
        phone((c) => c.screenInches == null ? '—' : '${c.screenInches}"'),
        null,
      ),
      (
        'Storage',
        phone((c) => c.storageGb == null ? '—' : storageLabel(c.storageGb!)),
        null,
      ),
      ('RAM', phone((c) => c.ramGb == null ? '—' : '${c.ramGb} GB'), null),
      (
        'Condition',
        phone((c) => c.condition.isEmpty ? '—' : tr(c.condition)),
        null,
      ),
      (
        'Battery health',
        phone((c) => c.batteryHealth == null ? '—' : '${c.batteryHealth}%'),
        null,
      ),
      ('Original box', phone((c) => c.hasBox ? tr('Yes') : tr('No')), null),
      (
        'Warranty',
        phone(
          (c) => c.warrantyMonths == 0
              ? tr('No warranty')
              : tr('{n} months left', {'n': c.warrantyMonths}),
        ),
        null,
      ),
      (
        'Type',
        (c) => c.type == ListingType.car || c.bodyType.isEmpty
            ? '—'
            : tr(c.bodyType),
        null,
      ),
      ('Colour', (c) => c.colour.isEmpty ? '—' : tr(c.colour), null),
      (
        'Insurance',
        vehicle((c) => c.insurance.isEmpty ? '—' : tr(c.insurance)),
        null,
      ),
      (
        'Registration',
        vehicle((c) => c.registration.isEmpty ? '—' : c.registration),
        null,
      ),
      ('Seller', (c) => tr(c.sellerType), null),
      ('Location', (c) => c.location, null),
    ];
    // Hide rows that don't apply to any of the compared items.
    final visible = [
      for (final r in rows)
        if (cars.any((c) => r.$2(c) != '—')) r,
    ];

    const labelWidth = 110.0;
    final colWidth =
        ((MediaQuery.sizeOf(context).width - labelWidth - 16) / cars.length)
            .clamp(120.0, 200.0);

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: labelWidth),
                for (final c in cars)
                  SizedBox(
                    width: colWidth,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              GestureDetector(
                                onTap: () => openCar(context, c),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: SizedBox(
                                    height: 80,
                                    width: double.infinity,
                                    child: CarImage(car: c),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () => state.toggleCompare(c),
                                  child: const CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Colors.black54,
                                    child: Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            c.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (i, r) in visible.indexed)
              Container(
                color: i.isEven ? ZColors.bg : ZColors.card,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: labelWidth,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          tr(r.$1),
                          style: TextStyle(fontSize: 12, color: ZColors.muted),
                        ),
                      ),
                    ),
                    for (final c in cars)
                      SizedBox(
                        width: colWidth,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.$2(c),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (cars.length > 1 && (r.$3?.call(c) ?? false))
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: ZColors.success,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                children: [
                  Icon(Icons.check_circle, size: 14, color: ZColors.success),
                  SizedBox(width: 4),
                  Text(
                    tr('Best in this comparison'),
                    style: TextStyle(fontSize: 12, color: ZColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
