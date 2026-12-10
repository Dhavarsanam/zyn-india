import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/legal_screen.dart';

import 'helpers.dart';

/// Google Play: privacy policy, terms and account deletion inside the app.
void main() {
  testWidgets('legal screen lists policies and deletes the account', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    expect(state.user, isNotNull);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => const LegalScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms of Use'), findsOneWidget);
    expect(find.text('Grievance officer'), findsOneWidget);

    final delete = find.text('Delete account');
    await tester.scrollUntilVisible(
      delete,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();

    expect(state.user, isNull);
    expect(state.account, isNull);
    expect(find.text('Create account'), findsWidgets);
  });
}
