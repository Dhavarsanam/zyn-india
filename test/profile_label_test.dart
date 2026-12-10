import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/login_screen.dart';
import 'package:zyn/screens/profile_edit_screen.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';

void main() {
  testWidgets('profile pages say "Phone number" without "optional"', (
    tester,
  ) async {
    final state = await freshState();
    state.signUp(name: 'Test User', phone: '');
    for (final screen in const [ProfileSetupScreen(), ProfileEditScreen()]) {
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(home: screen),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Phone number'), findsOneWidget);
      expect(find.textContaining('optional'), findsNothing);
    }
  });
}
