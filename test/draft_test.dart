import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/screens/sell_screen.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';

void main() {
  test('draft survives a restart and posting clears it', () async {
    final a = await freshState();
    a.saveSellDraft({
      'savedAt': DateTime.now().toIso8601String(),
      'type': 'bike',
      'model': 'Pulsar',
    });
    final b = AppState(await SharedPreferences.getInstance());
    expect(b.sellDraft?['model'], 'Pulsar');
    b.clearSellDraft();
    expect(AppState(await SharedPreferences.getInstance()).sellDraft, isNull);
  });

  testWidgets('closing the sell form keeps a draft to continue', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);

    // Closing an empty form saves nothing.
    nav.push(MaterialPageRoute(builder: (_) => const SellScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(state.sellDraft, isNull);

    // Type something, close → draft.
    nav.push(MaterialPageRoute(builder: (_) => const SellScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. Swift, Creta, Nexon'),
      'Creta',
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(state.sellDraft?['model'], 'Creta');
    expect(state.sellDraft?['type'], 'car');

    // My Ads offers to continue it.
    await tester.tap(find.text('MY ADS'));
    await tester.pumpAndSettle();
    expect(find.text('Continue your draft'), findsOneWidget);
    await tester.tap(find.text('Continue your draft'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Draft restored'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Creta'), findsOneWidget);

    // Start over wipes it.
    await tester.tap(find.text('Start over'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(state.sellDraft, isNull);
    expect(find.textContaining('Draft restored'), findsNothing);
    expect(find.widgetWithText(TextFormField, 'Creta'), findsNothing);
  });
}
