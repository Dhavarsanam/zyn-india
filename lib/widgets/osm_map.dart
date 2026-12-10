import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../data/locations.dart';
import '../models/car.dart';
import '../services/launcher.dart';
import '../theme.dart';
import '../utils/format.dart';
import 'car_cards.dart';
import 'car_image.dart';
import 'common.dart';
import '../l10n/tr.dart';

/// OpenStreetMap tiles. The OSM tile policy requires a real user agent and
/// visible attribution.
TileLayer osmTiles() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'com.zynindia.app',
  maxNativeZoom: 19,
);

Widget osmAttribution() => RichAttributionWidget(
  attributions: [
    TextSourceAttribution(
      'OpenStreetMap contributors',
      onTap: () => Launcher.openUrl('https://www.openstreetmap.org/copyright'),
    ),
  ],
);

Future<void> openInOsm(LatLng p) => Launcher.openUrl(
  'https://www.openstreetmap.org/?mlat=${p.latitude}&mlon=${p.longitude}'
  '#map=15/${p.latitude}/${p.longitude}',
);

/// Small map on the car detail page: an area circle, not an exact address.
class CarLocationMap extends StatelessWidget {
  const CarLocationMap({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final loc = locate(location);
    if (loc == null) {
      return Text(location, style: TextStyle(color: ZColors.muted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 180,
            child: Stack(
              children: [
                _AreaMap(
                  point: loc.point,
                  exact: loc.exactArea,
                  interactive: false,
                ),
                // Tap anywhere to open the full-screen map.
                Positioned.fill(
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _FullMapScreen(
                            location: location,
                            point: loc.point,
                            exact: loc.exactArea,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.open_in_full,
                      size: 16,
                      color: ZColors.brand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          loc.exactArea
              ? tr(
                  'Approximate area — the exact address is shared by the seller.',
                )
              : tr('Showing the city — the seller hasn\'t set a locality.'),
          style: TextStyle(fontSize: 11, color: ZColors.muted),
        ),
      ],
    );
  }
}

class _AreaMap extends StatelessWidget {
  const _AreaMap({
    required this.point,
    required this.exact,
    required this.interactive,
  });

  final LatLng point;
  final bool exact;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: point,
        initialZoom: exact ? 14 : 11,
        minZoom: 4,
        maxZoom: 18,
        interactionOptions: InteractionOptions(
          flags: interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        osmTiles(),
        CircleLayer(
          circles: [
            CircleMarker(
              point: point,
              radius: exact ? 900 : 5000,
              useRadiusInMeter: true,
              color: ZColors.teal.withValues(alpha: 0.25),
              borderColor: ZColors.brand,
              borderStrokeWidth: 2,
            ),
          ],
        ),
        osmAttribution(),
      ],
    );
  }
}

class _FullMapScreen extends StatelessWidget {
  const _FullMapScreen({
    required this.location,
    required this.point,
    required this.exact,
  });

  final String location;
  final LatLng point;
  final bool exact;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(location)),
      body: _AreaMap(point: point, exact: exact, interactive: true),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openInOsm(point),
                  icon: Icon(
                    Icons.public,
                    color: tintOr(Icons.public, ZColors.primary),
                  ),
                  label: Text(tr('OpenStreetMap')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Launcher.openMap(location),
                  icon: Icon(
                    Icons.directions,
                    color: tintOr(Icons.directions, ZColors.primary),
                  ),
                  label: Text(tr('Directions')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// All the given cars as price pins. Cars in the same locality are spread
/// out slightly so every pin stays tappable.
class CarsMapView extends StatefulWidget {
  const CarsMapView({super.key, required this.cars});

  final List<Car> cars;

  @override
  State<CarsMapView> createState() => _CarsMapViewState();
}

class _CarsMapViewState extends State<CarsMapView> {
  Car? _selected;

  List<(Car, LatLng)> get _pins {
    final seen = <String, int>{};
    return [
      for (final c in widget.cars)
        if (locate(c.location) case final loc?)
          () {
            final n = seen.update(
              '${loc.point.latitude},${loc.point.longitude}',
              (v) => v + 1,
              ifAbsent: () => 0,
            );
            // Nudge duplicates ~250 m apart in a small spiral.
            final d = 0.0025 * n;
            final p = LatLng(
              loc.point.latitude + d * (n.isEven ? 1 : -1),
              loc.point.longitude + d,
            );
            return (c, p);
          }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final pins = _pins;
    if (pins.isEmpty) {
      return EmptyState(
        icon: Icons.map_outlined,
        title: tr('Nothing to show on the map'),
        message: tr('None of these ads have a known location.'),
      );
    }
    final points = [for (final p in pins) p.$2];
    final selected = _selected;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCameraFit: points.length == 1
                ? null
                : CameraFit.coordinates(
                    coordinates: points,
                    padding: const EdgeInsets.fromLTRB(48, 48, 48, 160),
                    maxZoom: 14,
                  ),
            initialCenter: points.first,
            initialZoom: 13,
            minZoom: 4,
            maxZoom: 18,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, _) => setState(() => _selected = null),
          ),
          children: [
            osmTiles(),
            MarkerLayer(
              markers: [
                for (final (car, point) in pins)
                  Marker(
                    point: point,
                    width: 84,
                    height: 34,
                    child: GestureDetector(
                      onTap: () => setState(() => _selected = car),
                      child: _PricePin(
                        car: car,
                        selected: selected?.id == car.id,
                      ),
                    ),
                  ),
              ],
            ),
            osmAttribution(),
          ],
        ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 36,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              clipBehavior: Clip.antiAlias,
              color: ZColors.card,
              child: InkWell(
                onTap: () => openCar(context, selected),
                child: SizedBox(
                  height: 96,
                  child: Row(
                    children: [
                      SizedBox(width: 120, child: CarImage(car: selected)),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                priceText(selected),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                selected.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${cardSpecs(selected)} • ${selected.location}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ZColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PricePin extends StatelessWidget {
  const _PricePin({required this.car, required this.selected});

  final Car car;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? ZColors.teal : ZColors.brand,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
            ),
          ],
        ),
        child: Text(
          priceText(car, short: true),
          maxLines: 1,
          style: TextStyle(
            color: selected ? ZColors.brand : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
