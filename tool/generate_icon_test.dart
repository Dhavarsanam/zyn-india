// Renders the ZYN launcher icon PNGs into assets/icon/.
// Run:  flutter test tool/generate_icon_test.dart
// Then: dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _tiles = [
  ('Z', Color(0xFF1E7BE3), Color(0xFF155FC0), -0.05, 0.0),
  ('Y', Color(0xFFDD3530), Color(0xFFB4211F), 0.05, 0.08),
  ('N', Color(0xFFE2A526), Color(0xFFC1830F), -0.04, -0.03),
];

Widget _logo(double tile) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final t in _tiles)
      Transform.translate(
        offset: Offset(0, t.$5 * tile),
        child: Transform.rotate(
          angle: t.$4,
          child: Container(
            width: tile,
            height: tile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(tile * 0.16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(t.$2, Colors.white, 0.12)!,
                  t.$2,
                  t.$3,
                  t.$3,
                ],
                stops: const [0, 0.58, 0.58, 1],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: tile * 0.1,
                  offset: Offset(0, tile * 0.05),
                ),
              ],
            ),
            child: Text(
              t.$1,
              style: TextStyle(
                fontFamily: 'IconFont',
                color: const Color(0xFFF2F2F2),
                fontSize: tile * 0.72,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        ),
      ),
  ],
);

const _bg = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDEDEA), Color(0xFFD9D9D5)],
  ),
);

Future<void> _render(WidgetTester tester, Widget child, String path) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(width: 1024, height: 1024, child: child),
        ),
      ),
    ),
  );
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('generate launcher icons', (tester) async {
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Test runs use a placeholder font; load a real bold font for the letters.
    final fontFile = [
      'C:/Windows/Fonts/arialbd.ttf',
      '/System/Library/Fonts/Supplemental/Arial Bold.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ].map(File.new).firstWhere((f) => f.existsSync());
    final bytes = fontFile.readAsBytesSync();
    await (FontLoader(
      'IconFont',
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();

    // Full icon (iOS, legacy Android, web).
    await _render(
      tester,
      DecoratedBox(
        decoration: _bg,
        child: Center(child: _logo(280)),
      ),
      'assets/icon/icon.png',
    );
    // Adaptive icon foreground: logo inside the 66% safe zone.
    await _render(
      tester,
      Center(child: _logo(200)),
      'assets/icon/icon_foreground.png',
    );
  });
}
