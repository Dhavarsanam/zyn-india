import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/data/dummy_data.dart';
import 'package:zyn/models/car_filter.dart';
import 'package:zyn/screens/search_screen.dart';
import 'package:zyn/screens/seller_profile_screen.dart';

import 'helpers.dart';

void main() {
  test('searching a dealer name finds all of their ads', () {
    final all = buildSampleListings();
    final theirs = all.where((c) => c.sellerName == 'Prime Motors OMR');
    expect(theirs.length, greaterThan(1));
    final found = CarFilter(query: 'prime motors').apply(all);
    expect(found.map((c) => c.id).toSet(), theirs.map((c) => c.id).toSet());
  });

  testWidgets('dealer shows up in search suggestions and opens their ads', (
    tester,
  ) async {
    await bootToHome(tester);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const SearchScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'prime');
    await tester.pumpAndSettle();

    expect(find.text('Prime Motors OMR'), findsOneWidget);
    expect(find.textContaining('3 ads'), findsOneWidget);
    await tester.tap(find.text('Prime Motors OMR'));
    await tester.pumpAndSettle();
    expect(find.byType(SellerProfileScreen), findsOneWidget);
  });
}
