import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/l10n/ta.dart';
import 'package:zyn/main.dart';
import 'package:zyn/l10n/tr.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';

void main() {
  tearDown(() => currentLanguage = AppLanguage.english);

  test('every Tamil string keeps the same {placeholders}', () {
    final ph = RegExp(r'\{\w+\}');
    for (final e in tamil.entries) {
      final en = ph.allMatches(e.key).map((m) => m[0]).toSet();
      final ta = ph.allMatches(e.value).map((m) => m[0]).toSet();
      expect(ta, en, reason: e.key);
    }
  });

  test('tr fills placeholders and falls back to English', () {
    currentLanguage = AppLanguage.tamil;
    expect(tr('{n} ads', {'n': 5}), '5 விளம்பரங்கள்');
    expect(tr('Some untranslated text'), 'Some untranslated text');
    currentLanguage = AppLanguage.english;
    expect(tr('{n} ads', {'n': 5}), '5 ads');
  });

  test('language choice is saved', () async {
    final s = await freshState();
    s.setLanguage(AppLanguage.tamil);
    currentLanguage = AppLanguage.english;
    final again = AppState(await SharedPreferences.getInstance());
    expect(again.language, AppLanguage.tamil);
    expect(currentLanguage, AppLanguage.tamil);
  });

  testWidgets('switching to Tamil updates the whole app', (tester) async {
    await bootToHome(tester);
    await tester.tap(find.text('ACCOUNT'));
    await tester.pumpAndSettle();
    // Language lives in Settings only.
    expect(find.text('Language / மொழி'), findsNothing);
    final settings = find.text('Settings');
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('App language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('தமிழ்').last);
    await tester.pumpAndSettle();

    // Bottom bar and account screen are now Tamil.
    expect(find.text('அமைப்புகள்'), findsWidgets);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    expect(find.text('கணக்கு'), findsWidgets);
    expect(find.text('முகப்பு'), findsOneWidget);
    await tester.tap(find.text('முகப்பு'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('புதிய பரிந்துரைகள்'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Fresh recommendations'), findsNothing);
  });

  testWidgets('onboarding Language button opens English / Tamil', (
    tester,
  ) async {
    addTearDown(() => currentLanguage = AppLanguage.english);
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = await freshState();
    await tester.pumpWidget(ZynApp(state: state));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    await tester.tap(find.text('தமிழ்'));
    await tester.pumpAndSettle();
    expect(state.language, AppLanguage.tamil);
    expect(find.text('மொழி'), findsOneWidget);
  });
}
