import 'package:flutter/material.dart';

import '../data/dummy_data.dart';
import '../data/brand_logos.dart';
import '../data/stock_photos.dart';
import '../services/launcher.dart';
import '../theme.dart';
import '../widgets/car_image.dart';
import '../l10n/tr.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _safety = [
    'Never pay or transfer money before you see the car and documents.',
    'Meet in a busy, public place during the day.',
    'Check the chassis and engine numbers match the RC.',
    'Check the vehicle in person, with a trusted mechanic if possible.',
    'Pay through traceable methods (bank transfer / DD), not cash.',
    'Complete the RC transfer at the RTO within 30 days.',
  ];

  static const _faqs = [
    (
      'How do I post an ad?',
      'Tap the SELL button, fill in your car details, add photos, set a price and choose your location.',
    ),
    (
      'How do I edit or remove my ad?',
      'Go to My Ads, open the menu on your ad and choose Edit ad or Mark as sold.',
    ),
    (
      'Why can\'t I call some sellers?',
      'Some sellers choose not to show their phone number. You can still chat with them.',
    ),
    (
      'Is my data stored online?',
      'Not yet — your profile, ads, photos and chats are saved only on this phone.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Help & Safety'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const _Title('Stay safe'),
          for (final tip in _safety)
            ListTile(
              dense: true,
              leading: const Icon(
                Icons.shield_outlined,
                color: ZColors.success,
              ),
              title: Text(tr(tip), style: const TextStyle(fontSize: 14)),
            ),
          const _Title('FAQs'),
          for (final f in _faqs)
            ExpansionTile(
              title: Text(
                tr(f.$1),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              expandedAlignment: Alignment.centerLeft,
              children: [Text(tr(f.$2))],
            ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.photo_library_outlined,
              color: tintOr(Icons.photo_library_outlined, ZColors.muted),
            ),
            title: Text(tr('Photo credits')),
            subtitle: Text(
              tr('Photographers and licences for sample listing photos'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PhotoCreditsScreen()),
            ),
          ),
          for (final e in brandLogos.entries)
            ListTile(
              leading: Container(
                width: 64,
                height: 48,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: LocalPhoto(path: e.value.url, fit: BoxFit.contain),
              ),
              title: Text(
                tr('{brand} (logo)', {'brand': e.key.split('|').first}),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${e.value.author} · ${e.value.license}'),
              trailing: const Icon(Icons.open_in_new, size: 18),
              onTap: () => Launcher.openUrl(e.value.source),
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
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        tr(text),
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: ZColors.primary,
        ),
      ),
    );
  }
}

/// Author + licence for every stock photo used on sample listings, as the
/// Creative Commons licences require.
class PhotoCreditsScreen extends StatelessWidget {
  const PhotoCreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cars = {for (final c in buildSampleCars()) c.id: c.title};
    return Scaffold(
      appBar: AppBar(title: Text(tr('Photo credits'))),
      body: ListView(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              tr(
                'Photos of sample listings are from Wikimedia Commons and used under their free licences. Tap a photo to see its source and full licence.',
              ),
              style: TextStyle(color: ZColors.muted),
            ),
          ),
          ListTile(
            leading: Container(
              width: 64,
              height: 48,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: ZColors.bg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Image.asset('assets/categories/car.png'),
            ),
            title: Text(
              tr('Category pictures'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Pixabay (car, bike, fridge, phone) · Microsoft Fluent Emoji (house, MIT)',
            ),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => Launcher.openUrl(
              'https://pixabay.com/service/license-summary/',
            ),
          ),
          for (final e in stockPhotos.entries)
            for (final p in e.value)
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 64,
                    height: 48,
                    child: LocalPhoto(path: p.url),
                  ),
                ),
                title: Text(
                  cars[e.key] ?? e.key,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${p.author} · ${p.license}'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => Launcher.openUrl(p.source),
              ),
          for (final e in brandPhotos.entries)
            if (!stockPhotos.values.any((l) => l.contains(e.value)))
              ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 64,
                    height: 48,
                    child: LocalPhoto(path: e.value.url),
                  ),
                ),
                title: Text(
                  tr('{brand} (brand photo)', {'brand': e.key}),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${e.value.author} · ${e.value.license}'),
                trailing: const Icon(Icons.open_in_new, size: 18),
                onTap: () => Launcher.openUrl(e.value.source),
              ),
        ],
      ),
    );
  }
}
