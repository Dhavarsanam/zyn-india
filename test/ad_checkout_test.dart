import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/models/car.dart';
import 'package:zyn/payments/ad_pricing.dart';
import 'package:zyn/screens/ad_checkout_screen.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';
import 'widget_test.dart' show myCar;

void main() {
  test('free ads per category, then paid posts', () async {
    final s = await freshState();
    expect(s.freeAdsLeft(ListingType.car), 1);
    expect(s.freeAdsLeft(ListingType.phone), 3);
    s.logAdPost(ListingType.car, paid: false);
    expect(s.freeAdsLeft(ListingType.car), 0);
    // Paid posts don't use free ads; other categories are separate.
    s.logAdPost(ListingType.car, paid: true);
    expect(s.freeAdsUsed(ListingType.car), 1);
    expect(s.freeAdsLeft(ListingType.bike), 2);

    final b = AppState(await SharedPreferences.getInstance());
    expect(b.freeAdsLeft(ListingType.car), 0);
  });

  test('featured days start when the ad goes live', () async {
    final s = await freshState();
    s.signUp(name: 'Test User', phone: '9876543210');
    final car = myCar();
    s.postAd(car);
    s.featureAd(car.id, featuredPlan.days);
    expect(s.featurePendingDays(car.id), 7);
    expect(s.isFeatured(s.myAds.single), isFalse);

    s.approveAd(car.id);
    final live = s.myAds.single;
    expect(s.isFeatured(live), isTrue);
    // Featured ads come first.
    expect(s.cars.first.id, car.id);
    expect(
      s.featuredUntil(car.id)!.difference(DateTime.now()).inDays,
      inInclusiveRange(6, 7),
    );
  });

  testWidgets('after the free ad, posting asks for payment', (tester) async {
    final state = await bootToHome(tester);
    state.logAdPost(ListingType.car, paid: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final car = myCar();
    bool? posted;
    nav
        .push<bool>(
          MaterialPageRoute(builder: (_) => AdCheckoutScreen(car: car)),
        )
        .then((v) => posted = v);
    await tester.pumpAndSettle();

    expect(find.text('Post this ad'), findsOneWidget);
    expect(find.text('Pay ₹149 & post ad'), findsOneWidget);
    // Add Featured: one payment for both.
    await tester.tap(find.text('Feature this ad'));
    await tester.pumpAndSettle();
    final pay = find.text('Pay ₹248 & post ad');
    await tester.scrollUntilVisible(pay, 200);
    await tester.tap(pay);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Pay ₹248').last);
    await tester.pumpAndSettle();
    // Paid: the ad is posted, then the receipt prints.
    expect(state.myAds.single.id, car.id);
    // Let the printer finish (it waits on timers between steps).
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(posted, isTrue);
    expect(state.myAds.single.id, car.id);
    expect(state.payments.single.paid, isTrue);
    expect(state.payments.single.planId, 'post_car+featured_7d');
    // An ad payment doesn't turn on the subscription.
    expect(state.subscribed, isFalse);
    expect(state.featurePendingDays(car.id), 7);
  });
}
