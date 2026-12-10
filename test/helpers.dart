import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/main.dart';
import 'package:zyn/state/app_state.dart';

Future<AppState> freshState([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return AppState(await SharedPreferences.getInstance());
}

/// Phone-sized app, through splash and profile setup, landing on Home.
Future<AppState> bootToHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final state = await freshState();
  await tester.pumpWidget(ZynApp(state: state));
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Create account'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Your name *'),
    'Test User',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Phone number'),
    '9876543210',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password *'),
    'secret1',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Confirm password *'),
    'secret1',
  );
  final agree = find.byType(CheckboxListTile);
  await tester.ensureVisible(agree);
  await tester.pumpAndSettle();
  await tester.tap(agree);
  await tester.pumpAndSettle();
  final create = find.widgetWithText(FilledButton, 'Create account');
  await tester.ensureVisible(create);
  await tester.pumpAndSettle();
  await tester.tap(create);
  await tester.pumpAndSettle();
  return state;
}
