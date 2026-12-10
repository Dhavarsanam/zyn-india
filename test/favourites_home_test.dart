import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zyn/screens/favourites_screen.dart';
import 'package:zyn/screens/my_ads_screen.dart';

import 'helpers.dart';

void main() {
  testWidgets('favourites live on Home, My Ads shows only ads', (tester) async {
    final state = await bootToHome(tester);
    // No favourites yet: no row on Home, but the heart button is there.
    expect(find.text('Your favourites'), findsNothing);
    expect(find.byTooltip('Favourites'), findsOneWidget);

    state.toggleFav(state.cars.first);
    await tester.pumpAndSettle();
    expect(find.text('Your favourites'), findsOneWidget);

    await tester.tap(find.byTooltip('Favourites'));
    await tester.pumpAndSettle();
    expect(find.byType(FavouritesScreen), findsOneWidget);
    expect(find.text(state.cars.first.title), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // My Ads no longer has a Favourites tab.
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute(builder: (_) => const MyAdsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('FAVOURITES'), findsNothing);
    expect(find.byType(TabBar), findsNothing);
  });
}
