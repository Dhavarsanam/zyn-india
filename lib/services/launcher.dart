import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/car.dart';
import '../utils/format.dart';
import '../widgets/car_cards.dart';

/// Opens the phone dialer, Google Maps and the system share sheet.
class Launcher {
  Launcher._();

  static Future<bool> call(String phone) =>
      launchUrl(Uri(scheme: 'tel', path: '+91$phone'));

  static Future<bool> whatsApp(String phone, String text) => launchUrl(
    Uri.https('wa.me', '/91$phone', {'text': text}),
    mode: LaunchMode.externalApplication,
  );

  static Future<bool> openUrl(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  static Future<bool> openMap(String place) => launchUrl(
    Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': place}),
    mode: LaunchMode.externalApplication,
  );

  static Future<void> shareCar(BuildContext context, Car car) {
    final box = context.findRenderObject() as RenderBox?;
    final lines = [
      '🚗 ${car.title}',
      '💰 ${priceText(car)}',
      car.isVehicle && !car.isRent
          ? '📅 ${car.year}  •  ${formatKm(car.kmDriven)}  •  ${car.fuel}  •  ${car.transmission}'
          : '📋 ${cardSpecs(car, long: true)}',
      '📍 ${car.location}',
      '',
      'Shared from ZYN — Buy & Sell',
    ];
    return SharePlus.instance.share(
      ShareParams(
        text: lines.join('\n'),
        subject: car.title,
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }
}
