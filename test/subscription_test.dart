import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zyn/payments/payment_models.dart';
import 'package:zyn/screens/car_detail_screen.dart';
import 'package:zyn/screens/chat_detail_screen.dart';
import 'package:zyn/screens/subscription_screen.dart';
import 'package:zyn/state/app_state.dart';

import 'helpers.dart';

void main() {
  paymentTests();

  test('subscription is saved and opens sellers\' numbers', () async {
    final a = await freshState();
    a.signUp(name: 'Test User', phone: '9876543210');
    final car = a.cars.firstWhere((c) => c.sellerPhone != null && !c.isMine);
    expect(a.canSeePhone(car), isFalse);
    a.setSubscribed(true);
    expect(a.canSeePhone(car), isTrue);
    final b = AppState(await SharedPreferences.getInstance());
    expect(b.subscribed, isTrue);
  });

  testWidgets('free users chat; subscribers can call and see the number', (
    tester,
  ) async {
    final state = await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    final car = state.cars.firstWhere(
      (c) => c.sellerPhone != null && !c.isMine && !c.isRent && !c.isLand,
    );
    nav.push(MaterialPageRoute(builder: (_) => CarDetailScreen(car: car)));
    await tester.pumpAndSettle();

    // Free: no Call button, number hidden, Chat still there.
    expect(find.byTooltip('Call'), findsNothing);
    expect(find.text('Chat'), findsOneWidget);
    final hidden = find.text('Number hidden · Subscribe to view');
    await tester.scrollUntilVisible(
      hidden,
      300,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.textContaining(car.sellerPhone!), findsNothing);

    // Keep it clear of the bottom bar, then open the subscription page.
    await Scrollable.ensureVisible(tester.element(hidden), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(hidden);
    await tester.pumpAndSettle();
    expect(find.text('Free plan'), findsOneWidget);
    // Razorpay test checkout (no key): pay for the 3-month plan.
    final pay = find.text('Pay ₹249');
    final page = find
        .descendant(
          of: find.byType(SubscriptionScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(pay, 200, scrollable: page);
    await tester.tap(pay);
    // The pay button spins while checkout is open.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('no money is charged'), findsWidgets);
    await tester.tap(pay.last);
    await tester.pumpAndSettle();
    expect(state.subscribed, isTrue);
    expect(state.payments.single.paid, isTrue);
    expect(
      state.planUntil!.difference(DateTime.now()).inDays,
      inInclusiveRange(89, 90),
    );
    // The printed receipt shows; Done goes back to the plan.
    expect(find.text('Thank you for choosing ZYN.'), findsOneWidget);
    // Let the printer finish (it waits on timers between steps).
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Subscription active'),
      -300,
      scrollable: page,
    );
    expect(find.text('Subscription active'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Subscribed: Call button and the number show.
    expect(find.byTooltip('Call'), findsOneWidget);
    expect(find.text('📞 +91 ${car.sellerPhone}'), findsOneWidget);
    expect(find.text('Number hidden · Subscribe to view'), findsNothing);
  });

  testWidgets('chat has no call or WhatsApp for free users', (tester) async {
    final state = await bootToHome(tester);
    final car = state.cars.firstWhere(
      (c) => c.sellerPhone != null && !c.isMine,
    );
    final conv = state.openChat(car);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(conversation: conv),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Call'), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('Message on WhatsApp'), findsNothing);
    await tester.tapAt(const Offset(20, 400));
    await tester.pumpAndSettle();

    state.setSubscribed(true);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Call'), findsOneWidget);
  });
}

PaymentRecord _paid(DateTime until) => PaymentRecord(
  receipt: 'ZYN-1',
  planId: 'sub_1m',
  planTitle: '1 month',
  paise: 9900,
  at: DateTime.now(),
  status: 'paid',
  paymentId: 'pay_TEST1',
  validUntil: until,
  test: true,
);

void paymentTests() {
  test('a paid plan is saved, and ends on its date', () async {
    final a = await freshState();
    a.signUp(name: 'Test User', phone: '9876543210');
    a.recordPayment(_paid(DateTime.now().add(const Duration(days: 30))));
    expect(a.subscribed, isTrue);
    expect(a.notifications.first.kind, 'payment');

    final b = AppState(await SharedPreferences.getInstance());
    expect(b.subscribed, isTrue);
    expect(b.payments.single.paymentId, 'pay_TEST1');

    // Ran out.
    b.recordPayment(_paid(DateTime.now().subtract(const Duration(days: 1))));
    final c = AppState(await SharedPreferences.getInstance());
    expect(c.subscribed, isFalse);
    expect(c.payments, hasLength(2));
  });

  test('failed payments are kept but change nothing', () async {
    final a = await freshState();
    a.recordPayment(
      PaymentRecord(
        receipt: 'ZYN-2',
        planId: 'sub_1m',
        planTitle: '1 month',
        paise: 9900,
        at: DateTime.now(),
        status: 'failed',
        error: 'Test payment failed',
      ),
    );
    expect(a.subscribed, isFalse);
    expect(a.payments.single.paid, isFalse);
  });

  test('rupees use Indian grouping', () {
    expect(rupeeText(9900), '₹99');
    expect(rupeeText(199900), '₹1,999');
    expect(rupeeText(12500000), '₹1,25,000');
  });
}
