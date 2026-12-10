import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/main.dart';
import 'package:zyn/services/photo_service.dart';

import 'helpers.dart';

/// Walks through every screen at phone size. Any RenderFlex overflow or
/// exception fails the test.
void main() {
  // How many photos the fake gallery returns per pick.
  var picks = 2;
  var picked = 0;
  setUp(() {
    picks = 2;
    picked = 0;
    PhotoService.testPicker = (limit) async => [
      for (var i = 0; i < picks && i < limit; i++)
        '/nonexistent/photo${++picked}.jpg',
    ];
  });
  tearDown(() => PhotoService.testPicker = null);

  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('returning user skips onboarding', (tester) async {
    final state = await freshState();
    state.signUp(name: 'Test User');
    await tester.pumpWidget(ZynApp(state: state));
    expect(find.text('DRIVE THE EXTRAORDINARY'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Bikes'), findsOneWidget);
  });

  testWidgets('detail: compare, offer, no test drive, EMI', (tester) async {
    final state = await bootToHome(tester);

    await scrollTo(tester, find.text('Fresh recommendations'));
    await tester.tap(find.text('Maruti Suzuki Swift VXI').first);
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    expect(find.text('TN 02'), findsOneWidget);

    await tester.tap(find.text('Add to compare'));
    await tester.pumpAndSettle();
    expect(state.compareCars, hasLength(1));

    // Test drives were removed.
    expect(find.text('Book a test drive'), findsNothing);

    await scrollTo(tester, find.text('EMI calculator'));
    expect(find.text('Monthly EMI'), findsOneWidget);

    await tester.tap(find.text('Offer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send offer in chat'));
    await tester.pumpAndSettle();
    expect(find.text('Type a message'), findsOneWidget);

    await tester.tap(find.text('Is it available?'));
    await tester.pumpAndSettle();
    expect(state.conversations.single.messages, hasLength(2));
  });

  testWidgets('seller profile and review', (tester) async {
    final state = await bootToHome(tester);
    await scrollTo(tester, find.text('Fresh recommendations'));
    await tester.tap(find.text('Maruti Suzuki Swift VXI').first);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Member since Mar 2019'));
    await tester.tap(find.text('Member since Mar 2019'));
    await tester.pumpAndSettle();
    expect(find.text('Seller profile'), findsOneWidget);

    await tester.tap(find.text('Write a review'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(state.reviews.single.rating, 4);
  });

  testWidgets('search, results, filters, compare', (tester) async {
    await bootToHome(tester);
    await tester.tap(find.text('Find Cars, Bikes, Phones, Land...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'hyundai');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('2 ads'), findsOneWidget);

    // Map view: one price pin per result.
    await tester.tap(find.byTooltip('Map view'));
    await tester.pumpAndSettle();
    expect(find.text('₹ 14.5 L'), findsOneWidget);
    await tester.tap(find.text('₹ 14.5 L'));
    await tester.pumpAndSettle();
    expect(find.text('Hyundai Creta SX 1.5 Diesel'), findsOneWidget);
    await tester.tap(find.byTooltip('List view'));
    await tester.pumpAndSettle();

    // Save this search.
    await tester.tap(find.byTooltip('Save search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove saved search'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // let the snackbar go
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filters'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Show '));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Compare lives in Account only, not on Home.
    expect(find.text('Compare'), findsNothing);
    await tester.tap(find.text('ACCOUNT'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compare cars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare cars'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to compare yet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // No price estimates anywhere.
    expect(find.text("What's it worth?"), findsNothing);
  });

  testWidgets('tabs, account screens, settings', (tester) async {
    await bootToHome(tester);
    await tester.tap(find.text('CHATS'));
    await tester.pumpAndSettle();
    expect(find.text('No messages, yet!'), findsOneWidget);

    await tester.tap(find.text('MY ADS'));
    await tester.pumpAndSettle();
    expect(find.text("You haven't listed anything yet"), findsOneWidget);

    await tester.tap(find.text('ACCOUNT'));
    await tester.pumpAndSettle();
    expect(find.text('+91 9876543210'), findsOneWidget);

    for (final screen in [
      'View and edit profile',
      'My public profile',
      'My site visits',
      'Saved searches',
      'Settings',
      'Help & Safety',
    ]) {
      await tester.ensureVisible(find.text(screen));
      await tester.pumpAndSettle();
      await tester.tap(find.text(screen));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('HOME'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('No notifications'), findsOneWidget);
  });

  testWidgets('sell flow posts an ad, then edit it', (tester) async {
    final state = await bootToHome(tester);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    final form = find.byType(Scrollable).first;
    Future<Finder> reveal(Finder f) async {
      await tester.scrollUntilVisible(f, 150, scrollable: form);
      await tester.pumpAndSettle();
      return f;
    }

    Future<void> tap(String label) async =>
        tester.tap(await reveal(find.text(label).last));

    Future<void> type(String hint, String text) async => tester.enterText(
      await reveal(find.widgetWithText(TextFormField, hint)),
      text,
    );

    await tap('Select brand');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hyundai').last);
    await tester.pumpAndSettle();
    await tap('Select model');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Verna').last);
    await tester.pumpAndSettle();
    await tap('Select variant');
    await tester.pumpAndSettle();
    await tester.tap(find.text('SX').last);
    await tester.pumpAndSettle();
    await tap('Select year');
    await tester.pumpAndSettle();
    await tester.tap(find.text('2020').last);
    await tester.pumpAndSettle();
    await tap('Petrol');
    await tap('Automatic');
    await type('e.g. 45000', '30000');
    await tap('1st');
    await tap('White');
    await type('e.g. TN 09', 'tn 09');
    await tap('Comprehensive');
    await type(
      'Mention the key features (e.g. brand, model, age)',
      'Hyundai Verna SX automatic 2020',
    );
    await type(
      'Include condition, features and reason for selling',
      'Single owner, well maintained, full service history.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Upload photos'), findsOneWidget);

    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.text('COVER'), findsOneWidget);
    // 2 photos aren't enough: at least 10.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Add at least 10 photos (2 added)'), findsOneWidget);
    expect(find.text('Upload photos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // Up to 20: asking for more only fills the remaining slots.
    picks = 30;
    await tester.ensureVisible(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose from gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Add photo'), findsNothing);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Suggested price'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price *'),
      '850000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Review your ad'));

    await tester.tap(find.text('Post now'));
    await tester.pumpAndSettle();
    // Checkout: the month's free car ad.
    expect(find.text('Free ad'), findsOneWidget);
    await tester.tap(find.text('Post ad'));
    await tester.pumpAndSettle();
    expect(find.text('Congratulations!'), findsOneWidget);
    await tester.tap(find.text('Go to My Ads'));
    await tester.pumpAndSettle();
    expect(find.text('Hyundai Verna SX automatic 2020'), findsOneWidget);

    final ad = state.myAds.single;
    expect(ad.photos, hasLength(20));
    // Posted as an individual; no dealer option in the user app.
    expect(ad.sellerType, 'Individual');
    expect(find.text('You are a'), findsNothing);
    expect(ad.registration, 'TN 09');
    expect(ad.sellerPhone, '9876543210');

    // Edit: change the price.
    await tester.tap(find.text('Edit ad'));
    await tester.pumpAndSettle();
    expect(find.text('Edit your ad'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Price *'),
      '777000',
    );
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(state.myAds.single.price, 777000);
    expect(find.text('₹ 7,77,000'), findsOneWidget);
  });
}
