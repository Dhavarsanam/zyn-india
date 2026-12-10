import 'package:flutter/material.dart';

import '../models/car.dart';
import '../state/app_state.dart';
import '../data/dummy_data.dart';
import '../l10n/tr.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'car_image.dart';
import 'common.dart';
import 'premium.dart';

/// OLX-style grid tile used on the home feed.
class CarGridCard extends StatelessWidget {
  const CarGridCard({super.key, required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Material(
        color: ZColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ZColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openCar(context, car),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 132,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CarImage(car: car),
                    if (car.isRent)
                      Positioned(
                        top: 8,
                        left: 0,
                        child: RentTag(type: car.type),
                      ),
                    if (AppScope.of(context).isFeatured(car))
                      Positioned(
                        left: 0,
                        bottom: 8,
                        child: const FeaturedTag(),
                      ),
                    Positioned(top: 6, right: 6, child: FavButton(car: car)),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        priceText(car),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: ZColors.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        cardSpecs(car),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: ZColors.muted),
                      ),
                      const SizedBox(height: 4),
                      Flexible(
                        child: Text(
                          car.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: ZColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        locationWithDistance(context, car).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: ZColors.muted),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        timeAgo(car.postedAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10, color: ZColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal card used in search results and favourites.
class CarListCard extends StatelessWidget {
  const CarListCard({super.key, required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: PressScale(
        child: Material(
          color: ZColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: ZColors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openCar(context, car),
            child: SizedBox(
              height: 128,
              child: Row(
                children: [
                  SizedBox(
                    width: 140,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CarImage(car: car),
                        if (car.isRent)
                          Positioned(
                            top: 8,
                            left: 0,
                            child: RentTag(type: car.type),
                          ),
                        if (AppScope.of(context).isFeatured(car))
                          const Positioned(
                            left: 0,
                            bottom: 8,
                            child: FeaturedTag(),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  priceText(car),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: ZColors.primary,
                                  ),
                                ),
                              ),
                              FavButton(car: car, background: false),
                            ],
                          ),
                          Text(
                            car.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              color: ZColors.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            cardSpecs(car, long: true),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: ZColors.muted,
                            ),
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: tintOr(
                                  Icons.location_on_outlined,
                                  ZColors.muted,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  locationWithDistance(context, car),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: ZColors.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  timeAgo(car.postedAt),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: ZColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One-line specs under the price: "2019 - 38,500 km" for vehicles,
/// "128 GB • 6 GB RAM • Like new" for phones, "1,200 sq ft • DTCP approved"
/// for land.
String cardSpecs(Car car, {bool long = false}) {
  if (car.isLand) {
    return [
      if (car.areaSqft case final a?) areaLabel(a, car.areaUnit),
      if (car.approval.isNotEmpty && car.approval != 'Not approved')
        tr(car.approval)
      else
        tr(car.bodyType),
      if (long && car.facing.isNotEmpty)
        tr('{dir} facing', {'dir': tr(car.facing)}),
    ].join(' • ');
  }
  if (car.isGadget) {
    return [
      if (car.isElectronics) tr(car.bodyType),
      if (car.screenInches case final inch?) '$inch"',
      if (car.storageGb case final gb?) storageLabel(gb),
      if (long && car.ramGb != null) tr('{n} GB RAM', {'n': car.ramGb}),
      if (car.condition.isNotEmpty) tr(car.condition),
    ].join(' • ');
  }
  // Year and km don't matter when renting; show fuel and gearbox instead.
  if (car.isRent) {
    return [
      tr(car.fuel),
      tr(transmissionLabel(car.type, car.transmission)),
    ].join(' • ');
  }
  final base = '${car.year} - ${formatKm(car.kmDriven)}';
  return long ? '$base - ${tr(car.fuel)}' : base;
}
