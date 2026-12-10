import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/screens/settings_screen.dart';
import 'package:zyn/state/app_state.dart';
import 'package:zyn/theme.dart';

import 'helpers.dart';

void main() {
  tearDown(() => ZColors.dark = false);

  test('theme choice survives a restart', () async {
    final a = await freshState();
    // Light by default.
    expect(a.themeMode, ThemeMode.light);
    a.setThemeMode(ThemeMode.dark);
    final b = AppState(await SharedPreferences.getInstance());
    expect(b.themeMode, ThemeMode.dark);
  });

  test('old saves with the automatic "system" value open in light', () async {
    final a = await freshState({'flutter.zyn_state_v1': '{"theme":"system"}'});
    expect(a.themeMode, ThemeMode.light);
    // Choosing System in Settings is remembered.
    a.setThemeMode(ThemeMode.system);
    final b = AppState(await SharedPreferences.getInstance());
    expect(b.themeMode, ThemeMode.system);
  });

  test('both themes build without changing the current colours', () {
    ZColors.dark = false;
    final dark = buildTheme(dark: true);
    expect(ZColors.dark, isFalse);
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor.computeLuminance(), lessThan(0.1));
    // Light: soft grey page so white cards stand out.
    expect(
      buildTheme(dark: false).scaffoldBackgroundColor,
      const Color(0xFFF3F5F6),
    );
  });

  testWidgets('switching to dark repaints every screen', (tester) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(state.themeMode, ThemeMode.dark);
    expect(ZColors.dark, isTrue);
    final scaffold = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(Scaffold).last,
            matching: find.byType(Material),
          )
          .first,
    );
    expect(scaffold.color!.computeLuminance(), lessThan(0.1));

    // Main screens render in dark without errors.
    final car = state.cars.first;
    for (final screen in <Widget>[
      CarDetailScreen(car: car),
      const SellScreen(),
    ]) {
      nav.push(MaterialPageRoute(builder: (_) => screen));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      nav.pop();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(ZColors.dark, isFalse);
  });
}
