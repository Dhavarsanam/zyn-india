import 'package:flutter/material.dart';

import 'premium.dart';

import '../data/stock_photos.dart';
import '../models/car.dart';
import '../services/photo_service.dart';
import '../l10n/tr.dart';

/// Shows the car's real photo at [index]; sample listings without photos get
/// a generated placeholder (front, side, interior, ...).
class CarImage extends StatelessWidget {
  const CarImage({
    super.key,
    required this.car,
    this.index = 0,
    this.showLabel = false,
  });

  final Car car;
  final int index;
  final bool showLabel;

  static const views = [
    (Icons.directions_car_filled, 'Front view'),
    (Icons.time_to_leave, 'Side view'),
    (Icons.event_seat, 'Interior'),
    (Icons.speed, 'Dashboard'),
    (Icons.settings_suggest, 'Engine bay'),
    (Icons.tire_repair, 'Tyres'),
  ];

  static const bikeViews = [
    (Icons.two_wheeler, 'Side view'),
    (Icons.sports_motorsports_outlined, 'Front view'),
    (Icons.speed, 'Dashboard'),
    (Icons.settings_suggest, 'Engine bay'),
    (Icons.tire_repair, 'Tyres'),
  ];

  static const phoneViews = [
    (Icons.smartphone, 'Front view'),
    (Icons.phone_android, 'Back view'),
    (Icons.battery_full, 'Battery'),
    (Icons.inventory_2_outlined, 'Box & accessories'),
  ];

  static const electronicsViews = [
    (Icons.devices_other, 'Front view'),
    (Icons.cable, 'Accessories'),
    (Icons.inventory_2_outlined, 'Box & accessories'),
  ];

  static const landViews = [
    (Icons.landscape, 'Plot view'),
    (Icons.add_road, 'Road access'),
    (Icons.map_outlined, 'Location'),
  ];

  static const _aligns = [
    (Alignment.topLeft, Alignment.bottomRight),
    (Alignment.topRight, Alignment.bottomLeft),
    (Alignment.topCenter, Alignment.bottomCenter),
    (Alignment.centerLeft, Alignment.centerRight),
  ];

  @override
  Widget build(BuildContext context) {
    if (index < car.photos.length) {
      return LocalPhoto(path: car.photos[index], fallback: _placeholder());
    }
    return _placeholder();
  }

  /// Brand, or the land type for plots (which have no brand).
  String get _name => car.isLand ? tr(car.bodyType) : car.brand;

  Widget _placeholder() {
    final list = switch (car.type) {
      ListingType.car => views,
      ListingType.bike => bikeViews,
      ListingType.phone => phoneViews,
      ListingType.electronics => electronicsViews,
      ListingType.land => landViews,
    };
    final view = list[index % list.length];
    final align = _aligns[index % _aligns.length];
    final base = car.color;

    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight.isFinite ? c.maxHeight : 160.0;
        final w = c.maxWidth.isFinite ? c.maxWidth : 160.0;
        final icon = (h < w ? h : w) * 0.45;

        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: align.$1,
              end: align.$2,
              colors: [
                Color.lerp(base, Colors.white, 0.35)!,
                base,
                Color.lerp(base, Colors.black, 0.45)!,
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: -icon * 0.3,
                bottom: -icon * 0.3,
                child: Icon(
                  view.$1,
                  size: icon * 1.8,
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
              Center(
                child: Icon(
                  view.$1,
                  size: icon,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
              if (h > 40)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 6,
                  child: Text(
                    showLabel
                        ? '${_name.toUpperCase()}  •  ${tr(view.$2)}'
                        : _name.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: h > 200 ? 13 : 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// A photo stored on the device (or a blob URL on web), cover-fitted.
class LocalPhoto extends StatelessWidget {
  const LocalPhoto({
    super.key,
    required this.path,
    this.fallback,
    this.fit = BoxFit.cover,
  });

  final String path;
  final Widget? fallback;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: PhotoService.provider(path),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      // While the photo downloads, the placeholder shimmers; then the
      // photo fades in over it.
      frameBuilder: (_, child, frame, sync) {
        if (sync) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (frame == null && fallback != null) Shimmer(child: fallback!),
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
              child: child,
            ),
          ],
        );
      },
      errorBuilder: (_, _, _) =>
          fallback ??
          const ColoredBox(
            color: Color(0xFFE0E0E0),
            child: Center(child: Icon(Icons.broken_image_outlined)),
          ),
    );
  }
}

/// "📷 Author · Licence" overlay for stock photos; nothing for own photos.
class PhotoCreditLabel extends StatelessWidget {
  const PhotoCreditLabel({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final credit = photoCredit(url);
    if (credit == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          '📷 ${credit.author} · ${credit.license} · Wikimedia Commons',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
      ),
    );
  }
}
