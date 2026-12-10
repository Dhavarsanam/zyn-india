import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/screens/admin_review_demo_screen.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';
import 'widget_test.dart' show myCar;

void main() {
  test('new ads stay hidden until the admin approves them', () async {
    final s = await freshState();
    s.signUp(name: 'Test User', phone: '9876543210');
    s.postAd(myCar());
    expect(s.myAds.single.review, 'pending');
    expect(s.cars.any((c) => c.id == 'ZYN1'), isFalse);
    expect(s.adsInReview, hasLength(1));

    s.approveAd('ZYN1');
    expect(s.myAds.single.isLive, isTrue);
    expect(s.cars.any((c) => c.id == 'ZYN1'), isTrue);
    expect(s.notifications.first.title, 'Your ad is live');
  });

  test('rejected ads show the reason and go back to review on edit', () async {
    final s = await freshState();
    s.signUp(name: 'Test User');
    s.postAd(myCar());
    s.rejectAd('ZYN1', 'Phone number in the text');
    expect(s.myAds.single.review, 'rejected');
    expect(s.myAds.single.rejectReason, 'Phone number in the text');
    expect(s.cars.any((c) => c.id == 'ZYN1'), isFalse);

    s.updateAd(myCar(price: 480000));
    expect(s.myAds.single.review, 'pending');
    expect(s.myAds.single.price, 480000);
  });

  test('edits to a live ad wait while the old version stays up', () async {
    final s = await freshState();
    s.signUp(name: 'Test User');
    s.postAd(myCar());
    s.approveAd('ZYN1');
    s.updateAd(myCar(price: 450000));
    expect(s.myAds.single.price, 500000);
    expect(s.pendingEditFor('ZYN1')?.price, 450000);
    expect(s.cars.firstWhere((c) => c.id == 'ZYN1').price, 500000);

    // Kept across a restart.
    final b = AppState(await SharedPreferences.getInstance());
    expect(b.pendingEditFor('ZYN1')?.price, 450000);

    b.rejectEdit('ZYN1', 'Looks like a scam or bait price');
    expect(b.pendingEditFor('ZYN1'), isNull);
    expect(b.myAds.single.price, 500000);

    b.updateAd(myCar(price: 470000));
    b.approveEdit('ZYN1');
    expect(b.myAds.single.price, 470000);
    expect(b.myAds.single.isLive, isTrue);
  });

  test('name and phone changes need approval, email does not', () async {
    final s = await freshState();
    s.signUp(name: 'Ravi', phone: '9876543210');
    final pending = s.updateProfile(
      name: 'Ravi Kumar',
      phone: '9876543210',
      email: 'ravi@example.com',
    );
    expect(pending, isTrue);
    expect(s.user!.name, 'Ravi');
    expect(s.user!.email, 'ravi@example.com');
    s.rejectProfile('Wrong or misleading details');
    expect(s.pendingProfile, isNull);
    expect(s.user!.name, 'Ravi');

    s.updateProfile(name: 'Ravi K', phone: '9123456780', email: '');
    s.approveProfile();
    expect(s.user!.name, 'Ravi K');
    expect(s.user!.phone, '9123456780');
    // Email only: saved at once, nothing to review.
    expect(
      s.updateProfile(name: 'Ravi K', phone: '9123456780', email: 'a@b.in'),
      isFalse,
    );
  });

  testWidgets('demo approvals screen approves an ad', (tester) async {
    final state = await bootToHome(tester);
    state.postAd(myCar());
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => const AdminReviewDemoScreen()));
    await tester.pumpAndSettle();
    expect(find.text('NEW AD'), findsOneWidget);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(state.myAds.single.isLive, isTrue);
    expect(find.text('Nothing waiting for approval'), findsOneWidget);
  });
}
