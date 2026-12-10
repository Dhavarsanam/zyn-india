import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/main.dart';
import 'package:zyn/screens/main_shell.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';

void main() {
  test('password login after logout, kept across restarts', () async {
    final a = await freshState();
    a.signUp(name: 'Ravi', phone: '9876543210', password: 'secret1');
    a.logout();
    expect(a.loggedIn, isFalse);
    expect(a.account?.name, 'Ravi');

    final b = AppState(await SharedPreferences.getInstance());
    expect(b.loggedIn, isFalse);
    expect(b.login(phone: '9876543210', password: 'nope99'), isNotNull);
    expect(b.login(phone: '9000000000', password: 'secret1'), isNotNull);
    expect(b.loggedIn, isFalse);
    expect(b.login(phone: '9876543210', password: 'secret1'), isNull);
    expect(b.user?.name, 'Ravi');
  });

  test('the password itself is never saved', () async {
    final a = await freshState();
    a.signUp(name: 'Ravi', phone: '9876543210', password: 'secret1');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zyn_state_v1'), isNot(contains('secret1')));
  });

  test('profiles from before passwords set one on first login', () async {
    final a = await freshState({
      'flutter.zyn_state_v1':
          '{"user":{"name":"Old","phone":"9876543210","joinedAt":"2025-01-01T00:00:00.000"}}',
    });
    expect(a.loggedIn, isTrue);
    a.logout();
    expect(a.login(phone: '9876543210', password: 'newpass'), isNull);
    a.logout();
    expect(a.login(phone: '9876543210', password: 'other1'), isNotNull);
  });

  test('forgot password sets a new one', () async {
    final a = await freshState();
    a.signUp(name: 'Ravi', phone: '9876543210', password: 'secret1');
    a.logout();
    a.resetPassword('9876543210', 'fresh22');
    expect(a.login(phone: '9876543210', password: 'secret1'), isNotNull);
    expect(a.login(phone: '9876543210', password: 'fresh22'), isNull);
  });

  testWidgets('sign-up checks passwords and terms', (tester) async {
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
      'Ravi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '9876543210',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'abc',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password *'),
      'abd',
    );
    final create = find.widgetWithText(FilledButton, 'Create account');
    // The form is a lazy list: scroll until the button is built.
    await tester.scrollUntilVisible(
      create,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.text('Use at least 6 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.text('Please accept to continue'), findsOneWidget);
    expect(state.loggedIn, isFalse);
  });

  testWidgets('log in screen: wrong password, then right one', (tester) async {
    final state = await bootToHome(tester);
    state.logout();
    // Restart the app so it opens on the welcome page.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(ZynApp(state: state));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    // A returning user sees Log in first.
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    // The number is filled in from the account on this phone.
    expect(find.text('9876543210'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'wrong1',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong password. Try again.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret1',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(state.loggedIn, isTrue);
    expect(find.byType(MainShell), findsOneWidget);
  });
}
